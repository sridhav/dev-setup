// Browser benchmark: Safari, Firefox and Brave driven over WebDriver.
// Run by sh/browser-bench.sh (`make browser-bench`), which fetches the drivers
// and passes their paths in the environment, then renders report.html.
//   node bench.mjs --out <dir> [--browsers safari,firefox,brave] [--quick] [--runs N]
import { spawn, execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import dns from "node:dns/promises";

const arg = (name, def) => { const i = process.argv.indexOf("--" + name); return i > 0 ? process.argv[i + 1] : def; };
const OUTDIR = arg("out", ".");
const OUT = OUTDIR + "/results.json";
const quick = process.argv.includes("--quick");
const RUNS = Math.max(1, parseInt(arg("runs", "1"), 10) || 1);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const log = (...a) => console.log(new Date().toISOString().slice(11, 19), ...a);
const env = process.env;

const BROWSERS = {
  safari: { label: "Safari", cmd: env.SAFARIDRIVER, args: (p) => ["-p", String(p)], caps: { browserName: "safari" } },
  firefox: {
    label: "Firefox", cmd: env.GECKODRIVER, args: (p) => ["--port", String(p)],
    caps: { browserName: "firefox", "moz:firefoxOptions": { binary: env.FIREFOX_BIN } },
  },
  brave: {
    label: "Brave", cmd: env.CHROMEDRIVER, args: (p) => ["--port=" + p],
    caps: { browserName: "chrome", "goog:chromeOptions": { binary: env.BRAVE_BIN, args: ["--no-first-run", "--no-default-browser-check"] } },
  },
};
const wanted = (arg("browsers", "safari,brave")).split(",").map((x) => x.trim()).filter((x) => x in BROWSERS);
const names = wanted.filter((n) => BROWSERS[n].cmd && fs.existsSync(BROWSERS[n].cmd));
for (const n of wanted) if (!names.includes(n)) log(n, "skipped: not installed or no driver");
if (!names.length) { console.error("no browser to test"); process.exit(1); }

const SITES = ["https://www.cnn.com/", "https://www.nytimes.com/", "https://www.theverge.com/", "https://www.espn.com/",
  "https://weather.com/", "https://www.dailymail.co.uk/", "https://www.forbes.com/", "https://www.reddit.com/"];
const MORE = ["https://en.wikipedia.org/wiki/Web_browser", "https://github.com/", "https://www.amazon.com/",
  "https://stackoverflow.com/questions", "https://www.bbc.com/news", "https://www.youtube.com/", "https://www.imdb.com/",
  "https://www.ebay.com/", "https://www.booking.com/", "https://www.washingtonpost.com/", "https://www.theguardian.com/",
  "https://www.wired.com/"];
const VIDEO = "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/1080/Big_Buck_Bunny_1080_10s_5MB.mp4";
const ADHOSTS = (() => {
  if (!env.ADBLOCK_LIST || !fs.existsSync(env.ADBLOCK_LIST)) return [];
  const d = JSON.parse(fs.readFileSync(env.ADBLOCK_LIST, "utf8"));
  const out = [];
  for (const [cat, groups] of Object.entries(d)) for (const hosts of Object.values(groups)) for (const h of hosts) out.push([cat, h]);
  return out;
})();

// ---- WebDriver ----
let base, sid;
async function wd(method, path, body) {
  const r = await fetch(base + path.replace("$S", sid), {
    method, headers: { "content-type": "application/json" }, body: body ? JSON.stringify(body) : undefined,
  });
  const j = await r.json();
  if (j.value && j.value.error) throw new Error(`${path}: ${j.value.error} ${String(j.value.message).slice(0, 200)}`);
  return j.value;
}
const js = (script, ...args) => wd("POST", "/session/$S/execute/sync", { script, args });
const jsAsync = (script, ...args) => wd("POST", "/session/$S/execute/async", { script, args });
const go = (url) => wd("POST", "/session/$S/url", { url });
async function click(css) {
  const el = await wd("POST", "/session/$S/element", { using: "css selector", value: css });
  await wd("POST", `/session/$S/element/${Object.values(el)[0]}/click`, {});
}
async function poll(fn, timeoutMs, everyMs = 5000) {
  const end = Date.now() + timeoutMs;
  while (Date.now() < end) {
    try { const v = await fn(); if (v) return v; } catch {}
    await sleep(everyMs);
  }
  return null;
}

// ---- processes: the browser's whole tree (Safari: everything new it spawned) ----
function ps() {
  return execFileSync("ps", ["-axo", "pid=,ppid=,rss=,time=,comm="], { encoding: "utf8" }).trim().split("\n").map((l) => {
    const m = l.trim().match(/^(\d+)\s+(\d+)\s+(\d+)\s+(\S+)\s+(.*)$/);
    const t = m[4].split(/[:-]/).map(Number); let s = 0; for (const x of t) s = s * 60 + x;
    if (m[4].includes("-")) s = t[0] * 86400 + t[1] * 3600 + t[2] * 60 + t[3];
    return { pid: +m[1], ppid: +m[2], rss: +m[3], cpu: s, comm: m[5] };
  });
}
let driverPid, before;
function family() {
  const all = ps();
  if (BROWSER === "safari") {
    return all.filter((p) => !before.has(p.pid) && /Safari|com\.apple\.WebKit/.test(p.comm));
  }
  const kids = new Set([driverPid]); let grew = true;
  while (grew) { grew = false; for (const p of all) if (kids.has(p.ppid) && !kids.has(p.pid)) { kids.add(p.pid); grew = true; } }
  kids.delete(driverPid);
  return all.filter((p) => kids.has(p.pid));
}
const memMB = () => Math.round(family().reduce((a, p) => a + p.rss, 0) / 1024);
// CPU seconds used since a snapshot, counting only processes alive at both ends
// plus new ones (a process that exits would otherwise make the total drop).
const cpuSnap = () => new Map(family().map((p) => [p.pid, p.cpu]));
const cpuSince = (snap) => +family().reduce((a, p) => a + p.cpu - (snap.get(p.pid) ?? 0), 0).toFixed(1);

// ---- battery: the whole machine's power, from the battery's own sensor ----
// Returns watts drawn from the battery, or null on the charger / no battery.
function batteryWatts() {
  if (process.platform === "darwin") {
    const o = execFileSync("ioreg", ["-rn", "AppleSmartBattery"], { encoding: "utf8" });
    if (/"ExternalConnected" = Yes/.test(o)) return null;
    const g = (k) => { const m = o.match(new RegExp('"' + k + '" = (\\d+)')); return m ? BigInt(m[1]) : null; };
    let a = g("InstantAmperage"); const v = g("Voltage"); if (a === null || v === null) return null;
    if (a > 2n ** 63n) a -= 2n ** 64n;   // signed mA, negative = discharging
    return (-Number(a) * Number(v)) / 1e6;
  }
  const base = "/sys/class/power_supply";
  const bat = fs.existsSync(base) ? fs.readdirSync(base).find((d) => d.startsWith("BAT")) : null;
  if (!bat) return null;
  const rd = (f) => { try { return Number(fs.readFileSync(`${base}/${bat}/${f}`, "utf8").trim()); } catch { return null; } };
  try { if (fs.readFileSync(`${base}/${bat}/status`, "utf8").trim() !== "Discharging") return null; } catch { return null; }
  const p = rd("power_now"); if (p) return p / 1e6;
  const i = rd("current_now"), v = rd("voltage_now"); return i && v ? (i * v) / 1e12 : null;
}
const samples = [];
setInterval(() => { try { const w = batteryWatts(); if (w !== null) samples.push({ t: Date.now(), w }); } catch {} }, 2000).unref();
const avgW = (t0, t1) => { const x = samples.filter((p) => p.t >= t0 && p.t <= t1); return x.length ? +(x.reduce((a, p) => a + p.w, 0) / x.length).toFixed(2) : null; };

// ---- tests ----
async function speedometer() {
  await go("https://browserbench.org/Speedometer3.1/?startAutomatically=true");
  return poll(async () => {
    const v = await js("return location.hash === '#summary' ? document.getElementById('result-number').textContent : ''");
    return v && v.trim() ? Number(v) : null;
  }, 25 * 60e3, 10e3);
}
async function jetstream() {
  await go("https://browserbench.org/JetStream2.2/");
  await poll(() => js("return !!document.querySelector('#status a.button')"), 10 * 60e3, 3e3);
  await click("#status a.button");
  return poll(async () => {
    const v = await js("const e=document.querySelector('#result-summary .score');return e?e.textContent:''");
    return v && v.trim() ? Number(v) : null;
  }, 30 * 60e3, 10e3);
}
async function motionmark() {
  await go("https://browserbench.org/MotionMark1.3.1/");
  await poll(() => js("const b=document.getElementById('start-button');return b&&!b.disabled"), 3 * 60e3, 2e3);
  await click("#start-button");
  return poll(async () => {
    const v = await js("const e=document.querySelector('#results .score');return e?e.textContent:''");
    return v && v.trim() ? v.trim() : null;
  }, 20 * 60e3, 10e3);
}
async function adblock() {
  if (!ADHOSTS.length) return { error: "no domain list" };
  await go("https://example.com/");
  return jsAsync(`const hosts=arguments[0], done=arguments[arguments.length-1];
    const one=([cat,h])=>new Promise(res=>{const c=new AbortController();const t=setTimeout(()=>{c.abort();},6000);
      fetch('https://'+h+'/?'+Math.random(),{mode:'no-cors',cache:'no-store',signal:c.signal})
        .then(()=>{clearTimeout(t);res([cat,h,false])},()=>{clearTimeout(t);res([cat,h,true])});});
    (async()=>{const out=[];for(let i=0;i<hosts.length;i+=20)out.push(...await Promise.all(hosts.slice(i,i+20).map(one)));done(out);})();`, ADHOSTS);
}
async function sites() {
  const out = {};
  for (const u of SITES) {
    try {
      const t0 = Date.now(); await go(u); const wall = Date.now() - t0;
      await sleep(3000);
      out[u] = { wall, ...(await js(`const n=performance.getEntriesByType('navigation')[0];
        return {load:Math.round(n.loadEventEnd), requests:performance.getEntriesByType('resource').length}`)) };
    } catch (e) { out[u] = { error: e.message.slice(0, 80) }; }
  }
  return out;
}
async function parallelTabs() {
  const urls = [...SITES, ...MORE];
  const first = await wd("GET", "/session/$S/window");
  const handles = [first];
  for (let i = 1; i < urls.length; i++) handles.push((await wd("POST", "/session/$S/window/new", { type: "tab" })).handle);
  const t0 = Date.now();
  for (let i = 0; i < urls.length; i++) {
    await wd("POST", "/session/$S/window", { handle: handles[i] });
    await js("setTimeout(()=>{location.href=arguments[0]},0)", urls[i]);
  }
  const pending = new Set(handles);
  while (pending.size && Date.now() - t0 < 180e3) {
    for (const h of [...pending]) {
      try {
        await wd("POST", "/session/$S/window", { handle: h });
        if ((await js("return location.href.startsWith('http') && document.readyState"))  === "complete") pending.delete(h);
      } catch {}
    }
    if (pending.size) await sleep(1000);
  }
  const loadAll = Date.now() - t0;
  await sleep(30e3);
  const mem = memMB();
  const c0 = cpuSnap(); const w0 = Date.now(); await sleep(60e3); const idle = cpuSince(c0); const idleW = avgW(w0, Date.now());
  // Close all but one tab before the next test.
  for (const h of handles.slice(1)) { await wd("POST", "/session/$S/window", { handle: h }); await wd("DELETE", "/session/$S/window"); }
  await wd("POST", "/session/$S/window", { handle: first });
  return { tabs: urls.length, loadAllMs: loadAll, notLoaded: pending.size, memoryMB: mem, idleCpuSecPer60s: idle, idleWatts: idleW };
}
async function video() {
  await go("https://example.com/");
  const started = await jsAsync(`const done=arguments[arguments.length-1];
    const v=document.createElement('video'); v.id='v'; v.muted=true; v.loop=true; v.playsInline=true;
    v.style.width='1280px'; v.src=arguments[0]; document.body.replaceChildren(v);
    v.play().then(()=>done('ok'),e=>done(String(e)));`, VIDEO);
  if (started !== "ok") return { error: started };
  await poll(() => js("return document.getElementById('v').currentTime>2"), 60e3, 1e3);
  const c0 = cpuSnap(); const w0 = Date.now(); const q = "const v=document.getElementById('v');const p=v.getVideoPlaybackQuality();return [p.totalVideoFrames,p.droppedVideoFrames]";
  const [f0, d0] = await js(q);
  await sleep(30e3);
  const [f1, d1] = await js(q);
  return { cpuSecPer30s: cpuSince(c0), fps: +((f1 - f0) / 30).toFixed(1), dropped: d1 - d0, watts: avgW(w0, Date.now()) };
}

// ---- run ----
function version(n) {
  try {
    if (n === "safari") return execFileSync("defaults", ["read", "/Applications/Safari.app/Contents/Info", "CFBundleShortVersionString"], { encoding: "utf8" }).trim();
    const bin = n === "brave" ? env.BRAVE_BIN : env.FIREFOX_BIN;
    return execFileSync(bin, ["--version"], { encoding: "utf8", stdio: ["ignore", "pipe", "ignore"] }).trim().replace(/^(Mozilla Firefox|Brave Browser)\s*/, "");
  } catch { return null; }
}
let dnsBlocksAds = false;
try { dnsBlocksAds = (await dns.lookup("pagead2.googlesyndication.com")).address === "0.0.0.0"; } catch { dnsBlocksAds = true; }
const power = batteryWatts() === null ? "charger" : "battery";
const results = {
  meta: {
    date: new Date().toLocaleString("en-GB", { dateStyle: "medium", timeStyle: "short" }),
    machine: `${os.cpus()[0]?.model || os.arch()}, ${Math.round(os.totalmem() / 2 ** 30)} GB`,
    os: process.platform === "darwin" ? "macOS " + execFileSync("sw_vers", ["-productVersion"], { encoding: "utf8" }).trim() : `${os.type()} ${os.release()}`,
    power, dnsBlocksAds, runs: RUNS, quick,
    versions: Object.fromEntries(names.map((n) => [BROWSERS[n].label, version(n)]).filter(([, v]) => v)),
  },
  runs: [],
};
const save = () => fs.writeFileSync(OUT, JSON.stringify(results, null, 2));
let BROWSER;
for (let run = 1; run <= RUNS; run++) for (const name of names) {
  BROWSER = name; const b = BROWSERS[name]; const port = 4500 + Object.keys(BROWSERS).indexOf(name);
  base = `http://127.0.0.1:${port}`;
  before = new Set(ps().map((p) => p.pid));
  const drv = spawn(b.cmd, b.args(port), { stdio: "ignore" }); driverPid = drv.pid;
  await sleep(1500);
  const r = { browser: b.label, run };
  results.runs.push(r);
  const run0 = Date.now();
  try {
    const t0 = Date.now();
    sid = (await wd("POST", "/session", { capabilities: { alwaysMatch: { ...b.caps, timeouts: { pageLoad: 60000, script: 120000 } } } })).sessionId;
    r.startupMs = Date.now() - t0;
    await wd("POST", "/session/$S/window/rect", { x: 0, y: 0, width: 1400, height: 1000 });
    log(name, `run ${run}`, "startup", r.startupMs, "ms");
    const steps = quick ? { adblock, sites, video } : { speedometer, jetstream, motionmark, adblock, sites, parallelTabs, video };
    for (const [k, f] of Object.entries(steps)) {
      log(name, k, "…");
      try { r[k] = await f(); } catch (e) { r[k] = { error: e.message.slice(0, 160) }; }
      if (k === "adblock" && Array.isArray(r[k])) {
        const by = {}; for (const [cat, , blocked] of r[k]) { by[cat] = by[cat] || [0, 0]; by[cat][1]++; if (blocked) by[cat][0]++; }
        r[k] = { blocked: r[k].filter((x) => x[2]).length, total: r[k].length, byCategory: by };
      }
      if (k !== "sites") log(name, k, JSON.stringify(r[k]).slice(0, 200));
      save();
    }
  } catch (e) {
    r.error = e.message; log(name, "ERROR", e.message);
    if (name === "safari" && !r.startupMs)
      log("safari", "turn on automation: run `sudo safaridriver --enable`; if it still fails, Safari > Settings > Advanced > " +
        "Show features for web developers, then Develop > Allow Remote Automation. Quit Safari and re-run.");
  }
  try { await wd("DELETE", "/session/$S"); } catch {}
  r.battery = { minutes: +((Date.now() - run0) / 60e3).toFixed(1), avgWatts: quick ? null : avgW(run0, Date.now()) };
  drv.kill(); await sleep(3000);
  save();
}
log("results →", OUT);
