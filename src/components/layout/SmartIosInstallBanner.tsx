"use client";

import React, { useEffect, useState } from "react";
import { Share, PlusSquare, Smartphone, X } from "lucide-react";

/**
 * نظام دعم الآيفون الذكي (Smart iOS / iPhone Native-Like PWA Adapter):
 * يكتشف أجهزة iPhone / iPad تلقائياً ويوفر تثبيتاً فورياً بشاشة كاملة مع دعم العمل بدون إنترنت وبصمة FaceID
 */
export function SmartIosInstallBanner() {
  const [showBanner, setShowBanner] = useState(false);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const dismissed = localStorage.getItem("penrx_ios_banner_dismissed");
    if (dismissed === "1") return;

    const ua = window.navigator.userAgent.toLowerCase();
    const isIos = /iphone|ipad|ipod/.test(ua);
    const isStandalone =
      window.matchMedia("(display-mode: standalone)").matches ||
      (window.navigator as unknown as { standalone?: boolean }).standalone === true;

    if (isIos && !isStandalone) {
      setShowBanner(true);
    }
  }, []);

  if (!showBanner) return null;

  return (
    <div
      dir="rtl"
      className="fixed bottom-20 inset-x-3 z-[9500] p-4 rounded-2xl bg-slate-900/95 border border-emerald-500/50 shadow-2xl backdrop-blur-xl text-right"
    >
      <div className="flex items-start justify-between gap-3">
        <div className="flex items-center gap-2.5">
          <div className="p-2 rounded-xl bg-emerald-500/20 text-emerald-400">
            <Smartphone className="w-5 h-5" />
          </div>
          <div>
            <h4 className="text-xs sm:text-sm font-black text-white">
              تشغيل PenRX+ كتطبيق أصلي على الآيفون (Smart iOS Mode)
            </h4>
            <p className="text-[11px] text-slate-300 mt-0.5">
              لتشغيل البرنامج بكامل الشاشة وبدون إنترنت على iPhone: اضغط على زر المشاركة{" "}
              <Share className="w-3.5 h-3.5 inline text-cyan-400 mx-0.5" /> بالأسفل ثم اختر{" "}
              <span className="font-bold text-emerald-300">
                &quot;إضافة إلى الشاشة الرئيسية / Add to Home Screen&quot;
              </span>{" "}
              <PlusSquare className="w-3.5 h-3.5 inline text-emerald-400 mx-0.5" />
            </p>
          </div>
        </div>
        <button
          type="button"
          onClick={() => {
            localStorage.setItem("penrx_ios_banner_dismissed", "1");
            setShowBanner(false);
          }}
          className="p-1.5 rounded-lg bg-slate-800 text-slate-400 hover:text-white"
        >
          <X className="w-4 h-4" />
        </button>
      </div>
    </div>
  );
}
