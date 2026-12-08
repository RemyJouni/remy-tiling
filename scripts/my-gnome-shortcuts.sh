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

gsettings set $SHELL_KEYS show-screenshot-ui "['<Shift><Super>s', 'Print']"
gsettings set $SHELL_KEYS toggle-message-tray "['<Shift><Super>v']"

echo "Applied personal GNOME shortcuts."
