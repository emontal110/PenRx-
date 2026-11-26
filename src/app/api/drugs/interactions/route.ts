import { NextRequest, NextResponse } from "next/server";

export const runtime = "nodejs";

interface InteractionRequestItem {
  tradeName: string;
  genericName?: string;
  dosage?: string;
}

interface PatientContext {
  age?: string;
  gender?: string;
  weightKg?: string;
  bloodPressure?: string;
  bloodSugarMgDl?: string;
  medicalHistory?: string;
  drugAllergies?: string;
}

interface InteractionFinding {
  severity: "HIGH" | "MODERATE" | "LOW" | "ALLERGY" | "VITALS";
  titleAr: string;
  detailsAr: string;
  alternativeAr?: string;
  involvedDrugs: string[];
  source: "AI" | "CLINICAL_RULES";
}

function runFastClinicalRules(
  items: InteractionRequestItem[],
  patient: PatientContext
): InteractionFinding[] {
  const findings: InteractionFinding[] = [];
  const allergies = (patient.drugAllergies || "").toLowerCase();
  const history = (patient.medicalHistory || "").toLowerCase();
  const bp = patient.bloodPressure || "";
  const bpParts = bp.split("/").map((x) => parseInt(x.trim(), 10));
  const isHighBp = bpParts.length === 2 && !isNaN(bpParts[0]) && bpParts[0] >= 140;

  for (const item of items) {
    const combo = `${item.tradeName} ${item.genericName || ""}`.toLowerCase();
    const isNsaid = /(diclofenac|ibuprofen|ketoprofen|meloxicam|cataflam|brufen|voltaren|ketolac|naproxen)/.test(combo);

    if (/(penicillin|بنسلين)/.test(allergies) && /(amoxicillin|ampicillin|augmentin|hibiotic|curam|flumox)/.test(combo)) {
      findings.push({
        severity: "ALLERGY",
        titleAr: `حساسية حرجة للبنسلين (${item.tradeName})`,
        detailsAr: "المريض لديه حساسية مسجلة لمشتقات البنسلين. يمنع صرف هذا الدواء.",
        alternativeAr: "استبداله بمضاد حيوي من عائلة الماكروليد مثل Azithromycin (Zithromax).",
        involvedDrugs: [item.tradeName],
        source: "CLINICAL_RULES",
      });
    }

    if (isNsaid && (isHighBp || /(ضغط|قرح|كلى|كلي|ربو)/.test(history))) {
      findings.push({
        severity: "VITALS",
        titleAr: `تعارض مع ضغط الدم أو الأمراض المزمنة (${item.tradeName})`,
        detailsAr: "مضادات الالتهاب غير الستيرويدية (NSAIDs) ترفع ضغط الدم وقد تضر الكلى والمعدة.",
        alternativeAr: "استبداله بـ Paracetamol (Panadol) بجرعة مناسبة كخيار أكثر أماناً.",
        involvedDrugs: [item.tradeName],
        source: "CLINICAL_RULES",
      });
    }
  }

  for (let i = 0; i < items.length; i++) {
    for (let j = i + 1; j < items.length; j++) {
      const a = `${items[i].tradeName} ${items[i].genericName || ""}`.toLowerCase();
      const b = `${items[j].tradeName} ${items[j].genericName || ""}`.toLowerCase();

      const pairMatch = (r1: RegExp, r2: RegExp) => (r1.test(a) && r2.test(b)) || (r1.test(b) && r2.test(a));

      if (pairMatch(/(warfarin|marevan|rivaroxaban|xarelto)/, /(aspirin|aspocid|diclofenac|cataflam|ibuprofen|brufen|ketolac)/)) {
        findings.push({
          severity: "HIGH",
          titleAr: `تداخل خطر: زيادة احتمالية النزيف (${items[i].tradeName} + ${items[j].tradeName})`,
          detailsAr: "الجمع بين مضادات التجلط ومسكنات NSAIDs أو الأسبرين يضاعف خطر النزيف المعوي والداخلي.",
          alternativeAr: "استبدال المسكن بـ Paracetamol وإضافة واقٍ للمعدة (Pantoprazole) عند الضرورة.",
          involvedDrugs: [items[i].tradeName, items[j].tradeName],
          source: "CLINICAL_RULES",
        });
      }

      if (pairMatch(/(clopidogrel|plavix)/, /(omeprazole|gastrozole|esomeprazole|nexium)/)) {
        findings.push({
          severity: "MODERATE",
          titleAr: `انخفاض فاعلية مضاد التجلط (${items[i].tradeName} + ${items[j].tradeName})`,
          detailsAr: "تثبيط إنزيم CYP2C19 يقلل تحول Clopidogrel لصورته الفعالة.",
          alternativeAr: "استبدال واقي المعدة بـ Pantoprazole (Controloc) أو Famotidine (Antodine).",
          involvedDrugs: [items[i].tradeName, items[j].tradeName],
          source: "CLINICAL_RULES",
        });
      }

      if (pairMatch(/(sildenafil|tadalafil|viagra|cialis)/, /(nitroglycerin|isosorbide|nitromack|dinitra)/)) {
        findings.push({
          severity: "HIGH",
          titleAr: `تداخل خطير جداً: هبوط حاد بضغط الدم`,
          detailsAr: "يمنع منعاً باتاً الجمع بين النيترات ومثبطات PDE5 لخطر الصدمة الوعائية.",
          alternativeAr: "إيقاف أحد الدوائين فوراً ومراجعة خطة علاج الذبحة الصدرية.",
          involvedDrugs: [items[i].tradeName, items[j].tradeName],
          source: "CLINICAL_RULES",
        });
      }

      if (pairMatch(/(ciprofloxacin|levofloxacin|tavanic|moxifloxacin)/, /(corticosteroid|prednisolone|dexamethasone|solupred|dexasone)/)) {
        findings.push({
          severity: "MODERATE",
          titleAr: `تنبيه التهاب الأوتار (${items[i].tradeName} + ${items[j].tradeName})`,
          detailsAr: "الجمع بين الفلوروكينولونات والكورتيزون يرفع احتمالية التهاب أو تمزق الأوتار خاصة لكبار السن.",
          alternativeAr: "استخدام مضاد حيوي بديل من عائلة أخرى إن أمكن.",
          involvedDrugs: [items[i].tradeName, items[j].tradeName],
          source: "CLINICAL_RULES",
        });
      }
    }
  }

  return findings;
}

export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const items: InteractionRequestItem[] = Array.isArray(body.items) ? body.items : [];
    const patient: PatientContext = body.patient || {};

    if (items.length === 0) {
      return NextResponse.json({ ok: true, findings: [], aiAnalyzed: false });
    }

    const baseFindings = runFastClinicalRules(items, patient);
    const geminiKey = process.env.GEMINI_API_KEY || process.env.GOOGLE_AI_API_KEY || "";

    if (!geminiKey || items.length < 2) {
      return NextResponse.json({
        ok: true,
        findings: baseFindings,
        aiAnalyzed: false,
      });
    }

    // Call Gemini AI for deep pharmacological cross-check
    const prompt = `You are a clinical pharmacologist AI assisting an Egyptian doctor inside PenRX+.
Analyze these prescribed drugs for Drug-Drug Interactions, duplicate therapy, or contraindications with the patient profile.
Drugs: ${JSON.stringify(items)}
Patient: ${JSON.stringify(patient)}

Respond ONLY with a valid JSON array (no markdown fences) of objects using this exact schema:
[
  {
    "severity": "HIGH" | "MODERATE" | "LOW",
    "titleAr": "عنوان مختصر للتعارض بالعربية",
    "detailsAr": "شرح سريري دقيق ومختصر بالعربية",
    "alternativeAr": "بديل آمن مقترح بالعربية",
    "involvedDrugs": ["Drug A", "Drug B"]
  }
]
If there are no clinically significant interactions, return [].`;

    const aiRes = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=${geminiKey}`,
      {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          contents: [{ parts: [{ text: prompt }] }],
          generationConfig: { temperature: 0.1, responseMimeType: "application/json" },
        }),
      }
    );

    if (aiRes.ok) {
      const aiData = await aiRes.json();
      const rawText = aiData?.candidates?.[0]?.content?.parts?.[0]?.text || "[]";
      const parsed = JSON.parse(rawText);
      if (Array.isArray(parsed)) {
        const aiFindings: InteractionFinding[] = parsed.map((f: Record<string, unknown>) => ({
          severity: (["HIGH", "MODERATE", "LOW"].includes(String(f.severity)) ? String(f.severity) : "MODERATE") as InteractionFinding["severity"],
          titleAr: String(f.titleAr || "تنبيه تداخل دوائي"),
          detailsAr: String(f.detailsAr || ""),
          alternativeAr: f.alternativeAr ? String(f.alternativeAr) : undefined,
          involvedDrugs: Array.isArray(f.involvedDrugs) ? f.involvedDrugs.map(String) : [],
          source: "AI",
        }));

        // Deduplicate by titleAr
        const merged = [...baseFindings];
        for (const af of aiFindings) {
          if (!merged.some((m) => m.titleAr === af.titleAr)) {
            merged.push(af);
          }
        }
        return NextResponse.json({ ok: true, findings: merged, aiAnalyzed: true });
      }
    }

    return NextResponse.json({ ok: true, findings: baseFindings, aiAnalyzed: false });
  } catch (err) {
    return NextResponse.json(
      { ok: false, findings: [], error: err instanceof Error ? err.message : "Unknown error" },
      { status: 500 }
    );
  }
}
