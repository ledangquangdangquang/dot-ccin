#!/usr/bin/env bash
# focus-or-workspace.sh l|r: focus the window on that side; if there is none, go on to the next workspace.
set -euo pipefail

case "$1" in
l) sign=-1 ws=e-1 ;;
r) sign=1 ws=e+1 ;;
*) exit 2 ;;
esac

active="$(hyprctl activewindow -j)" # {} on an empty workspace
if jq -e '.floating' <<<"$active" >/dev/null; then
	exec hyprctl dispatch movefocus "$1"
fi

# By address, not movefocus: that wraps around or jumps to another monitor at the edge.
# Only windows level with this one count, not those above/below it (Mod+O split)
target="$(hyprctl clients -j | jq -r --argjson a "$active" --argjson s "$sign" '
	[.[] | select(.workspace.id == $a.workspace.id and .mapped and (.hidden or .floating | not))
		| select(.at[1] < $a.at[1] + $a.size[1] and $a.at[1] < .at[1] + .size[1])
		| .dx = (.at[0] - $a.at[0]) * $s | select(.dx > 0)]
	| min_by([.dx, (.at[1] - $a.at[1] | fabs)]) | .address // empty')"

if [ -z "$target" ]; then
	hyprctl dispatch workspace "$ws"
	# Enter from the side we came from, not at the window focused last time
	id="$(hyprctl activeworkspace -j | jq .id)"
	target="$(hyprctl clients -j | jq -r --argjson id "$id" --argjson s "$sign" '
		[.[] | select(.workspace.id == $id and .mapped and (.hidden or .floating | not))]
		| min_by(.at[0] * $s) | .address // empty')"
fi
[ -z "$target" ] || hyprctl dispatch focuswindow "address:$target"
