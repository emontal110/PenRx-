import { NextResponse } from "next/server";
import versionConfig from "@/config/version.json";
import packageInfo from "../../../../../package.json";
import { proxyToCloud } from "@/lib/cloudProxy";

export const dynamic = "force-dynamic";

function compareSemver(current: string, latest: string): boolean {
  try {
    const c = current.replace(/^v/, "").split("+")[0].split(".").map(Number);
    const l = latest.replace(/^v/, "").split("+")[0].split(".").map(Number);

    for (let i = 0; i < Math.max(c.length, l.length, 3); i++) {
      const cPart = c[i] || 0;
      const lPart = l[i] || 0;
      if (lPart > cPart) return true;
      if (lPart < cPart) return false;
    }
    return false;
  } catch {
    return false;
  }
}

function getGithubAuthToken(): string {
  return (
    process.env.GITHUB_RELEASE_TOKEN ||
    process.env.GH_TOKEN ||
    process.env.RELEASE_TOKEN ||
    process.env.GITHUB_TOKEN ||
    ""
  ).trim();
}

function buildGithubHeaders(accept = "application/vnd.github.v3+json"): Record<string, string> {
  const token = getGithubAuthToken();
  return {
    Accept: accept,
    "User-Agent": "PenRX-App-Updater",
    ...(token ? { Authorization: `Bearer ${token}` } : {}),
  };
}

function pickApkAsset(assets: any[]): any | undefined {
  return (
    assets.find((a: any) => String(a?.name || "").toLowerCase() === "penrx+.apk") ||
    assets.find((a: any) => String(a?.name || "").toLowerCase().endsWith(".apk"))
  );
}

function pickExeAsset(assets: any[]): any | undefined {
  return assets.find((a: any) => String(a?.name || "").toLowerCase().endsWith(".exe"));
}

export async function GET(req: Request) {
  const { searchParams } = new URL(req.url);
  const clientVersion = searchParams.get("currentVersion");
  const platform = (searchParams.get("platform") || "").toLowerCase().trim();
  const downloadType = searchParams.get("download"); // "exe" | "apk" | "blockmap" | "yml"

  const currentVersion = clientVersion
    ? clientVersion.replace(/^v/, "").trim()
    : versionConfig.version || (packageInfo.version ? packageInfo.version.replace(/\.0$/, "") : "2.1.16");
  const repo = versionConfig.githubRepo || "emontal110/PenRx-";
  const token = getGithubAuthToken();
  const hasToken = Boolean(token);

  if (!hasToken && !process.env.VERCEL && !process.env.NEXT_PUBLIC_VERCEL_ENV) {
    try {
      const cloudRes = await proxyToCloud(req, "/api/version/check");
      if (cloudRes.ok) return cloudRes;
    } catch (proxyErr) {
      console.warn("[VersionCheck] Cloud proxy notice, falling back to direct public GitHub:", proxyErr);
    }
  }

  try {
    const res = await fetch(`https://api.github.com/repos/${repo}/releases/latest`, {
      headers: buildGithubHeaders(),
      next: { revalidate: 30 },
    });

    if (res.ok) {
      const releaseData = await res.json();
      const assets: any[] = Array.isArray(releaseData.assets) ? releaseData.assets : [];

      if (downloadType) {
        let targetAsset: any;
        if (downloadType === "exe") targetAsset = pickExeAsset(assets);
        else if (downloadType === "apk") targetAsset = pickApkAsset(assets);
        else if (downloadType === "blockmap") {
          targetAsset = assets.find((a: any) => String(a?.name || "").toLowerCase().endsWith(".blockmap"));
        } else if (downloadType === "yml") {
          targetAsset = assets.find((a: any) => String(a?.name || "").toLowerCase() === "latest.yml");
        }

        if (targetAsset) {
          if (hasToken && targetAsset.url) {
            const assetRes = await fetch(targetAsset.url, {
              headers: buildGithubHeaders("application/octet-stream"),
              redirect: "manual",
            });
            const signedLocation = assetRes.headers.get("location");
            if (signedLocation) {
              return NextResponse.redirect(signedLocation, 302);
            }
          }
          if (targetAsset.browser_download_url) {
            return NextResponse.redirect(targetAsset.browser_download_url, 302);
          }
        }
      }

      const latestTag = releaseData.tag_name || releaseData.name || currentVersion;
      const latestVersion = latestTag.replace(/^v/, "").trim();
      const hasNewerSemver = compareSemver(currentVersion, latestVersion);

      const appBase = (process.env.NEXT_PUBLIC_APP_URL || "https://pen-rx.vercel.app").replace(/\/+$/, "");
      const exeAsset = pickExeAsset(assets);
      const apkAsset = pickApkAsset(assets);

      const desktopUrl = hasToken
        ? `${appBase}/api/version/check?download=exe`
        : exeAsset?.browser_download_url ||
          `https://github.com/${repo}/releases/download/v${latestVersion}/PenRX-Plus-Setup-v${latestVersion}.exe`;

      const androidUrl = hasToken
        ? `${appBase}/api/version/check?download=apk`
        : apkAsset?.browser_download_url ||
          `https://github.com/${repo}/releases/latest/download/PenRX+.apk`;

      const platformAsset =
        platform === "android"
          ? apkAsset
          : platform === "windows" || platform === "desktop"
          ? exeAsset
          : exeAsset || apkAsset;

      const hasReadyInstallerAsset =
        platform === "android"
          ? Boolean(apkAsset)
          : platform === "windows" || platform === "desktop"
          ? Boolean(exeAsset)
          : Boolean(exeAsset || apkAsset);

      return NextResponse.json(
        {
          hasUpdate: hasNewerSemver && hasReadyInstallerAsset && !releaseData.draft,
          currentVersion,
          latestVersion,
          releaseDate: releaseData.published_at?.split("T")[0] || versionConfig.releaseDate,
          releaseNotes: releaseData.body || versionConfig.releaseNotes,
          desktopDownloadUrl: desktopUrl,
          androidDownloadUrl: androidUrl,
          fileName: platformAsset?.name || undefined,
          fileSize: typeof platformAsset?.size === "number" ? platformAsset.size : 0,
          privateRepoAuth: hasToken,
        },
        { headers: { "Cache-Control": "no-store" } }
      );
    }

    return NextResponse.json(
      {
        hasUpdate: false,
        currentVersion,
        latestVersion: currentVersion,
        releaseNotes: versionConfig.releaseNotes,
        desktopDownloadUrl: versionConfig.desktopDownloadUrl,
        androidDownloadUrl: versionConfig.androidDownloadUrl,
      },
      { headers: { "Cache-Control": "no-store" } }
    );
  } catch {
    return NextResponse.json(
      {
        hasUpdate: false,
        currentVersion,
        latestVersion: currentVersion,
        releaseNotes: versionConfig.releaseNotes,
        desktopDownloadUrl: versionConfig.desktopDownloadUrl,
        androidDownloadUrl: versionConfig.androidDownloadUrl,
      },
      { headers: { "Cache-Control": "no-store" } }
    );
  }
}
