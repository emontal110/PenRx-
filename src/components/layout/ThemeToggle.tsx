"use client";

import React, { useEffect, useState } from "react";
import { Sun, Moon } from "lucide-react";

export function ThemeToggle() {
  const [theme, setTheme] = useState<"dark" | "light">("dark");
  const [mounted, setMounted] = useState(false);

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
  }, []);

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
      <div className="w-9 h-9 rounded-xl bg-slate-900/80 border border-slate-800 animate-pulse shrink-0" />
    );
  }

  const isDark = theme === "dark";

  return (
    <button
      type="button"
      onClick={handleToggle}
      className="px-2.5 py-1.5 sm:px-3 sm:py-2 rounded-xl bg-slate-900/90 hover:bg-slate-800 text-slate-300 hover:text-emerald-400 border border-slate-800 hover:border-emerald-500/40 transition-all shadow-md active:scale-95 cursor-pointer flex items-center gap-1.5 shrink-0"
      title={isDark ? "التبديل إلى الوضع النهاري الطبي ☀️" : "التبديل إلى الوضع الليلي الفاخر 🌙"}
      aria-label="تبديل المظهر الليلي والنهاري"
    >
      {isDark ? (
        <>
          <Sun className="w-4 h-4 text-amber-400 shrink-0" />
          <span className="hidden lg:inline text-[11px] font-black">نهاري</span>
        </>
      ) : (
        <>
          <Moon className="w-4 h-4 text-emerald-600 shrink-0" />
          <span className="hidden lg:inline text-[11px] font-black">ليلي</span>
        </>
      )}
    </button>
  );
}
