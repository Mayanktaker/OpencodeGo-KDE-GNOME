// © Mayanktaker Computers & Web Development | https://mayanktaker.com
// Shared-contract parity test: asserts gnome-extension/api.js against
// tools/api-contract.json, the same fixture tools/kde-api-test.mjs and
// tools/cli-contract-test.py use for the KDE QML and Python implementations.

import GLib from 'gi://GLib';
import * as Api from '../api.js';

let failures = 0;
function ok(cond, msg) {
    if (!cond) { console.error('FAIL: ' + msg); failures++; }
}
function eq(a, b, msg) { ok(a === b, msg + ' (got ' + JSON.stringify(a) + ', want ' + JSON.stringify(b) + ')'); }

const [readOk, raw] = GLib.file_get_contents('../tools/api-contract.json');
if (!readOk) throw new Error('could not read tools/api-contract.json');
const contract = JSON.parse(new TextDecoder().decode(raw));

for (const c of contract.cookieCases) {
    eq(Api.buildCookieHeader(c.input), c.expected, `cookie normalize: ${JSON.stringify(c.input)}`);
}
for (const c of contract.workspaceCases) {
    eq(Api.extractWorkspaceId(c.input), c.expected, `workspace extract: ${JSON.stringify(c.input)}`);
}
for (const c of contract.authErrorCases) {
    eq(Api.isAuthError(c.input), c.expected, `auth error detect: ${JSON.stringify(c.input)}`);
}
for (const c of contract.percentCases) {
    eq(Api.meterPercent(Api.toMicroCents(c.used), Api.toMicroCents(c.limit)), c.expected,
        `meter percent: ${c.used}/${c.limit}`);
}

const live = Api.parseAnyResponse(JSON.stringify(contract.consolePayload));
const exp = contract.consolePayloadExpected;
eq(live.isMock, false, 'console payload parses as live data');
eq(live.usagePercent, exp.usagePercent, 'headline follows the weekly window');
eq(live.hourly[0].value, exp.hourly, 'fiveHour meter percent');
eq(live.weekly[0].value, exp.weekly, 'week meter percent');
eq(live.monthly[0].value, exp.monthly, 'month meter percent');
ok(String(live.hourly[0].usedFormatted).indexOf('$') === 0, 'micro-cents formatted as currency');

for (const c of contract.curlParseCases) {
    const r = Api.parseCurlOutput(c.stdout, c.stderr, c.exitCode);
    const label = `curl parse (${c.name})`;
    eq(Boolean(r.error), c.expect.hasError, `${label}: error presence`);
    eq(Boolean(r.data), c.expect.hasData, `${label}: data presence`);
    eq(r.httpStatus, c.expect.httpStatus, `${label}: httpStatus`);
    if (c.expect.errorContains)
        ok(String(r.error).indexOf(c.expect.errorContains) !== -1, `${label}: error text`);
}

if (failures > 0) {
    console.error(failures + ' contract test(s) failed');
    throw new Error(failures + ' contract test(s) failed');
}
print('All api contract tests passed');
