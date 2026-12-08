#!/bin/sh
# Personal GNOME shortcuts used alongside Remy Tiling.
#
# Only the keys listed here are changed; every other GNOME shortcut is left
# as it is. Unlike scripts/configure.sh (inherited from Mosaic, which rewrites
# many GNOME shortcuts), this is safe to run at any time and is idempotent.
set -e

WM=org.gnome.desktop.wm.keybindings
SHELL_KEYS=org.gnome.shell.keybindings

gsettings set $WM minimize "['<Super>g']"
gsettings set $WM toggle-maximized "['<Super>f']"
gsettings set $WM switch-group "['<Alt>Page_Down']"
gsettings set $WM switch-group-backward "['<Shift><Alt>Page_Down']"

# Shift+Super+S belongs to Gradia (below), so GNOME's own screenshot UI keeps
# only its default Print key.
gsettings set $SHELL_KEYS show-screenshot-ui "['Print']"
gsettings set $SHELL_KEYS toggle-message-tray "['<Shift><Super>v']"

# Gradia area capture on Shift+Super+S, if the Gradia flatpak is installed and
# no Gradia shortcut exists yet (so an existing one is never duplicated).
MEDIA=org.gnome.settings-daemon.plugins.media-keys
GRADIA_PATH=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/remy-gradia/
if flatpak info be.alexandervanhee.gradia >/dev/null 2>&1; then
    existing=$(gsettings get $MEDIA custom-keybindings)
    has_gradia=no
    for p in $(echo "$existing" | tr -d "[]',"); do
        case "$(gsettings get $MEDIA.custom-keybinding:"$p" command)" in
            *be.alexandervanhee.gradia*) has_gradia=yes ;;
        esac
    done
    if [ "$has_gradia" = no ]; then
        gsettings set $MEDIA.custom-keybinding:$GRADIA_PATH name 'Gradia Area Capture'
        gsettings set $MEDIA.custom-keybinding:$GRADIA_PATH command 'flatpak run be.alexandervanhee.gradia --screenshot=INTERACTIVE'
        gsettings set $MEDIA.custom-keybinding:$GRADIA_PATH binding '<Shift><Super>s'
        python3 - "$GRADIA_PATH" <<'PY'
import ast, subprocess, sys
key = ["gsettings", "get", "org.gnome.settings-daemon.plugins.media-keys", "custom-keybindings"]
paths = ast.literal_eval(subprocess.check_output(key, text=True).replace("@as ", ""))
if sys.argv[1] not in paths:
    paths.append(sys.argv[1])
    subprocess.check_call(["gsettings", "set", key[2], key[3], str(paths)])
PY
        echo "Added Gradia shortcut on Shift+Super+S."
    fi
else
    echo "Gradia flatpak not installed: skipping its Shift+Super+S shortcut."
fi

echo "Applied personal GNOME shortcuts."
