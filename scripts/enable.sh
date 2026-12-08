#!/bin/sh
# Enable Remy Tiling and disable Mosaic, in a way that also works on Wayland.
#
# On Wayland a newly installed extension is unknown to the running shell until
# the next login, so `gnome-extensions enable` fails. Editing the
# enabled/disabled lists directly makes it load at the next login.
set -e

UUID="${1:-hello@remyjouni.dev}"
MOSAIC="gnome-mosaic@jardon.github.com"

gnome-extensions disable "$MOSAIC" 2>/dev/null || true
gnome-extensions enable "$UUID" 2>/dev/null || true

python3 - "$UUID" "$MOSAIC" <<'EOF'
import ast, subprocess, sys

uuid, mosaic = sys.argv[1], sys.argv[2]

def get(key):
    out = subprocess.check_output(
        ["gsettings", "get", "org.gnome.shell", key], text=True)
    return ast.literal_eval(out.replace("@as ", ""))

def put(key, value):
    subprocess.check_call(
        ["gsettings", "set", "org.gnome.shell", key, str(value)])

enabled = [x for x in get("enabled-extensions") if x != mosaic]
disabled = [x for x in get("disabled-extensions") if x != uuid]
if uuid not in enabled:
    enabled.append(uuid)
if mosaic not in disabled:
    disabled.append(mosaic)

put("enabled-extensions", enabled)
put("disabled-extensions", disabled)
subprocess.check_call(
    ["gsettings", "set", "org.gnome.shell", "disable-user-extensions", "false"])
print(f"Enabled {uuid} (Mosaic disabled). Log out and back in to load it.")
EOF
