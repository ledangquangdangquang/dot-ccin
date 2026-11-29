#!/usr/bin/env bash
# Runs a media command on an F-key, unless F-keys are toggled off
# (see fkeys-toggle.sh), in which case it replays the real key instead.
set -euo pipefail

key="$1"
shift

if [ -e "$HOME/.cache/fkeys-media-off" ]; then
	if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
		# straight to the focused window: a virtual key press would hit this bind again
		hyprctl dispatch sendshortcut ", $key, activewindow" >/dev/null
	else
		xdotool key "$key"
	fi
else
	"$@"
fi
