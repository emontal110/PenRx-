import { NextRequest, NextResponse } from "next/server";
import { hasCloudCredentials } from "@/lib/cloudProxy";
import { supabaseRest } from "@/lib/supabaseRest";

export const runtime = "nodejs";
export const dynamic = "force-dynamic";

export async function GET(req: NextRequest) {
  try {
    const { searchParams } = new URL(req.url);
    const clinicDeviceId = (searchParams.get("clinicDeviceId") || "").trim();
    const branchId = (searchParams.get("branchId") || "main").trim();
    if (!clinicDeviceId) {
      return NextResponse.json({ ok: true, queue: [] });
    }

    if (!hasCloudCredentials()) {
      return NextResponse.json({ ok: true, queue: [], offlineFallback: true });
    }

    const startOfToday = new Date();
    startOfToday.setHours(0, 0, 0, 0);

    const query =
      `select=*` +
      `&clinicDeviceId=eq.${encodeURIComponent(clinicDeviceId)}` +
      `&branchId=eq.${encodeURIComponent(branchId)}` +
      `&createdAt=gte.${encodeURIComponent(startOfToday.toISOString())}` +
      `&order=queueNumber.asc`;

    const data = await supabaseRest<unknown[]>("ReceptionQueue", {
      method: "GET",
      query,
    });

    return NextResponse.json({ ok: true, queue: data || [] });
  } catch (e) {
    return NextResponse.json({ ok: false, queue: [], error: String(e) }, { status: 200 });
  }
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    if (!hasCloudCredentials()) {
      return NextResponse.json({ ok: true, localOnly: true });
    }

    const record = {
      id: String(body.id),
      clinicDeviceId: String(body.clinicDeviceId || "DEFAULT"),
      branchId: String(body.branchId || "main"),
      queueNumber: Number(body.queueNumber || 1),
      visitType: String(body.visitType || "EXAM"),
      status: String(body.status || "WAITING"),
      feeEgp: Number(body.feeEgp || 0),
      patientJson: body.patient || {},
      assignedDoctorId: body.assignedDoctorId ? String(body.assignedDoctorId) : null,
      updatedAt: new Date().toISOString(),
    };

    await supabaseRest("ReceptionQueue", {
      method: "POST",
      query: "on_conflict=id",
      prefer: "resolution=merge-duplicates,return=minimal",
      body: record,
    });

    return NextResponse.json({ ok: true, record });
  } catch (e) {
    return NextResponse.json({ ok: false, error: String(e) }, { status: 200 });
  }
}
