#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$repo_root"

rm -rf ci-artifacts
mkdir -p ci-artifacts/ui-screenshots

if [[ ! -d TestResults.xcresult ]]; then
  echo "No TestResults.xcresult was produced; skipping attachment export."
  exit 0
fi

xcrun xcresulttool export attachments \
  --path TestResults.xcresult \
  --output-path ci-artifacts/ui-screenshots

python3 - <<'PY'
import json
import shutil
from pathlib import Path

folder = Path("ci-artifacts/ui-screenshots")
manifest_path = folder / "manifest.json"
if not manifest_path.exists():
    print("No attachment manifest was produced.")
    raise SystemExit(0)

data = json.loads(manifest_path.read_text(encoding="utf-8"))
records = []


def walk(node):
    if isinstance(node, dict):
        if "exportedFileName" in node and "suggestedHumanReadableName" in node:
            records.append(node)
        for value in node.values():
            walk(value)
    elif isinstance(node, list):
        for value in node:
            walk(value)


walk(data)
named = folder / "named"
named.mkdir(exist_ok=True)

for record in records:
    source = folder / record["exportedFileName"]
    if not source.is_file():
        continue
    raw_name = str(record.get("suggestedHumanReadableName") or record["exportedFileName"])
    safe_name = "".join(
        character if (character.isalnum() or character in "._-") else "-"
        for character in raw_name
    ).strip("-") or "attachment"
    suffix = source.suffix or ".png"
    if safe_name.lower().endswith(suffix.lower()):
        target = named / safe_name
    else:
        target = named / (safe_name + suffix)
    shutil.copy2(source, target)
    print("Named attachment:", target.name)
PY
