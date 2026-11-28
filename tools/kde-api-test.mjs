// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Node-driven checks for contents/code/api.js (the QML JS library): the file has
// no exports, so it runs in a vm context and its globals are asserted directly.
// Run by .github/workflows/validate.sh — no Qt or display needed.

import fs from 'node:fs';
import vm from 'node:vm';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const src = fs.readFileSync(path.join(root, 'contents/code/api.js'), 'utf8');
const ctx = vm.createContext({ console, Date, Math, JSON, Number, Object, String });
vm.runInContext(src, ctx, { filename: 'api.js' });

let failures = 0;
const ok = (cond, msg) => { if (!cond) { console.error('FAIL: ' + msg); failures++; } };
const eq = (a, b, msg) => ok(a === b, `${msg} (got ${JSON.stringify(a)}, want ${JSON.stringify(b)})`);

const WS = 'wrk_node1234567890';
// Parsed-payload builder with real micro-cent meters, matching parseConsoleGoStatus output
const data = percents => ({
    isMock: false,
    resetSeconds: { hourly: 3600, weekly: 3 * 86400, monthly: 20 * 86400 },
    hourly: [{ usedMicroCents: percents.h * 1e7, limitMicroCents: 1e9 }],
    weekly: [{ usedMicroCents: percents.w * 2e7, limitMicroCents: 2e9 }],
    monthly: [{ usedMicroCents: percents.m * 2e8, limitMicroCents: 2e10 }],
});

// The console serializes BigInt micro-cents as strings; the history path must accept both
const stringy = data({ h: 50, w: 40, m: 20 });
stringy.weekly[0].usedMicroCents = '800000000';
stringy.weekly[0].limitMicroCents = '2000000000';
const stringStore = ctx.historyAppend(null, 'wrk_strings', stringy, 1000000);
eq(stringStore.samples.length, 1, 'string-typed micro-cents still sample');
eq(ctx.historyTrend(stringStore, 'weekly', 1000000)[0].pct, 40, 'string micro-cents derive the right percent');

// --- append: dedupe, cap, workspace reset, mock rejection ---
let store = ctx.historyAppend(null, WS, data({ h: 50, w: 40, m: 20 }), 1000000);
eq(store.samples.length, 1, 'append adds one sample');
eq(store.ws, WS, 'store keyed to workspace');
store = ctx.historyAppend(store, WS, data({ h: 51, w: 41, m: 21 }), 1000000 + 60000);
eq(store.samples.length, 1, 'append inside the 5-minute gap refreshes the same sample');
store = ctx.historyAppend(store, WS, data({ h: 52, w: 42, m: 22 }), 1000000 + 60000 + 300001);
eq(store.samples.length, 2, 'append past the gap records a new sample');
const swapped = ctx.historyAppend(store, 'org_other', data({ h: 1, w: 1, m: 1 }), 2000000);
eq(swapped.samples.length, 1, 'workspace mismatch resets the series');
const mocked = ctx.historyAppend(null, WS, { isMock: true, hourly: [], weekly: [], monthly: [] }, 3000000);
eq(mocked.samples.length, 0, 'mock data never samples');

// --- config round trip through the JSON string ---
const persisted = JSON.stringify(store);
const reloaded = ctx.historyFromConfig(persisted, WS);
eq(reloaded.samples.length, store.samples.length, 'config round trip keeps samples');
eq(ctx.historyFromConfig(persisted, 'wrk_elsewhere').samples.length, 0, 'foreign workspace ignored');
eq(ctx.historyFromConfig('{oops', WS).samples.length, 0, 'corrupt string degrades to empty');
eq(ctx.historyFromConfig('', WS).samples.length, 0, 'empty string degrades to empty');

// --- pace: slope, projection, silence on decline or thin data ---
const now = Date.now();
const paced = { ws: WS, samples: [
    { t: now - 30 * 60000, m: { weekly: [4e8, 1e9] } },
    { t: now, m: { weekly: [7e8, 1e9] } },
] };
const pace = ctx.historyPace(paced, 'weekly', 3600, now);
ok(pace, 'upward climb yields a pace estimate');
eq(Math.round(pace.ratePctPerHour), 60, 'slope is 30% over half an hour');
ok(pace.projectedPct >= 130 && pace.projectedPct < 131, 'weekly projected past 100% before reset');
const declined = { ws: WS, samples: [
    { t: now - 30 * 60000, m: { weekly: [7e8, 1e9] } },
    { t: now, m: { weekly: [4e8, 1e9] } },
] };
ok(ctx.historyPace(declined, 'weekly', 3600, now) === null, 'declining usage stays silent');
ok(ctx.historyPace(paced, 'weekly', 0, now) === null, 'unknown reset window stays silent');
eq(ctx.historyPaceText(pace), '⚠ ~130%', 'over-limit projection warns');
eq(ctx.historyPaceText({ ratePctPerHour: 1, projectedPct: 84.4 }), '↗ ~84%', 'on-pace projection reads calmly');
eq(ctx.historyPaceText(null), '', 'no pace renders no chip');

// --- trend window trimming ---
const trend = ctx.historyTrend({ ws: WS, samples: [
    { t: now - 25 * 3600000, m: { weekly: [1e8, 1e9] } },
    { t: now - 3600000, m: { weekly: [5e8, 1e9] } },
    { t: now, m: { weekly: [6e8, 1e9] } },
] }, 'weekly', now);
eq(trend.length, 2, 'samples older than 24h drop out');
eq(trend[trend.length - 1].pct, 60, 'percent derived from micro-cents');

// --- sample cap keeps the config blob small ---
const flooded = { ws: WS, samples: [] };
for (let i = 0; i < ctx.HISTORY_MAX_SAMPLES + 10; i++) {
    flooded.samples.push({ t: i * ctx.HISTORY_MIN_GAP_MS, m: { weekly: [1e8, 1e9] } });
}
const settled = ctx.historyAppend(flooded, WS, data({ h: 9, w: 9, m: 9 }), (ctx.HISTORY_MAX_SAMPLES + 10) * ctx.HISTORY_MIN_GAP_MS + 1);
eq(settled.samples.length, ctx.HISTORY_MAX_SAMPLES, 'series capped at the maximum sample count');
ok(JSON.stringify(settled).length < 40000, 'capped store stays a small config blob');

// --- tray badge helpers (panel pill + square tray cell) ---
const parsed = {
    isMock: false,
    usagePercent: 40,
    planName: 'OpenCode Go Usage Tracker',
    resetSeconds: { hourly: 3600, weekly: 3 * 86400, monthly: 20 * 86400 },
    hourly: [{ value: 50, maxValue: 100 }],
    weekly: [{ value: 40, maxValue: 100 }],
    monthly: [{ value: 20, maxValue: 100 }],
};
eq(ctx.trayMetricValue(parsed, 'weekly'), 40, 'weekly badge follows the headline percent');
eq(ctx.trayMetricValue(parsed, 'hourly'), 50, 'rolling badge reads the 5h window');
eq(ctx.trayMetricValue(parsed, 'monthly'), 20, 'monthly badge reads the month window');
eq(ctx.trayMetricValue(parsed, 'all'), 50, 'all picks the highest window');
eq(ctx.trayMetricValue(null, 'weekly'), null, 'no payload yields no percentage');
eq(ctx.trayBadgeText(parsed, 'weekly', false), '40%', 'panel badge keeps the percent sign');
eq(ctx.trayBadgeText(parsed, 'weekly', true), '40', 'tray cell drops the percent sign');
eq(ctx.trayBadgeText(parsed, 'all', false), '5h 50% · W 40% · M 20%', 'panel all-mode shows the legend');
eq(ctx.trayBadgeText(parsed, 'all', true), '50', 'tray all-mode falls back to one number');
eq(ctx.trayBadgeText(parsed, 'none', false), '', 'none hides the badge');
eq(ctx.trayBadgeText(null, 'weekly', false), '', 'no payload renders no badge');
eq(ctx.nextTrayMetric('weekly', 1), 'hourly', 'scroll forward moves to the rolling window');
eq(ctx.nextTrayMetric('weekly', -1), 'none', 'scroll back moves to the hidden badge');
eq(ctx.nextTrayMetric('none', 1), 'weekly', 'scrolling wraps back to weekly');
eq(ctx.nextTrayMetric('bogus', 1), 'hourly', 'unknown mode starts from weekly');

// --- tray tooltip lines ---
ok(ctx.trayTooltipMain(parsed, 'weekly', '').indexOf('Weekly 40%') !== -1, 'tooltip headline names the window');
eq(ctx.trayTooltipMain(null, 'weekly', 'Session expired'), 'OpenCode Go — connection problem', 'error headline stays short');
ok(ctx.trayTooltipSub(parsed, 'weekly', '').indexOf('resets in 3d') !== -1, 'tooltip lists reset countdowns');
ok(ctx.trayTooltipSub(parsed, 'weekly', 'Session expired').indexOf('Session expired') === 0, 'error leads the tooltip body');
ok(ctx.trayTooltipSub({ ...parsed, isMock: true }, 'weekly', '').indexOf('Demo Mode') !== -1, 'demo data is called out');
eq(ctx.trayTooltipSub(null, 'weekly', ''), '', 'no payload leaves the body empty');

// --- console URL used by the context menu entry ---
eq(ctx.consoleUrl('wrk_01EXAMPLE0000000000000000'), 'https://opencode.ai/console/wrk_01EXAMPLE0000000000000000/go', 'workspace builds the Go page');
eq(ctx.consoleUrl('https://opencode.ai/console/wrk_abc/go'), 'https://opencode.ai/console/wrk_abc/go', 'pasted URL still resolves to the Go page');
eq(ctx.consoleUrl(''), 'https://opencode.ai/console', 'no workspace opens the bare console');

// --- shared contract fixture (tools/api-contract.json) ---
// The same vectors are asserted against gnome-extension/api.js and bin/opencode-usage
const contract = JSON.parse(fs.readFileSync(path.join(root, 'tools/api-contract.json'), 'utf8'));

for (const c of contract.cookieCases) {
    eq(ctx.buildCookieHeader(c.input), c.expected, `cookie normalize: ${JSON.stringify(c.input)}`);
}
for (const c of contract.workspaceCases) {
    eq(ctx.extractWorkspaceId(c.input), c.expected, `workspace extract: ${JSON.stringify(c.input)}`);
}
for (const c of contract.authErrorCases) {
    eq(ctx.isAuthError(c.input), c.expected, `auth error detect: ${JSON.stringify(c.input)}`);
}
for (const c of contract.percentCases) {
    eq(ctx.meterPercent(ctx.toMicroCents(c.used), ctx.toMicroCents(c.limit)), c.expected,
        `meter percent: ${c.used}/${c.limit}`);
}
// Full console payload through the real parser, then per-window percentages
const live = ctx.parseAnyResponse(JSON.stringify(contract.consolePayload));
const exp = contract.consolePayloadExpected;
eq(live.isMock, false, 'console payload parses as live data');
eq(live.usagePercent, exp.usagePercent, 'headline follows the weekly window');
eq(live.hourly[0].value, exp.hourly, 'fiveHour meter percent');
eq(live.weekly[0].value, exp.weekly, 'week meter percent');
eq(live.monthly[0].value, exp.monthly, 'month meter percent');
ok(live.hourly[0].usedFormatted.indexOf('$') === 0, 'micro-cents formatted as currency');
// curl stdout/stderr/exitCode -> {error, data, httpStatus}
for (const c of contract.curlParseCases) {
    const r = ctx.parseCurlOutput(c.stdout, c.stderr, c.exitCode);
    const label = `curl parse (${c.name})`;
    eq(Boolean(r.error), c.expect.hasError, `${label}: error presence`);
    eq(Boolean(r.data), c.expect.hasData, `${label}: data presence`);
    eq(r.httpStatus, c.expect.httpStatus, `${label}: httpStatus`);
    if (c.expect.errorContains) ok(String(r.error).indexOf(c.expect.errorContains) !== -1, `${label}: error text`);
}

// historySnapshotData, formatUsageSummary, and statusBadgeMeta
eq(ctx.historySnapshotData(null, 'wrk_1'), null, 'snapshot null on empty store');
const snapStore = ctx.historyAppend({ ws: 'wrk_1', samples: [] }, 'wrk_1', live, 1700000000000);
eq(ctx.historySnapshotData(snapStore, 'wrk_other'), null, 'snapshot null on workspace mismatch');
const snap = ctx.historySnapshotData(snapStore, 'wrk_1');
ok(snap !== null && snap.isStale === true && snap.isMock === false, 'snapshot builds stale live-shaped payload');
eq(snap.usagePercent, live.usagePercent, 'snapshot preserves weekly percentage');
ok(ctx.formatUsageSummary(live).indexOf('Weekly:') !== -1, 'summary formats weekly window');
ok(ctx.formatUsageSummary(snap).indexOf('Stale') !== -1, 'summary marks stale snapshot');
eq(ctx.statusBadgeMeta(null, '').label, 'LOADING', 'status badge loading');
eq(ctx.statusBadgeMeta(live, '').label, 'LIVE', 'status badge live');
eq(ctx.statusBadgeMeta(snap, '').label, 'STALE', 'status badge stale');
eq(ctx.statusBadgeMeta(live, 'Auth Cookie is invalid or expired.').label, 'AUTH ERROR', 'status badge auth error');

if (failures > 0) { console.error(`${failures} kde api test(s) failed`); process.exit(1); }
console.log('All kde api tests passed');
