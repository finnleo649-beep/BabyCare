#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

echo "::group::Xcode and Swift"
xcodebuild -version
swift --version
echo "::endgroup::"

echo "::group::Available simulators"
xcrun simctl list devices available
echo "::endgroup::"

# Pick the newest available iPhone runtime that can run an iOS 17+ app.
# Printing only the UDID on stdout keeps the shell variable clean.
simulator_udid="$(
python3 - <<'PY'
import json
import re
import subprocess
import sys

raw = subprocess.check_output(
    ["xcrun", "simctl", "list", "devices", "available", "--json"],
    text=True,
)
data = json.loads(raw)

candidates = []
for runtime, devices in data.get("devices", {}).items():
    match = re.search(r"\.iOS-(\d+)(?:-(\d+))?(?:-(\d+))?$", runtime)
    if not match:
        continue
    version = tuple(int(part) for part in match.groups() if part is not None)
    if version[0] < 17:
        continue
    for device in devices:
        name = device.get("name", "")
        if device.get("isAvailable") and name.startswith("iPhone"):
            candidates.append((version, name, device["udid"]))

if not candidates:
    raise SystemExit("No available iPhone simulator with an iOS 17+ runtime was found.")

# UI automation is more reliable on the regular iPhone models than on the
# iPhone Air simulator. Prefer the newest runtime and the shortest non-Air name.
non_air = [item for item in candidates if "Air" not in item[1]]
if non_air:
    candidates = non_air
candidates.sort(key=lambda item: (item[0], -len(item[1]), item[1]))
version, name, udid = candidates[-1]
print(
    "Selected simulator: {} (iOS {})".format(
        name,
        ".".join(str(part) for part in version),
    ),
    file=sys.stderr,
)
print(udid)
PY
)"

simulator_udid="$(printf '%s' "$simulator_udid" | tr -d '[:space:]')"
if [[ -z "$simulator_udid" ]]; then
  echo "Could not determine an iOS simulator UDID." >&2
  exit 1
fi
echo "Simulator UDID: $simulator_udid"

xcrun simctl boot "$simulator_udid" 2>/dev/null || true
xcrun simctl bootstatus "$simulator_udid" -b

rm -rf "$repo_root/TestResults.xcresult"

xcodebuild \
  -project BabyCare.xcodeproj \
  -scheme BabyCare \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$simulator_udid" \
  -parallel-testing-enabled NO \
  -resultBundlePath "$repo_root/TestResults.xcresult" \
  test
