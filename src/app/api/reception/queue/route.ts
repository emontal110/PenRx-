import { NextRequest, NextResponse } from "next/server";
import { hasCloudCredentials } from "@/lib/cloudProxy";
import { supabaseRest } from "@/lib/supabaseRest";
import { checkRateLimit, rateLimitExceededResponse } from "@/lib/rateLimiter";
import { readDeviceToken } from "@/lib/deviceAuth";
import { corsHeaders, securityHeaders } from "@/lib/httpSecurity";
import { getSubscriptionBySubscriberId, machineOwnsSubscription } from "@/lib/subscriptionService";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function OPTIONS(req: NextRequest) {
  return new NextResponse(null, {
    status: 204,
    headers: { ...securityHeaders(), ...corsHeaders(req) },
  });
}

async function authorizeQueueRequest(req: NextRequest): Promise<
  | { ok: true; tenantKey: string; tokenBranchId: string; role: string }
  | { ok: false; status: number; message: string }
> {
  const token = readDeviceToken(req);
  if (!token) {
    return {
      ok: false,
      status: 401,
      message: "يرجى تفعيل ومزامنة رمز الجهاز للوصول لطابور الاستقبال السحابي.",
    };
  }

  const subscriberId = String(token.subscriberId || "").trim();
  const machineId = String(token.machineId || "").trim();
  const tokenBranchId = String(token.branchId || "ALL").trim() || "ALL";
  const role = String(token.role || "DOCTOR_OWNER").trim();

  if (subscriberId) {
    const sub = await getSubscriptionBySubscriberId(subscriberId).catch(() => null);
    if (!sub || sub.status !== "ACTIVE" || !machineOwnsSubscription(sub, machineId)) {
      return {
        ok: false,
        status: 403,
        message: "هذا الجهاز غير مصرح له بالوصول لطابور هذه العيادة.",
      };
    }
    return { ok: true, tenantKey: subscriberId, tokenBranchId, role };
  }

  if (!machineId) {
    return { ok: false, status: 401, message: "معرّف الجهاز غير صالح." };
  }
  return { ok: true, tenantKey: machineId, tokenBranchId, role };
}

export async function GET(req: NextRequest) {
  if (!checkRateLimit(req, { maxRequests: 120, windowMs: 60_000, prefix: "reception-queue-get" })) {
    return rateLimitExceededResponse(req, 15);
  }

  const headers = { ...securityHeaders(), ...corsHeaders(req) };
  try {
    if (!hasCloudCredentials()) {
      return NextResponse.json({ ok: true, queue: [], offlineFallback: true }, { headers });
    }

    const auth = await authorizeQueueRequest(req);
    if (!auth.ok) {
      return NextResponse.json({ ok: false, queue: [], error: auth.message }, { status: auth.status, headers });
    }

    const { searchParams } = new URL(req.url);
    const requestedBranch = (searchParams.get("branchId") || "main").trim().slice(0, 64);
    // عزل الفرع: أجهزة الاستقبال وطبيب الفرع مقيدة بفرعها المحدد في التوكن
    const effectiveBranch =
      auth.tokenBranchId && auth.tokenBranchId !== "ALL" ? auth.tokenBranchId : requestedBranch;

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);

    const query =
      `select=*` +
      `&clinicDeviceId=eq.${encodeURIComponent(auth.tenantKey)}` +
      `&branchId=eq.${encodeURIComponent(effectiveBranch)}` +
      `&createdAt=gte.${encodeURIComponent(startOfToday.toISOString())}` +
      `&order=queueNumber.asc`;

    const data = await supabaseRest<unknown[]>("ReceptionQueue", {
      method: "GET",
      query,
    });

    return NextResponse.json({ ok: true, queue: data || [], branchId: effectiveBranch }, { headers });
  } catch (e) {
    return NextResponse.json({ ok: false, queue: [], error: String(e) }, { status: 502, headers });
  }
}

export async function POST(req: NextRequest) {
  if (!checkRateLimit(req, { maxRequests: 120, windowMs: 60_000, prefix: "reception-queue-post" })) {
    return rateLimitExceededResponse(req, 15);
  }

  const headers = { ...securityHeaders(), ...corsHeaders(req) };
  try {
    if (!hasCloudCredentials()) {
      return NextResponse.json({ ok: true, localOnly: true }, { headers });
    }

    const auth = await authorizeQueueRequest(req);
    if (!auth.ok) {
      return NextResponse.json({ ok: false, error: auth.message }, { status: auth.status, headers });
    }

    const body = await req.json();
    const requestedBranch = String(body.branchId || "main").slice(0, 64);
    const effectiveBranch =
      auth.tokenBranchId && auth.tokenBranchId !== "ALL" ? auth.tokenBranchId : requestedBranch;

    // يمنع موظف الاستقبال من إرفاق أو تعديل بيانات الروشتة الطبية مباشرة
    const prescriptionPayload =
      auth.role !== "RECEPTION" && body.prescription && typeof body.prescription === "object"
        ? body.prescription
        : undefined;

    const baseRecord: Record<string, unknown> = {
      id: String(body.id || `Q-${Date.now()}`).slice(0, 80),
      clinicDeviceId: auth.tenantKey,
      branchId: effectiveBranch,
      queueNumber: Number(body.queueNumber || 1),
      visitType: String(body.visitType || "EXAM").slice(0, 32),
      status: String(body.status || "WAITING").slice(0, 32),
      feeEgp: Math.max(0, Number(body.feeEgp || 0)),
      patientJson: body.patient && typeof body.patient === "object" ? body.patient : {},
      assignedDoctorId: body.assignedDoctorId ? String(body.assignedDoctorId).slice(0, 64) : null,
      updatedAt: new Date().toISOString(),
    };

    const fullRecord = prescriptionPayload
      ? { ...baseRecord, prescriptionJson: prescriptionPayload }
      : baseRecord;

    try {
      await supabaseRest("ReceptionQueue", {
        method: "POST",
        query: "on_conflict=id",
        body: fullRecord,
        prefer: "resolution=merge-duplicates,return=minimal",
      });
    } catch (err) {
      // توافق تلقائي في حال لم يتم تنفيذ ترقية عمود prescriptionJson بعد
      if (prescriptionPayload) {
        await supabaseRest("ReceptionQueue", {
          method: "POST",
          query: "on_conflict=id",
          body: baseRecord,
          prefer: "resolution=merge-duplicates,return=minimal",
        });
      } else {
        throw err;
      }
    }

    return NextResponse.json({ ok: true, record: fullRecord }, { headers });
  } catch (e) {
    return NextResponse.json({ ok: false, error: String(e) }, { status: 502, headers });
  }
}
