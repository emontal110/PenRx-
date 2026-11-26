const fs = require("fs");
const path = require("path");

const rootDir = path.resolve(__dirname, "..");
const pubspecPath = path.join(rootDir, "pubspec.yaml");
const packageJsonPath = path.join(rootDir, "package.json");
const packageLockPath = path.join(rootDir, "package-lock.json");
const rootVersionJsonPath = path.join(rootDir, "version.json");
const publicVersionJsonPath = path.join(rootDir, "public", "version.json");
const srcVersionJsonPath = path.join(rootDir, "src", "config", "version.json");
const appConfigDartPath = path.join(rootDir, "lib", "core", "config", "app_config.dart");
const innoSetupPath = path.join(rootDir, "installer", "penrx_windows_setup.iss");
const workflowPath = path.join(rootDir, ".github", "workflows", "build-and-release.yml");

// Read current version from pubspec.yaml (fallback to version.json)
let currentVersion = "2.1.0";
let currentBuild = 21;

if (fs.existsSync(pubspecPath)) {
  const pubspecText = fs.readFileSync(pubspecPath, "utf8");
  const verMatch = pubspecText.match(/^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+(\d+))?/m);
  if (verMatch) {
    currentVersion = verMatch[1];
    currentBuild = verMatch[2] ? parseInt(verMatch[2], 10) : 21;
  }
}

// Parse target bump argument: patch | minor | major | X.Y.Z | X.Y
const bumpArg = (process.argv[2] || "patch").trim();
const parts = currentVersion.split(".").map((n) => parseInt(n, 10) || 0);
let major = parts[0] || 2;
let minor = parts[1] || 1;
let patch = parts[2] || 0;

let newVersion = "";
if (bumpArg === "major") {
  newVersion = `${major + 1}.0.0`;
} else if (bumpArg === "minor") {
  newVersion = `${major}.${minor + 1}.0`;
} else if (bumpArg === "patch" || bumpArg === "") {
  newVersion = `${major}.${minor}.${patch + 1}`;
} else if (/^\d+\.\d+\.\d+$/.test(bumpArg)) {
  newVersion = bumpArg;
} else if (/^\d+\.\d+$/.test(bumpArg)) {
  newVersion = `${bumpArg}.0`;
} else {
  newVersion = `${major}.${minor}.${patch + 1}`;
}

const newVersionCode = currentBuild + 1;
const releaseNotes =
  process.argv[3] || `PenRX+ Official Release v${newVersion}`;
const today = new Date().toISOString().split("T")[0];

console.log(`\n======================================================`);
console.log(`🚀 Bumping PenRX+ Version: v${currentVersion}+${currentBuild} -> v${newVersion}+${newVersionCode}`);
console.log(`======================================================\n`);

// 1. Update pubspec.yaml
if (fs.existsSync(pubspecPath)) {
  let pubspec = fs.readFileSync(pubspecPath, "utf8");
  pubspec = pubspec.replace(
    /^version:\s*[^\r\n]+/m,
    `version: ${newVersion}+${newVersionCode}`
  );
  fs.writeFileSync(pubspecPath, pubspec, "utf8");
  console.log(`✓ Updated pubspec.yaml -> ${newVersion}+${newVersionCode}`);
}

// 2. Update package.json & package-lock.json
if (fs.existsSync(packageJsonPath)) {
  const pkg = JSON.parse(fs.readFileSync(packageJsonPath, "utf8"));
  pkg.version = newVersion;
  fs.writeFileSync(packageJsonPath, JSON.stringify(pkg, null, 2) + "\n", "utf8");
  console.log(`✓ Updated package.json -> ${newVersion}`);
}

if (fs.existsSync(packageLockPath)) {
  try {
    const lockPkg = JSON.parse(fs.readFileSync(packageLockPath, "utf8"));
    lockPkg.version = newVersion;
    if (lockPkg.packages && lockPkg.packages[""]) {
      lockPkg.packages[""].version = newVersion;
    }
    fs.writeFileSync(packageLockPath, JSON.stringify(lockPkg, null, 2) + "\n", "utf8");
    console.log(`✓ Updated package-lock.json -> ${newVersion}`);
  } catch (err) {
    console.warn(`[!] Note: could not update package-lock.json: ${err.message}`);
  }
}

// 3. Update version.json & public/version.json
for (const vPath of [rootVersionJsonPath, publicVersionJsonPath]) {
  let vObj = {};
  if (fs.existsSync(vPath)) {
    try {
      vObj = JSON.parse(fs.readFileSync(vPath, "utf8"));
    } catch {}
  }
  vObj.version = newVersion;
  vObj.versionCode = newVersionCode;
  vObj.releaseDate = today;
  vObj.releaseNotes = releaseNotes;
  fs.writeFileSync(vPath, JSON.stringify(vObj, null, 2) + "\n", "utf8");
  console.log(`✓ Updated ${path.relative(rootDir, vPath)} -> v${newVersion}`);
}

// 4. Update src/config/version.json
let srcVer = {};
if (fs.existsSync(srcVersionJsonPath)) {
  try {
    srcVer = JSON.parse(fs.readFileSync(srcVersionJsonPath, "utf8"));
  } catch {}
}
srcVer.version = newVersion;
srcVer.versionCode = newVersionCode;
srcVer.releaseDate = today;
srcVer.githubRepo = "emontal110/PenRx-";
srcVer.desktopDownloadUrl = `https://github.com/emontal110/PenRx-/releases/download/v${newVersion}/PenRX-Plus-Setup-v${newVersion}.exe`;
srcVer.androidDownloadUrl = `https://github.com/emontal110/PenRx-/releases/download/v${newVersion}/PenRX+.apk`;
srcVer.releaseNotes = releaseNotes;
fs.writeFileSync(srcVersionJsonPath, JSON.stringify(srcVer, null, 2) + "\n", "utf8");
console.log(`✓ Updated src/config/version.json -> v${newVersion}`);

// 5. Update lib/core/config/app_config.dart
if (fs.existsSync(appConfigDartPath)) {
  let dartCfg = fs.readFileSync(appConfigDartPath, "utf8");
  dartCfg = dartCfg.replace(
    /static const String appVersion = '[^']+';/,
    `static const String appVersion = '${newVersion}';`
  );
  dartCfg = dartCfg.replace(
    /static const int versionCode = \d+;/,
    `static const int versionCode = ${newVersionCode};`
  );
  fs.writeFileSync(appConfigDartPath, dartCfg, "utf8");
  console.log(`✓ Updated lib/core/config/app_config.dart -> ${newVersion} (${newVersionCode})`);
}

// 6. Update installer/penrx_windows_setup.iss
if (fs.existsSync(innoSetupPath)) {
  let iss = fs.readFileSync(innoSetupPath, "utf8");
  iss = iss.replace(
    /#define MyAppVersion "[^"]+"/,
    `#define MyAppVersion "${newVersion}"`
  );
  fs.writeFileSync(innoSetupPath, iss, "utf8");
  console.log(`✓ Updated installer/penrx_windows_setup.iss -> ${newVersion}`);
}

// 7. Update .github/workflows/build-and-release.yml version references
if (fs.existsSync(workflowPath)) {
  let yml = fs.readFileSync(workflowPath, "utf8");
  yml = yml.replace(/PenRX-Plus-v[0-9]+\.[0-9]+\.[0-9]+\.apk/g, `PenRX-Plus-v${newVersion}.apk`);
  yml = yml.replace(/PenRX-Plus-Setup-v[0-9]+\.[0-9]+\.[0-9]+\.exe/g, `PenRX-Plus-Setup-v${newVersion}.exe`);
  yml = yml.replace(/PenRX\+ v[0-9]+\.[0-9]+\.[0-9]+/g, `PenRX+ v${newVersion}`);
  yml = yml.replace(/default:\s*"v[0-9]+\.[0-9]+\.[0-9]+"/g, `default: "v${newVersion}"`);
  fs.writeFileSync(workflowPath, yml, "utf8");
  console.log(`✓ Updated .github/workflows/build-and-release.yml -> v${newVersion}`);
}

// 8. Update public HTML landing/portal files
for (const rel of ["public/download.html", "public/portal.html", "public/mobile.html"]) {
  const file = path.join(rootDir, rel);
  if (fs.existsSync(file)) {
    let content = fs.readFileSync(file, "utf8");
    content = content.replace(/(class="[^"]*app-pkg-version[^"]*">)v[^<]+(<\/span>)/g, `$1v${newVersion}$2`);
    content = content.replace(/(class="[^"]*portal-pkg-version[^"]*">\s*)v[^<\s]+(\s*<\/span>)/g, `$1v${newVersion}$2`);
    content = content.replace(/(Mobile\s+v)[0-9.]+/g, `$1${newVersion}`);
    fs.writeFileSync(file, content, "utf8");
  }
}

console.log(`\n✅ Version successfully bumped to v${newVersion} (Build ${newVersionCode})!\n`);
