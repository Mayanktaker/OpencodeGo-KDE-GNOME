#!/usr/bin/env python3
# © Mayanktaker Computers & Web Development | https://mayanktaker.com
# Contract checks for bin/opencode-usage against tools/api-contract.json —
# the same vectors the QML and GJS api.js implementations must satisfy.

import importlib.machinery
import importlib.util
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LOADER = importlib.machinery.SourceFileLoader("opencode_usage", os.path.join(ROOT, "bin", "opencode-usage"))
SPEC = importlib.util.spec_from_loader(LOADER.name, LOADER)
mod = importlib.util.module_from_spec(SPEC)
LOADER.exec_module(mod)

with open(os.path.join(ROOT, "tools", "api-contract.json"), encoding="utf-8") as fh:
    contract = json.load(fh)

failures = 0


def eq(actual, expected, label):
    global failures
    if actual != expected:
        print(f"FAIL: {label} (got {actual!r}, want {expected!r})")
        failures += 1


for case in contract["cookieCases"]:
    eq(mod.normalize_cookie(case["input"]), case["expected"], f"cookie normalize: {case['input']!r}")

for case in contract["workspaceCases"]:
    eq(mod.extract_workspace_id(case["input"]), case["expected"], f"workspace extract: {case['input']!r}")

for case in contract["percentCases"]:
    eq(mod.meter_percent(case["used"], case["limit"]), case["expected"],
       f"meter percent: {case['used']}/{case['limit']}")

model = mod.parse_console_go_status(contract["consolePayload"])
exp = contract["consolePayloadExpected"]
assert model is not None, "console payload must parse"
eq(model["isMock"], False, "console payload parses as live data")
eq(model["usagePercent"], exp["usagePercent"], "headline follows the weekly window")
eq(model["hourly"][0]["value"], exp["hourly"], "fiveHour meter percent")
eq(model["weekly"][0]["value"], exp["weekly"], "week meter percent")
eq(model["monthly"][0]["value"], exp["monthly"], "month meter percent")

# Tagged error payloads map onto the same user-facing reasons as the JS front-ends
for tag, needle in (("Unauthorized", "401"), ("Forbidden", "403"), ("BadRequest", "400")):
    _, reason = mod.parse_curl_payload(json.dumps({"_tag": tag}))
    ok = reason is not None and needle in reason
    if not ok:
        print(f"FAIL: _tag {tag} reason (got {reason!r})")
        failures += 1

if failures:
    print(f"{failures} cli contract test(s) failed")
    sys.exit(1)
print("All cli contract tests passed")
