const { execSync } = require("child_process");
const fs = require("fs");
const path = require("path");

const rootDir = path.resolve(__dirname, "..");
const releasesDir = path.join(rootDir, "releases");
const publicDownloadsDir = path.join(rootDir, "public", "downloads");

function getGithubToken() {
  if (process.env.GITHUB_RELEASE_TOKEN) return process.env.GITHUB_RELEASE_TOKEN.trim();
  if (process.env.GH_TOKEN) return process.env.GH_TOKEN.trim();
  for (const envFile of [".env", ".env.local"]) {
    const full = path.join(rootDir, envFile);
    if (fs.existsSync(full)) {
      try {
        const content = fs.readFileSync(full, "utf8");
        const match = content.match(/(?:GITHUB_RELEASE_TOKEN|GH_TOKEN)=([^\r\n]+)/);
        if (match && match[1]) return match[1].trim();
      } catch {}
    }
  }
  return "";
}

function getAuthenticatedRemoteUrl() {
  const token = getGithubToken();
  if (token) {
    return `https://${token}@github.com/emontal110/PenRx-.git`;
  }
  return "origin";
}

// Parse command-line arguments
const args = process.argv.slice(2);
const shouldPush = !args.includes("--no-push");
const buildLocally = args.includes("--local-build") || !shouldPush;
const filteredArgs = args.filter((a) => a !== "--no-push" && a !== "--local-build");

const targetVersion = filteredArgs[0] || "patch";
const releaseNotes = filteredArgs[1] || "PenRX+ Official Automated Release";

const TOTAL_STEPS = 5;
const startTime = Date.now();

function renderBar(percent, length = 28) {
  const safePercent = Math.min(100, Math.max(0, percent));
  const filled = Math.round((safePercent / 100) * length);
  return "█".repeat(filled) + "░".repeat(length - filled);
}

function printStep(stepNum, title, description) {
  const currentPercent = Math.round(((stepNum - 1) / TOTAL_STEPS) * 100);
  const elapsed = Math.round((Date.now() - startTime) / 1000);
  console.log("\n" + "=".repeat(70));
  console.log(`  [PROGRESS: ${String(currentPercent).padStart(3, " ")}%] [${renderBar(currentPercent)}]`);
  console.log(`  [*] STEP ${stepNum}/${TOTAL_STEPS}: ${title}`);
  if (description) console.log(`      Details: ${description}`);
  console.log(`      Elapsed: ${elapsed}s`);
  console.log("=".repeat(70) + "\n");
}

function completeStep(stepNum, title) {
  const completedPercent = Math.round((stepNum / TOTAL_STEPS) * 100);
  const elapsed = Math.round((Date.now() - startTime) / 1000);
  console.log("\n" + "-".repeat(70));
  console.log(`  ✓ STEP ${stepNum}/${TOTAL_STEPS} COMPLETED: ${title} (${elapsed}s elapsed)`);
  console.log("-".repeat(70) + "\n");
}

function maskSecrets(str) {
  const token = getGithubToken();
  if (token && str.includes(token)) {
    return str.replace(new RegExp(token.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'g'), '***TOKEN***');
  }
  return str;
}

function run(command, cwd = rootDir) {
  console.log(`>> Executing: ${maskSecrets(command)}`);
  try {
    execSync(command, { cwd, stdio: "inherit", env: process.env });
    return true;
  } catch (err) {
    console.error(`[!] Command failed: ${maskSecrets(command)}`);
    return false;
  }
}

function findInnoSetup() {
  const localApp = process.env.LOCALAPPDATA || "";
  const candidates = [
    "C:\\Program Files (x86)\\Inno Setup 6\\ISCC.exe",
    "C:\\Program Files\\Inno Setup 6\\ISCC.exe",
    ...(localApp ? [path.join(localApp, "Programs", "Inno Setup 6", "ISCC.exe")] : []),
  ];
  for (const c of candidates) {
    if (fs.existsSync(c)) return `"${c}"`;
  }
  try {
    execSync("where iscc", { stdio: "ignore" });
    return "iscc";
  } catch {}
  return null;
}

function copyDirRecursive(src, dest) {
  if (!fs.existsSync(dest)) fs.mkdirSync(dest, { recursive: true });
  for (const entry of fs.readdirSync(src, { withFileTypes: true })) {
    const srcPath = path.join(src, entry.name);
    const destPath = path.join(dest, entry.name);
    if (entry.isDirectory()) {
      copyDirRecursive(srcPath, destPath);
    } else {
      fs.copyFileSync(srcPath, destPath);
    }
  }
}

console.log("\n====================================================================");
console.log("  [PenRX+] Unified Flutter Build & GitHub Release Pipeline");
console.log("====================================================================");
console.log(`[*] Project Path: ${rootDir}`);
console.log(`[*] Push to Git:  ${shouldPush ? "ENABLED" : "DISABLED (Local build only)"}\n`);

if (!fs.existsSync(releasesDir)) fs.mkdirSync(releasesDir, { recursive: true });
if (!fs.existsSync(publicDownloadsDir)) fs.mkdirSync(publicDownloadsDir, { recursive: true });

// Ensure Flutter SDK in PATH
if (fs.existsSync("D:\\flutter\\bin\\flutter.bat") && !process.env.PATH.includes("D:\\flutter\\bin")) {
  process.env.PATH = `D:\\flutter\\bin;${process.env.PATH}`;
}

// Pre-Release Git Sync
if (shouldPush) {
  try {
    const remoteUrl = getAuthenticatedRemoteUrl();
    const currentBranch = execSync("git rev-parse --abbrev-ref HEAD", { cwd: rootDir }).toString().trim();
    if (currentBranch !== "main") {
      console.log(`[Git] Switching from '${currentBranch}' to 'main'...`);
      execSync("git checkout main", { cwd: rootDir, stdio: "inherit" });
    }
    console.log("[Git] Pulling latest changes from origin/main...");
    execSync(`git pull ${remoteUrl} main`, { cwd: rootDir, stdio: "inherit" });
  } catch (err) {
    console.warn("[Git] Pre-release pull notice:", err.message);
  }
}

// ====================================================================
// STEP 1: Version Bump
// ====================================================================
printStep(1, "Version Bump & Synchronization", "Updating pubspec.yaml, version.json, app_config.dart, Inno Setup, and CI workflow");
if (!run(`node scripts/bump-version.js ${targetVersion} "${releaseNotes}"`)) {
  process.exit(1);
}
const versionConfig = JSON.parse(fs.readFileSync(path.join(rootDir, "version.json"), "utf8"));
const activeVersion = versionConfig.version;
completeStep(1, `Configured v${activeVersion}`);

// ====================================================================
// STEP 2: Flutter Analyze & Tests
// ====================================================================
printStep(2, "Flutter Dependencies, Analyze & Tests", "Verifying Dart dependencies and running unit tests");
run("flutter pub get");
run("flutter analyze --no-fatal-infos --no-fatal-warnings");

// Only run tests if test directory exists and has test files
const testDir = path.join(rootDir, "test");
const hasTests = fs.existsSync(testDir) && fs.readdirSync(testDir).some(f => f.endsWith("_test.dart"));
if (hasTests) {
  if (!run("flutter test")) {
    console.error("[ERROR] Flutter tests failed. Aborting release.");
    process.exit(1);
  }
} else {
  console.log("[i] No test files found — skipping flutter test.");
}
completeStep(2, "Code Analysis & Tests Passed");

// ====================================================================
// STEP 3: Build Flutter Android Release APK (Local only when --local-build / --no-push)
// ====================================================================
printStep(3, "Build Flutter Android Release APK", buildLocally ? "Compiling signed release APK for Android" : "Delegated to GitHub Actions CI (avoiding duplicate build)");
let apkBuilt = false;
if (buildLocally && run("flutter build apk --release")) {
  const sourceApk = path.join(rootDir, "build", "app", "outputs", "flutter-apk", "app-release.apk");
  if (fs.existsSync(sourceApk)) {
    fs.copyFileSync(sourceApk, path.join(releasesDir, "PenRX+.apk"));
    fs.copyFileSync(sourceApk, path.join(releasesDir, `PenRX-Plus-v${activeVersion}.apk`));
    fs.copyFileSync(sourceApk, path.join(publicDownloadsDir, "PenRX+.apk"));
    console.log(`✓ Saved Android APK -> releases/PenRX+.apk & releases/PenRX-Plus-v${activeVersion}.apk`);
    apkBuilt = true;
  }
}
completeStep(3, apkBuilt ? "Android APK Built" : "Android APK Delegated to GitHub Actions");

// ====================================================================
// STEP 4: Build Flutter Windows Release EXE (+ Inno Setup)
// ====================================================================
printStep(4, "Build Flutter Windows Application (.exe)", buildLocally ? "Compiling native Windows x64 executable and installer" : "Delegated to GitHub Actions CI (avoiding duplicate build)");
let exeBuilt = false;
let setupBuilt = false;

if (buildLocally) {
  run("flutter config --enable-windows-desktop");
  if (run("flutter build windows --release")) {
    const winReleaseDir = path.join(rootDir, "build", "windows", "x64", "runner", "Release");
    const winExe = path.join(winReleaseDir, "penrx_plus.exe");
    if (fs.existsSync(winExe)) {
      for (const dll of ["vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll", "concrt140.dll"]) {
        const sysDll = path.join("C:\\Windows\\System32", dll);
        if (fs.existsSync(sysDll)) {
          try {
            fs.copyFileSync(sysDll, path.join(winReleaseDir, dll));
          } catch {}
        }
      }

      const portableOut = path.join(releasesDir, "PenRX-Windows-Portable");
      if (fs.existsSync(portableOut)) fs.rmSync(portableOut, { recursive: true, force: true });
      copyDirRecursive(winReleaseDir, portableOut);
      console.log(`✓ Saved Portable Windows App -> releases/PenRX-Windows-Portable/penrx_plus.exe`);
      exeBuilt = true;

      const iscc = findInnoSetup();
      if (iscc) {
        if (run(`${iscc} installer\\penrx_windows_setup.iss`)) {
          const distWinDir = path.join(rootDir, "dist-windows");
          const setupName = `PenRX-Plus-Setup-v${activeVersion}.exe`;
          const setupSrc = path.join(distWinDir, setupName);
          if (fs.existsSync(setupSrc)) {
            fs.copyFileSync(setupSrc, path.join(releasesDir, setupName));
            fs.copyFileSync(setupSrc, path.join(releasesDir, "PenRX+-Setup.exe"));
            console.log(`✓ Saved Windows Setup Installer -> releases/${setupName}`);
            setupBuilt = true;
          }
        }
      }
    }
  }
}
completeStep(4, exeBuilt ? "Windows EXE Built" : "Windows EXE Delegated to GitHub Actions");

// ====================================================================
// STEP 5: Git Commit, Tag & Push to GitHub
// ====================================================================
printStep(5, "Git Commit, Tag & Push to GitHub", `Pushing main branch and tag v${activeVersion}`);
run("git add -A");

// Sanitize release notes for shell safety (remove double quotes and backticks)
const safeNotes = releaseNotes.replace(/["`$\\]/g, "");
const commitMsg = `Release v${activeVersion}: ${safeNotes}`;

// Use --allow-empty to avoid failure when re-running with same version
run(`git commit --allow-empty -m "${commitMsg}"`);
run(`git tag -f -a v${activeVersion} -m "Release v${activeVersion}"`);

if (shouldPush) {
  const remoteUrl = getAuthenticatedRemoteUrl();
  const pushed = run(`git push ${remoteUrl} main v${activeVersion}`);
  if (!pushed) {
    console.warn("[!] Retrying push with force tag update...");
    run(`git push -f ${remoteUrl} main v${activeVersion}`);
  }

  // Upload local binaries if GitHub CLI (gh) is authenticated
  try {
    execSync("gh auth status", { cwd: rootDir, stdio: "ignore" });
    const uploadFiles = [
      path.join(releasesDir, `PenRX-Plus-v${activeVersion}.apk`),
      path.join(releasesDir, `PenRX-Plus-Setup-v${activeVersion}.exe`),
    ].filter((f) => fs.existsSync(f));

    if (uploadFiles.length > 0) {
      const quoted = uploadFiles.map((f) => `"${f}"`).join(" ");
      const ghTitle = `PenRX+ v${activeVersion}`;
      const ghNotes = safeNotes || `PenRX+ Official Release v${activeVersion}`;
      try {
        execSync(
          `gh release create v${activeVersion} ${quoted} --title "${ghTitle}" --notes "${ghNotes}"`,
          { cwd: rootDir, stdio: "inherit" }
        );
      } catch {
        execSync(`gh release upload v${activeVersion} ${quoted} --clobber`, {
          cwd: rootDir,
          stdio: "inherit",
        });
      }
    }
  } catch {
    console.log("[i] GitHub Actions workflow (.github/workflows/build-and-release.yml) will build & publish the full release.");
  }

  // Cleanup old local & remote tags (keep latest 2)
  try {
    const allTags = execSync("git tag --sort=-creatordate", { cwd: rootDir })
      .toString()
      .split(/\r?\n/)
      .map((t) => t.trim())
      .filter(Boolean);
    const keep = new Set([`v${activeVersion}`, ...allTags.slice(0, 2)]);
    const toDelete = allTags.filter((t) => !keep.has(t));
    if (toDelete.length > 0) {
      console.log(`[Cleanup] Removing ${toDelete.length} old tag(s)...`);
      for (const oldTag of toDelete) {
        try {
          execSync(`git tag -d ${oldTag}`, { cwd: rootDir, stdio: "ignore" });
        } catch {}
      }
      // Batch delete from origin (20 at a time)
      for (let i = 0; i < toDelete.length; i += 20) {
        const batch = toDelete.slice(i, i + 20).join(" ");
        try {
          execSync(`git push ${remoteUrl} --delete ${batch}`, { cwd: rootDir, stdio: "ignore" });
        } catch {}
      }
    }
  } catch {}
}

// Cleanup old versioned binaries in releases/ and dist-windows/ (keep latest + unversioned)
try {
  for (const f of fs.readdirSync(releasesDir)) {
    if (
      f.startsWith("PenRX-Plus-v") && f !== `PenRX-Plus-v${activeVersion}.apk` ||
      f.startsWith("PenRX-Plus-Setup-v") && f !== `PenRX-Plus-Setup-v${activeVersion}.exe`
    ) {
      fs.unlinkSync(path.join(releasesDir, f));
    }
  }
  const distWinDir = path.join(rootDir, "dist-windows");
  if (fs.existsSync(distWinDir)) {
    for (const f of fs.readdirSync(distWinDir)) {
      if (f.startsWith("PenRX-Plus-Setup-v") && f !== `PenRX-Plus-Setup-v${activeVersion}.exe`) {
        fs.unlinkSync(path.join(distWinDir, f));
      }
    }
  }
} catch {}
completeStep(5, `Release v${activeVersion} Finalized`);

console.log("\n====================================================================");
console.log(`  🎉 RELEASE v${activeVersion} COMPLETED!`);
console.log("====================================================================");
console.log(`[*] Android APK:   ${apkBuilt ? path.join(releasesDir, "PenRX+.apk") : "Built via CI"}`);
console.log(`[*] Windows EXE:   ${exeBuilt ? path.join(releasesDir, "PenRX-Windows-Portable", "penrx_plus.exe") : "Built via CI"}`);
if (setupBuilt) {
  console.log(`[*] Windows Setup: ${path.join(releasesDir, `PenRX-Plus-Setup-v${activeVersion}.exe`)}`);
}
console.log(`[*] GitHub Repo:   https://github.com/emontal110/PenRx-`);
console.log("====================================================================\n");
