// Turn a browser-bench results.json into one self-contained report.html.
//   node report.mjs <results.json> <report.html>
import fs from "node:fs";

const [, , IN, OUT] = process.argv;
if (!IN || !OUT) { console.error("usage: node report.mjs <results.json> <report.html>"); process.exit(2); }
const R = JSON.parse(fs.readFileSync(IN, "utf8"));
const meta = R.meta || {};
const runs = R.runs || [];

const ORDER = ["Safari", "Firefox", "Brave"];
const browsers = ORDER.filter((b) => runs.some((r) => r.browser === b));
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));
const num = (v) => (typeof v === "number" && Number.isFinite(v) ? v : null);
const mmScore = (v) => num(typeof v === "string" ? parseFloat(v) : v);

// Each metric: how to read it from one run, its unit and which way is better.
const METRICS = [
  { key: "speedometer", section: "speed", title: "Speedometer 3.1", sub: "How fast real web apps respond", unit: "score", better: "higher", get: (r) => num(r.speedometer) },
  { key: "jetstream", section: "speed", title: "JetStream 2.2", sub: "JavaScript and WebAssembly speed", unit: "score", better: "higher", get: (r) => num(r.jetstream) },
  { key: "motionmark", section: "speed", title: "MotionMark 1.3.1", sub: "Graphics and animation", unit: "score", better: "higher", get: (r) => mmScore(r.motionmark) },
  { key: "startup", section: "speed", title: "Startup", sub: "Launch until ready, seconds", unit: "s", better: "lower", get: (r) => (num(r.startupMs) === null ? null : r.startupMs / 1000) },
  { key: "tabs_load", section: "tabs", title: "Time to load 20 tabs", sub: "All 20 opened at once, seconds", unit: "s", better: "lower", get: (r) => (num(r.parallelTabs?.loadAllMs) === null ? null : r.parallelTabs.loadAllMs / 1000) },
  { key: "tabs_mem", section: "tabs", title: "Memory with 20 tabs", sub: "GB, 30 s after loading", unit: "GB", better: "lower", get: (r) => (num(r.parallelTabs?.memoryMB) === null ? null : r.parallelTabs.memoryMB / 1024) },
  { key: "tabs_cpu", section: "battery", title: "Idle CPU, 20 tabs in the background", sub: "CPU-seconds per minute", unit: "CPU-s", better: "lower", get: (r) => num(r.parallelTabs?.idleCpuSecPer60s) },
  { key: "tabs_watts", section: "battery", title: "Idle power, 20 tabs in the background", sub: "Watts, whole machine", unit: "W", better: "lower", get: (r) => num(r.parallelTabs?.idleWatts) },
  { key: "video_cpu", section: "battery", title: "1080p video: CPU", sub: "CPU-seconds per 30 s", unit: "CPU-s", better: "lower", get: (r) => num(r.video?.cpuSecPer30s) },
  { key: "video_watts", section: "battery", title: "1080p video: power", sub: "Watts, whole machine", unit: "W", better: "lower", get: (r) => num(r.video?.watts) },
  { key: "run_watts", section: "battery", title: "Average power over the whole run", sub: "Watts across every test (all run at full load)", unit: "W", better: "lower", get: (r) => num(r.battery?.avgWatts) },
];

const fmt = (v, unit) => {
  if (v === null) return "—";
  if (unit === "score") return v >= 1000 ? Math.round(v).toLocaleString("en-US") : v.toFixed(1);
  if (unit === "s") return (v < 10 ? v.toFixed(2) : v.toFixed(1)) + " s";
  if (unit === "GB") return v.toFixed(1) + " GB";
  if (unit === "W") return v.toFixed(1) + " W";
  return v.toFixed(1);
};

// mean / min / max per metric and browser
const stats = {};
for (const m of METRICS) {
  stats[m.key] = {};
  for (const b of browsers) {
    const v = runs.filter((r) => r.browser === b).map(m.get).filter((x) => x !== null);
    if (v.length) stats[m.key][b] = { mean: v.reduce((a, x) => a + x, 0) / v.length, min: Math.min(...v), max: Math.max(...v), n: v.length };
  }
}
const winner = (m) => {
  const s = stats[m.key]; const bs = Object.keys(s); if (bs.length < 2) return null;
  return bs.reduce((a, b) => ((m.better === "higher" ? s[b].mean > s[a].mean : s[b].mean < s[a].mean) ? b : a));
};
const wins = Object.fromEntries(browsers.map((b) => [b, 0]));
let counted = 0;
for (const m of METRICS) { const w = winner(m); if (w) { wins[w]++; counted++; } }
const ranked = [...browsers].sort((a, b) => wins[b] - wins[a]);

// ---- charts: horizontal bars in HTML (text keeps its size at any width),
// values printed, tooltip with the runs ----
function bars(m) {
  const s = stats[m.key]; const bs = browsers.filter((b) => s[b]);
  if (!bs.length) return `<p class="muted">Not measured in this run.</p>`;
  const max = Math.max(...bs.map((b) => s[b].max)) || 1;
  const pct = (v) => ((v / max) * 100).toFixed(1) + "%";
  const w = winner(m);
  const rows = bs.map((b) => {
    const st = s[b];
    const range = st.n > 1 && st.max > st.min
      ? `<span class="range" style="left:${pct(st.min)};width:calc(${pct(st.max)} - ${pct(st.min)})"></span>` : "";
    const tip = `${b}: ${fmt(st.mean, m.unit)}` + (st.n > 1 ? ` · ${st.n} runs, ${fmt(st.min, m.unit)} – ${fmt(st.max, m.unit)}` : "");
    return `<div class="row" data-tip="${esc(tip)}"><span class="name">${esc(b)}</span>
      <span class="track"><span class="bar c-${b.toLowerCase()}" style="width:${pct(st.mean)}"></span>${range}</span>
      <span class="val${b === w ? " best" : ""}">${esc(fmt(st.mean, m.unit))}${b === w ? " ★" : ""}</span></div>`;
  }).join("");
  const label = `${m.title}: ` + bs.map((b) => `${b} ${fmt(s[b].mean, m.unit)}`).join(", ");
  return `<div class="bars" role="img" aria-label="${esc(label)}">${rows}</div>`;
}
const card = (m) => `<div class="card"><h3>${esc(m.title)}</h3><p class="sub">${esc(m.sub)} · ${m.better} is better</p>
  <div class="chart">${bars(m)}<div class="tip" hidden></div></div></div>`;
const section = (id, title, note) => {
  const ms = METRICS.filter((m) => m.section === id);
  if (!ms.some((m) => Object.keys(stats[m.key]).length)) return "";
  return `<h2>${esc(title)}</h2>${note ? `<p class="note">${note}</p>` : ""}<div class="grid">${ms.map(card).join("")}</div>`;
};

// ---- tables ----
function adblockTable() {
  const per = browsers.map((b) => [b, runs.find((r) => r.browser === b && r.adblock?.byCategory)?.adblock]).filter(([, a]) => a);
  if (!per.length) return "";
  const cats = Object.keys(per[0][1].byCategory);
  const head = `<tr><th>Category</th><th>Domains</th>${per.map(([b]) => `<th>${esc(b)}</th>`).join("")}</tr>`;
  const body = cats.map((c) => `<tr><td>${esc(c)}</td><td>${per[0][1].byCategory[c][1]}</td>${per.map(([, a]) => `<td>${a.byCategory[c]?.[0] ?? "—"}</td>`).join("")}</tr>`).join("");
  const total = `<tr class="total"><td>All</td><td>${per[0][1].total}</td>${per.map(([, a]) => `<td>${a.blocked}</td>`).join("")}</tr>`;
  const dns = meta.dnsBlocksAds
    ? `<p class="note warn"><b>Inconclusive on this network:</b> its DNS (${esc(meta.dns || "the router")}) already blocks ad domains for every device, so every browser looks like a strong blocker. Run it on another network (a phone hotspot) to see each browser's own blocking.</p>`
    : `<p class="note">Your network's DNS does not block ads, so these counts are the browsers' own blocking. Some domains on the list are dead, so no browser reaches 0.</p>`;
  return `<h2>Ad and tracker blocking</h2><p class="note">Requests from inside each browser to ${per[0][1].total} known ad and tracker domains (d3ward's list); a request that fails counts as blocked.</p>${dns}
    <div class="card"><div class="tablewrap"><table>${head}${body}${total}</table></div></div>`;
}
function sitesTable() {
  const per = browsers.map((b) => [b, runs.find((r) => r.browser === b && r.sites)?.sites]).filter(([, s]) => s);
  if (!per.length) return "";
  const urls = Object.keys(per[0][1]);
  const head = `<tr><th>Site</th>${per.map(([b]) => `<th>${esc(b)} load</th>`).join("")}${per.map(([b]) => `<th>${esc(b)} requests</th>`).join("")}</tr>`;
  const cell = (x, k) => (x && num(x[k]) !== null ? (k === "load" ? (x[k] / 1000).toFixed(2) + " s" : String(x[k])) : "—");
  const body = urls.map((u) => `<tr><td>${esc(u.replace(/^https?:\/\/(www\.)?/, "").replace(/\/$/, ""))}</td>${per.map(([, s]) => `<td>${cell(s[u], "load")}</td>`).join("")}${per.map(([, s]) => `<td>${cell(s[u], "requests")}</td>`).join("")}</tr>`).join("");
  return `<h2>Single-site loads</h2><p class="note">Ad-heavy sites, one at a time. Some sites block or cut short an automated browser (a request count of 3 means that), and requests stop counting at 250, so treat these as rough.</p>
    <div class="card"><div class="tablewrap"><table>${head}${body}</table></div></div>`;
}

const powerNote = meta.power === "charger"
  ? "Ran on the charger, so power and battery figures were not measured."
  : "Power is the whole machine's draw read from the battery's own sensor every 2 s; it swings by 1–2 W with background activity. CPU is the CPU time of the browser's own processes, the steadier of the two.";
const lead = counted
  ? `<b>${esc(ranked[0])}</b> was best in <b>${wins[ranked[0]]}</b> of ${counted} tests` +
    ranked.slice(1).map((b) => `, ${esc(b)} in ${wins[b]}`).join("") + ". ★ marks the best in each test."
  : "No comparable results.";

const html = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Browser benchmark · ${esc(meta.date || "")}</title>
<style>
  :root { color-scheme: light dark; --bg:#ffffff; --panel:#f7f7f5; --line:#e4e4e0; --fg:#191919; --muted:#666666;
    --safari:#257de0; --firefox:#f47230; --brave:#00b894; --warn:#9a5b00; }
  @media (prefers-color-scheme: dark) { :root { --bg:#191919; --panel:#222222; --line:#333333; --fg:#efefef; --muted:#9c9c9c;
    --safari:#338ced; --firefox:#e76624; --brave:#00a888; --warn:#f2b44c; } }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--fg); font: 15px/1.5 -apple-system, BlinkMacSystemFont, "Segoe UI", Inter, sans-serif; }
  main { max-width: 1180px; margin: 0 auto; padding: 32px 24px 64px; }
  h1 { font: 400 30px/1.2 Georgia, "Times New Roman", serif; margin: 0 0 8px; }
  h2 { font-size: 18px; font-weight: 600; margin: 36px 0 6px; }
  h3 { font-size: 15px; font-weight: 600; margin: 0; }
  .lead { font-size: 17px; margin: 0 0 6px; }
  .muted, .sub, .meta { color: var(--muted); font-size: 13px; }
  .sub { margin: 2px 0 10px; }
  .note { color: var(--muted); max-width: 80ch; margin: 0 0 14px; }
  .note.warn { color: var(--warn); }
  .legend { display: flex; flex-wrap: wrap; gap: 16px; margin: 14px 0 0; font-size: 13px; color: var(--muted); }
  .legend i { display: inline-block; width: 10px; height: 10px; border-radius: 3px; margin-right: 6px; vertical-align: -1px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(320px, 1fr)); gap: 14px; }
  .card { background: var(--panel); border: 1px solid var(--line); border-radius: 10px; padding: 16px 18px; min-width: 0; }
  .chart { position: relative; }
  .bars { display: grid; gap: 6px; }
  .row { display: grid; grid-template-columns: 56px 1fr auto; align-items: center; gap: 8px; min-height: 26px; font-size: 13px; font-variant-numeric: tabular-nums; }
  .name { color: var(--muted); text-align: right; }
  .track { position: relative; height: 14px; }
  .bar { position: absolute; left: 0; top: 0; height: 14px; border-radius: 0 4px 4px 0; min-width: 2px; }
  .bar.c-safari { background: var(--safari); } .bar.c-firefox { background: var(--firefox); } .bar.c-brave { background: var(--brave); }
  .range { position: absolute; top: 6px; height: 2px; background: var(--fg); opacity: .55; }
  .val { min-width: 64px; }
  .val.best { font-weight: 600; }
  .row:hover .bar { opacity: .85; }
  .tip { position: absolute; pointer-events: none; background: var(--bg); border: 1px solid var(--line); border-radius: 6px;
    box-shadow: 0 4px 14px rgba(0,0,0,.15); padding: 5px 8px; font-size: 12px; white-space: nowrap; z-index: 2; }
  .tablewrap { overflow-x: auto; }
  table { border-collapse: collapse; width: 100%; font-variant-numeric: tabular-nums; font-size: 14px; }
  th, td { padding: 6px 10px; border-bottom: 1px solid var(--line); text-align: right; white-space: nowrap; }
  th:first-child, td:first-child { text-align: left; }
  th { color: var(--muted); font-weight: 600; font-size: 12px; }
  tr.total td { font-weight: 600; }
  details { margin-top: 36px; } details li { margin: 4px 0; max-width: 85ch; }
</style></head>
<body><main>
  <h1>${esc(browsers.join(" vs "))}</h1>
  <p class="lead">${lead}</p>
  <p class="meta">${esc([meta.machine, meta.os, meta.power === "charger" ? "on the charger" : "on battery", meta.date].filter(Boolean).join(" · "))}${meta.versions ? "<br>" + esc(Object.entries(meta.versions).map(([b, v]) => `${b} ${v}`).join(" · ")) : ""}</p>
  <div class="legend">${browsers.map((b) => `<span><i style="background:var(--${b.toLowerCase()})"></i>${esc(b)}</span>`).join("")}<span>Bar = average of runs · thin line = range across runs</span></div>
  ${section("speed", "Speed", "Benchmarks from browserbench.org, plus launch time.")}
  ${section("tabs", "20 tabs at once", "The same 20 real sites opened together. Load time carries network noise. Memory is summed over each browser's processes, which over-counts shared memory: compare browsers rather than reading it as an absolute.")}
  ${section("battery", "Battery and power", esc(powerNote))}
  ${adblockTable()}
  ${sitesTable()}
  <details><summary>How this was measured</summary><ul>
    <li>Each browser ran alone with a fresh profile, driven over WebDriver (safaridriver, geckodriver, chromedriver). Brave keeps the dev-setup policies, which apply to every profile.</li>
    <li>Speedometer ran its default 10 iterations; JetStream and MotionMark their standard suites.</li>
    <li>Video: a 1080p H.264 clip, muted and looped, measured for 30 s after it started.</li>
    <li>Runs per browser: ${esc(String(meta.runs || 1))}. Generated by <code>make browser-bench</code>.</li>
  </ul></details>
</main>
<script>
  document.querySelectorAll(".chart").forEach((c) => {
    const tip = c.querySelector(".tip");
    c.querySelectorAll(".row").forEach((g) => {
      g.addEventListener("pointermove", (e) => {
        tip.textContent = g.dataset.tip; tip.hidden = false;
        const r = c.getBoundingClientRect();
        tip.style.left = Math.min(e.clientX - r.left + 12, Math.max(0, r.width - tip.offsetWidth)) + "px";
        tip.style.top = (e.clientY - r.top - 34) + "px";
      });
      g.addEventListener("pointerleave", () => { tip.hidden = true; });
    });
  });
</script>
</body></html>
`;
fs.writeFileSync(OUT, html);
console.log(OUT);
