import { existsSync, readFileSync, statSync } from "node:fs";
import os from "node:os";
import path from "node:path";

const rootDir = path.resolve(import.meta.dir, "..");
const apkPath = path.resolve(
  process.env.APK_PATH ?? path.join(rootDir, "dist", "latest.apk"),
);
const port = Number(process.env.APK_PORT ?? process.env.PORT ?? 8420);
const androidAbi = process.env.ANDROID_ABI ?? "arm64-v8a";

function readDownloadFilename(): string {
  const verPath = path.join(rootDir, "VERSION");
  const ver = existsSync(verPath)
    ? readFileSync(verPath, "utf8").trim()
    : "latest";
  return `krita-touch-${ver || "latest"}-android-${androidAbi}.apk`;
}

interface ApkMeta {
  exists: boolean;
  sizeBytes: number;
  sizeMb: string;
  mtimeMs: number;
  builtAt: string;
  age: string;
}

function formatAge(mtimeMs: number): string {
  const ageSec = Math.max(0, Math.floor((Date.now() - mtimeMs) / 1000));
  if (ageSec < 60) return `${ageSec}s ago`;
  if (ageSec < 3600) return `${Math.floor(ageSec / 60)}m ago`;
  const hrs = Math.floor(ageSec / 3600);
  const mins = Math.floor((ageSec % 3600) / 60);
  return `${hrs}h ${mins}m ago`;
}

function readApkMeta(): ApkMeta {
  if (!existsSync(apkPath)) {
    return {
      exists: false,
      sizeBytes: 0,
      sizeMb: "0.00",
      mtimeMs: 0,
      builtAt: "Not built yet",
      age: "-",
    };
  }
  const stat = statSync(apkPath);
  const mtimeMs = Math.floor(stat.mtimeMs);
  return {
    exists: true,
    sizeBytes: stat.size,
    sizeMb: (stat.size / (1024 * 1024)).toFixed(1),
    mtimeMs,
    builtAt: stat.mtime.toLocaleString(),
    age: formatAge(mtimeMs),
  };
}

function getLanIp(): string {
  const nets = os.networkInterfaces();
  for (const entries of Object.values(nets)) {
    if (!entries) continue;
    for (const net of entries) {
      if (net.family === "IPv4" && !net.internal) {
        return net.address;
      }
    }
  }
  return "127.0.0.1";
}

function renderPortal(meta: ApkMeta): string {
  const filename = readDownloadFilename();
  const href = `/latest.apk?v=${meta.mtimeMs}`;
  return `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Krita Mobile — APK Portal</title>
  <style>
    :root { color-scheme: dark; }
    body {
      margin: 0;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
      box-sizing: border-box;
      background: #101014;
      color: #eeeef4;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    .card {
      width: 100%;
      max-width: 440px;
      background: #191921;
      border: 1px solid #2b2b38;
      border-radius: 20px;
      padding: 28px;
      box-shadow: 0 20px 60px rgba(0, 0, 0, 0.45);
    }
    h1 { margin: 0 0 6px; font-size: 22px; }
    .sub { margin: 0 0 22px; font-size: 13px; color: #9898aa; }
    .meta {
      background: #121218;
      border: 1px solid #262632;
      border-radius: 14px;
      padding: 14px 16px;
      margin-bottom: 22px;
      font-size: 14px;
    }
    .row {
      display: flex;
      justify-content: space-between;
      gap: 12px;
      padding: 7px 0;
      border-bottom: 1px solid #1f1f2a;
    }
    .row:last-child { border-bottom: none; }
    .k { color: #9898aa; }
    .v { font-weight: 600; text-align: right; }
    .btn {
      display: block;
      width: 100%;
      box-sizing: border-box;
      text-align: center;
      text-decoration: none;
      background: #3d8bff;
      color: #ffffff;
      font-weight: 700;
      font-size: 16px;
      padding: 16px;
      border-radius: 14px;
    }
    .btn:active { opacity: 0.85; }
    .err {
      background: #ef4444;
      color: #fff;
      padding: 14px;
      border-radius: 12px;
      font-weight: 600;
      text-align: center;
    }
    .foot {
      margin-top: 14px;
      text-align: center;
      font-size: 12px;
      color: #7a7a8c;
    }
  </style>
</head>
<body>
  <div class="card">
    <h1>Krita Mobile Touch Studio</h1>
    <p class="sub">Android arm64-v8a &bull; Local Sideload Portal</p>
    ${
      meta.exists
        ? `<div class="meta">
             <div class="row"><span class="k">Last updated</span><span class="v">${meta.builtAt} (${meta.age})</span></div>
             <div class="row"><span class="k">APK size</span><span class="v">${meta.sizeMb} MB</span></div>
           </div>
           <a class="btn" href="${href}">Download ${filename}</a>`
        : `<div class="err">No APK built yet. Waiting for dist/latest.apk...</div>`
    }
    <div class="foot">Refresh this page after each build for the newest APK.</div>
  </div>
</body>
</html>`;
}

const server = Bun.serve({
  hostname: "0.0.0.0",
  port,
  fetch(req) {
    const url = new URL(req.url);
    if (url.pathname === "/" || url.pathname === "/index.html") {
      return new Response(renderPortal(readApkMeta()), {
        headers: {
          "Content-Type": "text/html; charset=utf-8",
          "Cache-Control": "no-store, must-revalidate",
        },
      });
    }
    if (url.pathname === "/latest.apk") {
      if (!existsSync(apkPath)) {
        return new Response("APK not built yet", { status: 404 });
      }
      const file = Bun.file(apkPath);
      const filename = readDownloadFilename();
      return new Response(file, {
        headers: {
          "Content-Type": "application/vnd.android.package-archive",
          "Content-Disposition": `attachment; filename="${filename}"`,
          "Cache-Control": "no-store, must-revalidate",
        },
      });
    }
    return new Response("Not Found", { status: 404 });
  },
});

const lanIp = getLanIp();
console.log("================================================================");
console.log("  Krita Mobile — APK Download Portal (Bun)");
console.log("================================================================");
console.log(`  Portal:  http://${lanIp}:${server.port}/`);
console.log(`  Direct:  http://${lanIp}:${server.port}/latest.apk`);
console.log(`  APK:     ${apkPath}`);
console.log("================================================================");
