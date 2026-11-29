"use client";

import React, { useEffect, useState } from "react";
import { Sun, Moon } from "lucide-react";

interface ThemeToggleProps {
  variant?: "compact" | "settings-card";
}

export function ThemeToggle({ variant = "settings-card" }: ThemeToggleProps) {
  const [theme, setTheme] = useState<"dark" | "light">("dark");
  const [mounted, setMounted] = useState(false);

  const applyDocumentTheme = (nextTheme: "dark" | "light") => {
    if (typeof document === "undefined") return;
    const root = document.documentElement;
    if (nextTheme === "light") {
      root.classList.remove("dark");
      root.classList.add("light");
      root.setAttribute("data-theme", "light");
    } else {
      root.classList.remove("light");
      root.classList.add("dark");
      root.setAttribute("data-theme", "dark");
    }
  };

  useEffect(() => {
    setMounted(true);
    try {
      const saved = localStorage.getItem("penrx_theme_mode");
      const initial = saved === "light" ? "light" : "dark";
      setTheme(initial);
      applyDocumentTheme(initial);
    } catch {
      applyDocumentTheme("dark");
    }

    const onStorage = (e: StorageEvent) => {
      if (e.key === "penrx_theme_mode") {
        const next = e.newValue === "light" ? "light" : "dark";
        setTheme(next);
        applyDocumentTheme(next);
      }
    };
    window.addEventListener("storage", onStorage);
    return () => window.removeEventListener("storage", onStorage);
  }, []);

  const handleToggle = () => {
    const next = theme === "dark" ? "light" : "dark";
    setTheme(next);
    applyDocumentTheme(next);
    try {
      localStorage.setItem("penrx_theme_mode", next);
    } catch {}
  };

  if (!mounted) {
    return (
      <div className="h-16 rounded-2xl bg-slate-900/80 border border-slate-800 animate-pulse" />
    );
  }

  const isDark = theme === "dark";

  if (variant === "compact") {
    return (
      <button
        type="button"
        onClick={handleToggle}
        className="px-3 py-2 rounded-xl bg-slate-900/90 hover:bg-slate-800 text-slate-300 border border-slate-800 transition-all shadow-md active:scale-95 cursor-pointer flex items-center gap-2 shrink-0"
        title={isDark ? "التبديل إلى الوضع النهاري الملكي" : "التبديل إلى الوضع الليلي الفاخر"}
        aria-label="تبديل المظهر الليلي والنهاري"
      >
        {isDark ? (
          <>
            <Sun className="w-4 h-4 text-amber-400 shrink-0" />
            <span className="text-xs font-black">الوضع النهاري الملكي</span>
          </>
        ) : (
          <>
            <Moon className="w-4 h-4 shrink-0" />
            <span className="text-xs font-black">الوضع الليلي الفاخر</span>
          </>
        )}
      </button>
    );
  }

  return (
    <div className="p-5 rounded-3xl bg-slate-900/90 border border-slate-800 shadow-lg flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4">
      <div className="flex items-center gap-3.5">
        <div
          className={`p-3 rounded-2xl border shrink-0 ${
            isDark
              ? "bg-slate-800/80 border-slate-700 text-amber-400"
              : "bg-amber-500/15 border-amber-500/40 text-amber-600"
          }`}
        >
          {isDark ? <Moon className="w-6 h-6" /> : <Sun className="w-6 h-6" />}
        </div>
        <div>
          <h3 className="text-sm sm:text-base font-black text-slate-100">
            مظهر النظام (الوضع الليلي / الوضع النهاري الملكي)
          </h3>
          <p className="text-xs text-slate-400 mt-0.5">
            {isDark
              ? "الوضع الحالي: الوضع الليلي الفاخر — اضغط للتبديل إلى الوضع النهاري (الذهبي الملكي مع الكحلي)"
              : "الوضع الحالي: الوضع النهاري الملكي (الذهبي الملكي مع الكحلي) — موحّد على جميع الصفحات والبورتال"}
          </p>
        </div>
      </div>

      <button
        type="button"
        onClick={handleToggle}
        className="w-full sm:w-auto px-5 py-2.5 rounded-2xl bg-emerald-600 hover:bg-emerald-500 text-white font-black text-xs flex items-center justify-center gap-2 transition-all active:scale-95 cursor-pointer shrink-0"
        aria-label="تبديل المظهر الليلي والنهاري"
      >
        {isDark ? (
          <>
            <Sun className="w-4 h-4" />
            <span>تفعيل الوضع النهاري الملكي</span>
          </>
        ) : (
          <>
            <Moon className="w-4 h-4" />
            <span>تفعيل الوضع الليلي الفاخر</span>
          </>
        )}
      </button>
    </div>
  );
}
