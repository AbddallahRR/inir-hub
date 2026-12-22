#!/usr/bin/env bash
set -euo pipefail

PLUGIN_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/inir/plugins"
PLUGIN_FILE="$PLUGIN_DIR/dualsense-led.json"

case "${1:-list}" in
  leave)
    exit 0
    ;;
  toggle)
    id="${2:-}"
    [[ "$id" == "enabled" ]] || exit 2
    mkdir -p "$PLUGIN_DIR"
    python3 - "$PLUGIN_FILE" <<'PY'
import json, os, sys
path = sys.argv[1]
data = {}
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            loaded = json.load(fh)
        if isinstance(loaded, dict):
            data = loaded
    except Exception:
        data = {}
data["enabled"] = not bool(data.get("enabled", False))
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as fh:
    json.dump(data, fh, indent=2)
    fh.write("\n")
os.replace(tmp, path)
PY
    ;;
  list)
    ;;
  *)
    exit 2
    ;;
esac

python3 - "$PLUGIN_FILE" <<'PY'
import json, os, sys
path = sys.argv[1]
enabled = False
if os.path.isfile(path):
    try:
        with open(path, "r", encoding="utf-8") as fh:
            loaded = json.load(fh)
        if isinstance(loaded, dict):
            enabled = bool(loaded.get("enabled", False))
    except Exception:
        enabled = False
print(json.dumps([{
    "id": "enabled",
    "label": "Sync lightbar with accent color",
    "on": enabled,
    "lead": True,
    "note": "Matches the connected DualSense lightbar to your system accent color",
}]))
PY
