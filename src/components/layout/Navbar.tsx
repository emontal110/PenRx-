"use client";

import React, { useState, useEffect } from "react";
import Link from "next/link";
import Image from "next/image";
import { usePathname, useRouter } from "next/navigation";
import { ThemeToggle } from "@/components/layout/ThemeToggle";
import {
  FileText,
  Clock,
  Building2,
  Settings,
  Crown,
  Home,
  Plus,
  Sparkles,
  RotateCw,
  Users,
} from "lucide-react";
import { useSubscriptionStore, getSubscriptionDetails } from "@/store/useSubscriptionStore";
import { useClinicStore } from "@/store/useClinicStore";
import { showGlobalToast } from "@/components/common/GlobalToast";
import packageInfo from "../../../package.json";

export function Navbar() {
  const pathname = usePathname();
  const router = useRouter();
  const { subscriptions, machineId, syncWithServer } = useSubscriptionStore();
  const { clinic } = useClinicStore();
  const [mounted, setMounted] = useState(false);
  const [isReloading, setIsReloading] = useState(false);

  useEffect(() => {
    setMounted(true);
    syncWithServer();
  }, [syncWithServer]);

  const handlePageReload = () => {
    setIsReloading(true);
    try {
      syncWithServer();
    } catch {}
    setTimeout(() => {
      window.location.reload();
    }, 200);
  };

  const subDetails = getSubscriptionDetails(subscriptions, machineId);
  const isTrialAccount = Boolean(
    subDetails.record?.isTrial === true ||
    subDetails.record?.planId === "trial" ||
    subDetails.record?.planName?.includes("تجريب")
  );

  // Smoothly protect links when subscription is not active:
  // Prevents screen switching or flashing lock screens and reminds the user cleanly
  const handleProtectedNav = (e: React.MouseEvent, targetHref: string) => {
    if (mounted && !subDetails.isActive) {
      e.preventDefault();
      if (pathname !== "/subscriptions") {
        router.push("/subscriptions");
      }
      showGlobalToast("🔒 يرجى تفعيل أو تجديد الاشتراك أولاً للوصول إلى هذه الميزة", "info");
    }
  };

  // Expiry notification when entering/logging in the app
  useEffect(() => {
    if (!mounted || !subDetails.isActive) return;

    try {
      const warned = sessionStorage.getItem("penrx_session_expiry_warned");
      if (warned) return;

      const days = subDetails.daysRemaining;
      if (days <= 3) {
        showGlobalToast(
          `🚨 تنبيه عاجل: متبقي فقط ${days} ${days === 1 ? "يوم واحد" : "أيام"} على انتهاء اشتراكك في PenRX+! يرجى التجديد لضمان استمرار الخدمة.`,
          "error"
        );
        sessionStorage.setItem("penrx_session_expiry_warned", "true");
      } else if (days <= 7) {
        showGlobalToast(
          `⏳ تنبيه: متبقي ${days} أيام على انتهاء صلاحية اشتراكك في PenRX+. نوصي بتجديد الاشتراك مبكراً.`,
          "info"
        );
        sessionStorage.setItem("penrx_session_expiry_warned", "true");
      }
    } catch {
      // ignore storage error if any
    }
  }, [mounted, subDetails.isActive, subDetails.daysRemaining]);

  // Desktop navigation items (الصفحة الرئيسية، روشتة، سجل المرضى، الأرشيف، الإعدادات)
  const DESKTOP_LINKS = [
    { href: "/", label: "الصفحة الرئيسية", icon: Home },
    { href: "/prescriptions/new", label: "روشتة", icon: Plus, highlight: true },
    { href: "/patients", label: "سجل المرضى", icon: Users },
    { href: "/history", label: "سجل الروشتات", icon: Clock },
    { href: "/settings", label: "الإعدادات", icon: Settings },
  ];

  // Mobile bottom dock items for thumb ergonomics
  const MOBILE_DOCK = [
    { href: "/", label: "الرئيسية", icon: Home },
    { href: "/patients", label: "المرضى", icon: Users },
    { href: "/prescriptions/new", label: "روشتة", icon: Plus, isAction: true },
    { href: "/history", label: "السجل", icon: Clock },
    { href: "/settings", label: "الإعدادات", icon: Settings },
  ];

  return (
    <>
      {/* ===== TOP DESKTOP & MOBILE HEADER ===== */}
      <header className="w-full bg-slate-950/95 backdrop-blur-2xl border-b border-slate-800/80 shadow-lg">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex items-center justify-between h-16 sm:h-18">
            {/* Right: Brand & Clinic */}
            <div className="flex items-center gap-3 shrink-0">
              {/* 1. الشعار على اليمين */}
              <Link
                href="/"
                onClick={(e) => handleProtectedNav(e, "/")}
                className="relative w-9 h-9 sm:w-10 sm:h-10 rounded-2xl overflow-hidden border border-emerald-500/40 shadow-md shadow-emerald-950/40 hover:border-emerald-400 hover:scale-105 transition-all shrink-0"
              >
                <Image
                  src="/logo-penrx.jpg"
                  alt="PenRX+"
                  fill
                  priority
                  unoptimized
                  sizes="40px"
                  className="object-cover"
                />
              </Link>

              <div className="flex flex-col">
                <div className="flex items-center gap-1.5">
                  {/* 2. يليه مباشرة شارة PRO 👑 أو TRIAL 🎁 (رابط مباشر لصفحة الاشتراكات) */}
                  {mounted && subDetails.isActive && (
                    isTrialAccount ? (
                      <Link
                        href="/subscriptions"
                        className="px-1.5 py-0.5 rounded-md bg-cyan-500/20 hover:bg-cyan-500/30 text-cyan-300 text-[10px] font-black border border-cyan-500/35 shadow-sm shadow-cyan-950/30 shrink-0 cursor-pointer transition-all hover:scale-105"
                        title="باقة تجريبية - اضغط لإدارة الاشتراك والباقات"
                      >
                        TRIAL 🎁
                      </Link>
                    ) : (
                      <Link
                        href="/subscriptions"
                        className={`px-1.5 py-0.5 rounded-md text-[10px] font-black border shadow-sm shrink-0 cursor-pointer transition-all hover:scale-105 ${
                          subDetails.daysRemaining <= 3
                            ? "bg-rose-500/25 hover:bg-rose-500/35 text-rose-300 border-rose-500/50 shadow-rose-950/30 animate-pulse"
                            : subDetails.daysRemaining <= 7
                            ? "bg-amber-500/25 hover:bg-amber-500/35 text-amber-300 border-amber-500/50 shadow-amber-950/30"
                            : "bg-orange-500/20 hover:bg-orange-500/30 text-orange-300 border-orange-500/40 shadow-orange-950/30"
                        }`}
                        title={
                          subDetails.daysRemaining <= 7
                            ? `تنبيه: متبقي ${subDetails.daysRemaining} أيام - اضغط للتجديد`
                            : "باقة PRO نشطة - اضغط لإدارة الاشتراك"
                        }
                      >
                        {subDetails.daysRemaining <= 3
                          ? `PRO ⚠️ (${subDetails.daysRemaining}ي)`
                          : subDetails.daysRemaining <= 7
                          ? `PRO ⏳ (${subDetails.daysRemaining}ي)`
                          : "PRO 👑"}
                      </Link>
                    )
                  )}

                  {/* 3. اسم التطبيق PenRX مع + بعد حرف X */}
                  <Link
                    href="/"
                    onClick={(e) => handleProtectedNav(e, "/")}
                    className="group inline-flex items-center"
                  >
                    <span dir="ltr" className="text-lg sm:text-xl font-black bg-gradient-to-r from-emerald-400 via-teal-300 to-cyan-300 bg-clip-text text-transparent tracking-tight inline-flex items-center">
                      PenRX<span className="text-emerald-400 font-black">+</span>
                    </span>
                  </Link>

                  {/* 4. الفيرجن مرتبط بملف الباكدج - ظاهر بوضوح على الهاتف والكمبيوتر */}
                  <span dir="ltr" className="inline-flex items-center px-1.5 py-0.5 rounded-md bg-slate-900/90 text-emerald-300 text-[10px] font-mono font-black border border-emerald-500/35 shrink-0 shadow-sm shadow-emerald-950/40">
                    v{packageInfo.version}
                  </span>
                </div>
                <Link
                  href="/"
                  onClick={(e) => handleProtectedNav(e, "/")}
                  className="text-[11px] font-bold text-slate-400 -mt-0.5 truncate max-w-[140px] sm:max-w-[220px] hover:text-slate-200 transition-colors"
                >
                  {mounted ? (
                    subDetails.isActive || subDetails.isPending
                      ? (clinic.nameAr || clinic.name || "العيادة")
                      : "العيادة الطبية الذكية"
                  ) : ""}
                </Link>
              </div>
            </div>

            {/* Center: Desktop Navigation Pills (Clean & Elegant) */}
            <nav className="hidden md:flex items-center gap-1.5 bg-slate-900/60 p-1.5 rounded-2xl border border-slate-800/80 shadow-inner">
              {DESKTOP_LINKS.map((link) => {
                const Icon = link.icon;
                const isActive = pathname === link.href;

                if (link.highlight) {
                  return (
                    <Link
                      key={link.href}
                      href={link.href}
                      onClick={(e) => handleProtectedNav(e, link.href)}
                      className="px-4 py-2 rounded-xl text-xs font-black transition-all flex items-center gap-2 bg-gradient-to-r from-emerald-500 via-teal-500 to-cyan-500 hover:from-emerald-400 hover:to-cyan-400 text-slate-950 shadow-md shadow-emerald-950/40 active:scale-95"
                    >
                      <Icon className="w-3.5 h-3.5 shrink-0 stroke-[3]" />
                      <span>{link.label}</span>
                    </Link>
                  );
                }

                return (
                  <Link
                    key={link.href}
                    href={link.href}
                    onClick={(e) => handleProtectedNav(e, link.href)}
                    className={`px-3.5 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-2 ${
                      isActive
                        ? "bg-slate-800 text-emerald-300 border border-emerald-500/30 shadow-sm"
                        : "text-slate-300 hover:text-white hover:bg-slate-800/60"
                    }`}
                  >
                    <Icon className="w-3.5 h-3.5 shrink-0" />
                    <span>{link.label}</span>
                  </Link>
                );
              })}
            </nav>

            {/* Left: Subscription Status Pill & Ultra-Modern Quick Reload Button */}
            <div className="flex items-center gap-1.5 sm:gap-2 shrink-0">
              <Link
                href="/subscriptions"
                suppressHydrationWarning
                className="px-2 py-1.5 sm:px-3 sm:py-1.5 rounded-xl border text-xs font-black flex items-center gap-1.5 transition-all hover:scale-105 shadow-sm shadow-emerald-950/40 bg-gradient-to-r from-emerald-500/15 via-teal-500/15 to-cyan-500/10 border-emerald-500/40 hover:border-emerald-400 text-emerald-300 hover:text-emerald-100 cursor-pointer shrink-0"
                title="إدارة الباقة والاشتراك والدفع"
              >
                <Crown className="w-3.5 h-3.5 shrink-0 text-emerald-400" />
                <span suppressHydrationWarning className="font-black text-[11px] sm:text-xs">
                  {!mounted ? (
                    <span className="inline-block w-8 sm:w-16 h-3 bg-emerald-500/20 rounded animate-pulse" />
                  ) : subDetails.isActive ? (
                    <>
                      <span className="sm:hidden">{subDetails.daysRemaining}ي</span>
                      <span className="hidden sm:inline">نشط ({subDetails.daysRemaining} يوم)</span>
                    </>
                  ) : subDetails.isPending ? (
                    <>
                      <span className="sm:hidden">مراجعة</span>
                      <span className="hidden sm:inline">قيد المراجعة</span>
                    </>
                  ) : (
                    <>
                      <span className="sm:hidden">اشتراك</span>
                      <span className="hidden sm:inline">اشترك الآن</span>
                    </>
                  )}
                </span>
              </Link>

              {/* Day / Night Theme Toggle Button */}
              <ThemeToggle />

              {/* Ultra-Modern Quick Reload Button */}
              <button
                type="button"
                onClick={handlePageReload}
                disabled={isReloading}
                className="p-1.5 sm:p-2 rounded-xl bg-slate-900/90 hover:bg-slate-800 text-slate-400 hover:text-emerald-400 border border-slate-800 hover:border-emerald-500/40 transition-all shadow-md active:scale-90 cursor-pointer flex items-center justify-center shrink-0 group"
                title="تحديث وإعادة تحميل الصفحة والبيانات"
              >
                <RotateCw className={`w-3.5 h-3.5 sm:w-4 sm:h-4 group-hover:rotate-180 transition-transform duration-300 ${isReloading ? "animate-spin text-emerald-400" : ""}`} />
              </button>
            </div>
          </div>
        </div>
      </header>

      {/* ===== MOBILE BOTTOM DOCK (Clean, Ergonomic & Modern) ===== */}
      <nav
        aria-label="التنقل الرئيسي"
        className="md:hidden fixed bottom-0 left-0 right-0 z-50 bg-slate-950/95 backdrop-blur-2xl border-t border-slate-800/80 px-3 py-2 pb-[calc(0.5rem+env(safe-area-inset-bottom,0px))] shadow-2xl select-none"
      >
        <div className="flex items-center justify-around max-w-md mx-auto">
          {MOBILE_DOCK.map((item) => {
            const Icon = item.icon;
            const isActive = pathname === item.href;

            if (item.isAction) {
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  onClick={(e) => handleProtectedNav(e, item.href)}
                  className="-mt-6 p-3.5 rounded-2xl bg-gradient-to-tr from-emerald-500 via-teal-500 to-cyan-500 text-slate-950 shadow-xl shadow-emerald-950/60 border-4 border-slate-950 active:scale-95 transition-all flex flex-col items-center justify-center hover:brightness-110"
                  title={item.label}
                >
                  <Icon className="w-6 h-6 stroke-[3]" />
                </Link>
              );
            }

            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={(e) => handleProtectedNav(e, item.href)}
                className={`flex flex-col items-center gap-1 py-1.5 px-3 rounded-xl transition-all active:scale-95 ${
                  isActive
                    ? "text-emerald-400 font-black bg-emerald-500/10"
                    : "text-slate-400 hover:text-slate-200 font-semibold"
                }`}
              >
                <Icon className={`w-5 h-5 ${isActive ? "text-emerald-400 stroke-[2.5]" : "text-slate-400"}`} />
                <span className="text-[10px] tracking-tight">{item.label}</span>
              </Link>
            );
          })}
        </div>
      </nav>
    </>
  );
}
