"use client";
import { deviceAuthHeaders } from "@/lib/deviceAuthClient";

import React, { useState, useEffect, useMemo } from "react";
import { useRouter } from "next/navigation";
import { Users, Activity, Wallet, Tv, Send, Play, RefreshCw } from "lucide-react";

interface QueueRecord {
  id: string;
  queueNumber: number;
  visitType: "EXAM" | "RE_EXAM" | "CONSULTATION";
  status: "WAITING" | "IN_PROGRESS" | "DONE";
  feeEgp: number;
  patient: {
    name: string;
    phone: string;
    age: string;
    gender: "MALE" | "FEMALE";
    heightCm: string;
    weightKg: string;
    bloodType: string;
    bloodPressure: string;
    bloodSugarMgDl: string;
    bloodSugarType: "RANDOM" | "FASTING" | "POST_MEAL";
  };
}

const BLOOD_TYPES = ["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"];

export default function ReceptionPage() {
  const router = useRouter();
  const [queue, setQueue] = useState<QueueRecord[]>([]);
  const [visitType, setVisitType] = useState<"EXAM" | "RE_EXAM" | "CONSULTATION">("EXAM");
  const [feeEgp, setFeeEgp] = useState("250");
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [age, setAge] = useState("");
  const [gender, setGender] = useState<"MALE" | "FEMALE">("MALE");
  const [heightCm, setHeightCm] = useState("");
  const [weightKg, setWeightKg] = useState("");
  const [bloodType, setBloodType] = useState("O+");
  const [bloodPressure, setBloodPressure] = useState("");
  const [bloodSugarMgDl, setBloodSugarMgDl] = useState("");
  const [bloodSugarType, setBloodSugarType] = useState<"RANDOM" | "FASTING" | "POST_MEAL">("RANDOM");
  const [tvMode, setTvMode] = useState(false);

  useEffect(() => {
    try {
      const saved = localStorage.getItem("penrx_web_reception_queue");
      if (saved) setQueue(JSON.parse(saved));
    } catch {}
  }, []);

  // Smart BMI & Excess Weight calculation
  const smartAnalysis = useMemo(() => {
    const w = parseFloat(weightKg);
    const h = parseFloat(heightCm);
    const insights: string[] = [];
    if (w > 2 && h > 40) {
      const hm = h / 100;
      const bmi = +(w / (hm * hm)).toFixed(1);
      const maxHealthy = +(24.9 * hm * hm).toFixed(1);
      const excess = +(w - maxHealthy).toFixed(1);
      insights.push(
        excess > 0
          ? `مؤشر الكتلة BMI: ${bmi} — وزن زائد بمقدار +${excess} كجم`
          : `مؤشر الكتلة BMI: ${bmi} — ضمن النطاق الصحي`
      );
    }
    if (bloodPressure.includes("/")) {
      const [sys] = bloodPressure.split("/").map((n) => parseInt(n.trim(), 10));
      if (sys >= 140) insights.push(`تنبيه ضغط مرتفع (${bloodPressure}) — يُراعى تجنب NSAIDs`);
    }
    const sugar = parseInt(bloodSugarMgDl, 10);
    if (sugar >= 200) insights.push(`ارتفاع ملحوظ في السكر (${sugar} mg/dL)`);
    return insights;
  }, [weightKg, heightCm, bloodPressure, bloodSugarMgDl]);

  const handleBookQueue = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!name.trim()) return;
    const nextNum = queue.length + 1;
    const rec: QueueRecord = {
      id: `Q-${Date.now()}`,
      queueNumber: nextNum,
      visitType,
      status: "WAITING",
      feeEgp: parseFloat(feeEgp) || 0,
      patient: {
        name: name.trim(),
        phone: phone.trim(),
        age: age.trim(),
        gender,
        heightCm,
        weightKg,
        bloodType,
        bloodPressure,
        bloodSugarMgDl,
        bloodSugarType,
      },
    };
    const next = [...queue, rec];
    setQueue(next);
    localStorage.setItem("penrx_web_reception_queue", JSON.stringify(next));
    try {
      await fetch("/api/reception/queue", {
        method: "POST",
        headers: deviceAuthHeaders({ "Content-Type": "application/json" }),
        body: JSON.stringify({ ...rec, clinicDeviceId: localStorage.getItem("penrx_machine_id") || "WEB" }),
      });
    } catch {}
    setName("");
    setPhone("");
    setAge("");
    setHeightCm("");
    setWeightKg("");
    setBloodPressure("");
    setBloodSugarMgDl("");
  };

  const todayTotal = queue.reduce((s, q) => s + q.feeEgp, 0);

  return (
    <div className="space-y-6" dir="rtl">
      <div className="p-5 rounded-3xl bg-slate-900 border border-emerald-500/30 flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-xl sm:text-2xl font-black text-white flex items-center gap-2">
            <Users className="w-6 h-6 text-emerald-400" />
            منظومة الاستقبال وحجز الأدوار والقياسات الذكية
          </h1>
          <p className="text-xs text-slate-400 mt-1">
            أدوار اليوم: {queue.length} • صندوق الحسابات اليومي: <strong className="text-emerald-400">{todayTotal} ج.م</strong>
          </p>
        </div>
        <button
          type="button"
          onClick={() => setTvMode(!tvMode)}
          className="px-4 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-bold text-xs flex items-center gap-2 cursor-pointer"
        >
          <Tv className="w-4 h-4" />
          شاشة انتظار المرضى TV
        </button>
      </div>

      {tvMode && (
        <div className="fixed inset-0 z-[9999] bg-slate-950 flex flex-col items-center justify-center p-8 text-center">
          <p className="text-slate-400 text-xl mb-4">الدور الحالي بغرفة الكشف</p>
          <div className="px-16 py-10 rounded-3xl bg-gradient-to-r from-emerald-500 to-cyan-500 text-white text-8xl font-black shadow-2xl">
            #{queue.find((q) => q.status !== "DONE")?.queueNumber || "--"}
          </div>
          <p className="text-white text-2xl font-bold mt-6">
            {queue.find((q) => q.status !== "DONE")?.patient.name || "لا يوجد مرضى في الانتظار"}
          </p>
          <button
            type="button"
            onClick={() => setTvMode(false)}
            className="mt-10 px-6 py-2.5 rounded-xl bg-slate-800 text-slate-200 font-bold"
          >
            إغلاق شاشة الانتظار
          </button>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-12 gap-6">
        <form onSubmit={handleBookQueue} className="lg:col-span-7 p-5 rounded-3xl bg-slate-900 border border-slate-800 space-y-4">
          <div className="flex flex-wrap gap-2">
            {(["EXAM", "RE_EXAM", "CONSULTATION"] as const).map((t) => (
              <button
                key={t}
                type="button"
                onClick={() => {
                  setVisitType(t);
                  setFeeEgp(t === "EXAM" ? "250" : t === "RE_EXAM" ? "100" : "0");
                }}
                className={`px-4 py-2 rounded-xl text-xs font-black cursor-pointer ${
                  visitType === t ? "bg-emerald-500 text-slate-950" : "bg-slate-800 text-slate-300"
                }`}
              >
                {t === "EXAM" ? "كشف جديد" : t === "RE_EXAM" ? "إعادة كشف" : "استشارة طبية"}
              </button>
            ))}
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
            <input value={name} onChange={(e) => setName(e.target.value)} placeholder="اسم المريض ثلاثياً *" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" required />
            <input value={phone} onChange={(e) => setPhone(e.target.value)} placeholder="رقم هاتف الواتس (لإرسال الروشتة) *" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-emerald-500/40 text-sm text-white" />
            <input value={age} onChange={(e) => setAge(e.target.value)} placeholder="السن" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
            <select value={gender} onChange={(e) => setGender(e.target.value as "MALE" | "FEMALE")} className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white">
              <option value="MALE">ذكر</option>
              <option value="FEMALE">أنثى</option>
            </select>
            <input value={heightCm} onChange={(e) => setHeightCm(e.target.value)} placeholder="الطول (سم)" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
            <input value={weightKg} onChange={(e) => setWeightKg(e.target.value)} placeholder="الوزن (كجم)" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
            <select value={bloodType} onChange={(e) => setBloodType(e.target.value)} className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white">
              {BLOOD_TYPES.map((bt) => <option key={bt} value={bt}>فصيلة الدم: {bt}</option>)}
            </select>
            <input value={bloodPressure} onChange={(e) => setBloodPressure(e.target.value)} placeholder="قياس الضغط (120/80)" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
            <input value={bloodSugarMgDl} onChange={(e) => setBloodSugarMgDl(e.target.value)} placeholder="قياس السكر (mg/dL)" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
            <input value={feeEgp} onChange={(e) => setFeeEgp(e.target.value)} placeholder="رسوم الزيارة (ج.م)" className="px-3.5 py-2.5 rounded-xl bg-slate-950 border border-slate-800 text-sm text-white" />
          </div>

          {smartAnalysis.length > 0 && (
            <div className="p-3 rounded-xl bg-emerald-500/10 border border-emerald-500/30 space-y-1">
              {smartAnalysis.map((line, i) => (
                <p key={i} className="text-xs font-bold text-emerald-300 flex items-center gap-1.5">
                  <Activity className="w-3.5 h-3.5" /> {line}
                </p>
              ))}
            </div>
          )}

          <button type="submit" className="w-full py-3 rounded-xl bg-emerald-600 hover:bg-emerald-500 text-white font-black text-sm cursor-pointer">
            حجز الدور وإرسال المريض لقائمة الطبيب
          </button>
        </form>

        <div className="lg:col-span-5 p-5 rounded-3xl bg-slate-900 border border-slate-800 space-y-3">
          <h2 className="text-sm font-black text-white">طابور الانتظار اليوم ({queue.length})</h2>
          {queue.length === 0 ? (
            <p className="text-xs text-slate-400 py-8 text-center">لا يوجد مرضى في الطابور حالياً.</p>
          ) : (
            queue.map((q) => (
              <div key={q.id} className="p-3 rounded-2xl bg-slate-950 border border-slate-800 flex items-center justify-between gap-3">
                <div>
                  <p className="text-sm font-black text-white">#{q.queueNumber} — {q.patient.name}</p>
                  <p className="text-[11px] text-slate-400">
                    {q.visitType === "EXAM" ? "كشف" : q.visitType === "RE_EXAM" ? "إعادة كشف" : "استشارة"} • {q.feeEgp} ج.م
                  </p>
                </div>
                <button
                  type="button"
                  onClick={() => {
                    localStorage.setItem("penrx_active_reception_patient", JSON.stringify(q.patient));
                    router.push("/prescriptions/new");
                  }}
                  className="px-3 py-1.5 rounded-xl bg-emerald-600 text-white text-xs font-bold flex items-center gap-1 cursor-pointer"
                >
                  <Play className="w-3.5 h-3.5" /> استدعاء للروشتة
                </button>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
}
