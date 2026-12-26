#!/usr/bin/env bash
# Retake the README screenshots and record the demo video, on an empty workspace 9 of the focused monitor (Hyprland).
# Private data never shows: tasks, clipboard, notes, Wi-Fi/Bluetooth names come from a throwaway demo home.
# Usage: bash assets/capture.sh   (about 80s, hands off; overwrites the PNGs and demo.gif next to this script;
# the full video goes to ~/Videos/Screencasts/dot-ccin-demo.mp4, too big for git)
set -euo pipefail

if [ -z "${CAPTURE_TOOLS:-}" ]; then
	cd "$(dirname "$0")/.."
	CAPTURE_TOOLS=1 exec nix shell --inputs-from . nixpkgs#wf-recorder nixpkgs#grim nixpkgs#cliphist nixpkgs#imagemagick -c bash assets/capture.sh
fi
: "${HYPRLAND_INSTANCE_SIGNATURE:?run this in a Hyprland session}"

repo=$PWD out=$PWD/assets ws=9
video=$HOME/Videos/Screencasts/dot-ccin-demo.mp4
mkdir -p "${video%/*}"
if [ "$(hyprctl clients -j | jq "[.[] | select(.workspace.id == $ws)] | length")" != 0 ]; then
	echo "workspace $ws is not empty, aborting" >&2
	exit 1
fi
d=$(mktemp -d)
monitor=$(hyprctl monitors -j | jq -r '.[] | select(.focused).name')
prev=$(hyprctl activeworkspace -j | jq .id)
special=$(hyprctl monitors -j | jq -r '.[] | select(.focused).specialWorkspace.name | ltrimstr("special:")')
paused=$(dunstctl is-paused)
pids=()

cleanup() {
	trap - EXIT INT TERM
	set +e
	[ -n "${rec:-}" ] && kill -INT "$rec" 2>/dev/null && wait "$rec"
	close_menu
	hyprctl clients -j | jq -r ".[] | select(.workspace.id == $ws).address" |
		while read -r a; do hyprctl dispatch closewindow "address:$a" >/dev/null; done
	[ ${#pids[@]} -gt 0 ] && kill "${pids[@]}" 2>/dev/null
	hyprctl dispatch workspace "$prev" >/dev/null
	[ -n "$special" ] && hyprctl dispatch togglespecialworkspace "$special" >/dev/null
	dunstctl set-paused "$paused"
	rm -rf "$d"
}
trap cleanup EXIT INT TERM

pause() { sleep "${1:-1.5}"; }
shot() { grim -o "$monitor" "$out/$1"; }
# shot of one window only
window_shot() {
	local g
	g=$(hyprctl clients -j | jq -r --arg c "$1" 'first(.[] | select(.class == $c)) | "\(.at[0]),\(.at[1]) \(.size[0])x\(.size[1])"')
	grim -g "$g" "$out/$2"
}
close() { hyprctl dispatch closewindow "class:^$1\$" >/dev/null; pause 0.5; }
close_menu() { pkill -x '\.?rofi(-wrapped)?' 2>/dev/null || true; }
# caption for the video from now on
say() { printf '%s\t%s\n' "$(date +%s.%N)" "$1" >>"$d/captions"; }
tile() { alacritty --class shot -o font.size=11 --working-directory "$repo" "$@" >/dev/null 2>&1 & pause 1.2; }
menu_shot() { "$1" >/dev/null 2>&1 & pause 1.8; shot "$2"; close_menu; pause 0.4; }

# ── demo data ──
mkdir -p "$d/.config" "$d/.cache" "$d/notes" "$d/run"
ln -s ~/.config/theme "$d/.config/theme"
ln -s ~/Music "$d/Music"
[ -e ~/.face ] && ln -s ~/.face "$d/.face"
printf 'doing\tWrite the README\t2\ntodo\tRecord a demo\t0\ntodo\tPick a wallpaper\t0\ndone\tPort i3 to Hyprland\t4\n' >"$d/.cache/pomodoro-tasks"
printf 'work\trun\t%s\n' "$(($(date +%s) + 1123))" >"$d/.cache/pomodoro-timer"
export CLIPHIST_DB_PATH="$d/clip.db"
for text in 'nix flake check' 'https://github.com/ledangquangdangquang/dot-ccin' '#cba6f7'; do printf '%s' "$text" | cliphist store; done
magick "$repo/Wallpapers/wallpaper.png" -resize 640x "$d/clip.png"
cliphist store <"$d/clip.png"
printf '# Today\n\n- [x] Rebuild\n- [ ] Take a break\n- [ ] Ship it\n' >"$d/notes/today.md"
cp -r "$repo/dotfiles/quickshell" "$d/qs"
cat >"$d/qs/scripts/quick" <<'Q'
#!/bin/sh
echo '{"bat":"87","batst":"Charging","vol":60,"mute":false,"bright":80,"wifi":true,"ssid":"Home","bt":true,"btdev":"Headphones","profile":"balanced","air":false,"night":"","dnd":false,"gray":false,"ime":true}'
Q
HOME=$d qs -p "$d/qs" >/dev/null 2>&1 &
pids+=($!)
# own start page: default shortcuts, science headlines instead of the day's wars
sed 's#topic/WORLD#topic/SCIENCE#' modules/firefox/newtab-server.py >"$d/newtab-server.py"
HOME=$d XDG_RUNTIME_DIR=$d/run NEWTAB_PORT=8919 NEWTAB_DIR=$repo/dotfiles/newtab python3 "$d/newtab-server.py" >/dev/null 2>&1 &
pids+=($!)
curl -s --retry 5 --retry-connrefused http://127.0.0.1:8919/feeds.json >/dev/null # fill the feed cache before recording
dropdown() { qs ipc -p "$d/qs" call dropdown toggle "$1"; }

# ── scenes ──
dunstctl set-paused true # no private notification (or its sound) in the video
[ -n "$special" ] && hyprctl dispatch togglespecialworkspace "$special" >/dev/null
hyprctl dispatch workspace $ws >/dev/null
hyprctl dispatch movecursor 1 1079 >/dev/null
pause 2
wf-recorder -y -o "$monitor" -r 60 -c libx264 -p crf=18 -p preset=veryfast -x yuv420p -f "$d/raw.mp4" >"$d/rec.log" 2>&1 &
rec=$!
say 'dot-ccin · Hyprland + i3 on Ubuntu, built with Nix'
pause 3
shot desktop-clean.png

say 'Auto 70/30 tiling'
tile -e btop
tile -e nvim -c 'set nowrap' modules/theme.nix
tile --hold -e fastfetch --logo-position top
pause 2
shot desktop-busy.png

say 'Dashboard · click the clock'
dropdown dashboard
pause 3
shot dashboard.png
dropdown dashboard
pause 0.5
say 'Quick settings · click the power icon'
dropdown power
pause 2.5
shot quick-settings.png
dropdown power
close shot; close shot; close shot

say 'Clipboard history with images · Mod+v'
float-term clipboard-history clipboard-history >/dev/null 2>&1 &
pause 2.2
window_shot clipboard-history clipboard.png
close clipboard-history
say 'Tasks + pomodoro · Mod+t'
float-term pomodoro-task env HOME="$d" pomodoro-task >/dev/null 2>&1 &
pause 2.2
window_shot pomodoro-task pomodoro.png
close pomodoro-task
say 'Lofi player · Mod+m'
float-term lofi-player lofi-player >/dev/null 2>&1 &
pause 2
window_shot lofi-player lofi.png
close lofi-player
say 'Lunar calendar · Mod+c'
float-term --size 46x23 lunar-calendar lunar-calendar >/dev/null 2>&1 &
pause 2
window_shot lunar-calendar calendar.png
close lunar-calendar
say 'Yazi file manager · Mod+e'
# in dotfiles/, so the parent column lists the repo, not the home folder
(cd "$repo/dotfiles" && exec kitty --class yazi-popup env YAZI_POPUP=1 yazi) >/dev/null 2>&1 &
pause 2.5
window_shot yazi-popup yazi.png
close yazi-popup
say 'Sticky notes · Mod+n'
alacritty --class sticky-note -o font.size=12 -e nvim -S ~/.config/nvim/sticky.lua "$d/notes/today.md" >/dev/null 2>&1 &
pause 2.5
close sticky-note

say 'Power menu · Mod+x'
menu_shot power-menu rofi-power.png
say 'Maintenance menu · Mod+Shift+u'
menu_shot maint-menu rofi-maint.png
say 'Wallpaper picker · Mod+p'
menu_shot wallpaper-menu rofi-wallpaper.png

say 'Firefox start page'
before=$(hyprctl clients -j | jq -c '[.[].address]')
firefox --new-window http://127.0.0.1:8919/ >/dev/null 2>&1 &
fx=
for _ in $(seq 30); do
	fx=$(hyprctl clients -j | jq -r --argjson b "$before" 'first(.[] | select((.class | test("firefox"; "i")) and (.address as $a | $b | index($a) | not)).address) // empty')
	[ -n "$fx" ] && break
	pause 0.2
done
[ -n "$fx" ] || { echo "no Firefox window" >&2; exit 1; }
hyprctl --batch "dispatch movetoworkspacesilent $ws,address:$fx ; dispatch workspace $ws ; dispatch focuswindow address:$fx" >/dev/null
pause 3
shot firefox-newtab.png
say 'Focus mode blocks feeds and videos · Mod+f'
touch -d '37 minutes ago' "$d/run/focus-mode"
firefox http://127.0.0.1:8919/ >/dev/null 2>&1 &
pause 3
shot focus-mode.png
hyprctl dispatch closewindow "address:$fx" >/dev/null
pause 0.8

say 'github.com/ledangquangdangquang/dot-ccin'
pause 2.5
end=$(date +%s.%N)
kill -INT "$rec"; wait "$rec" || true; rec=
# the recorder takes a moment to start: count back from the end so captions line up
start=$(awk -v e="$end" -v len="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$d/raw.mp4")" 'BEGIN { printf "%.3f", e - len }')

# ── video: burn the captions in, then a small GIF for the README ──
font=$(fc-match -f '%{file}' 'DepartureMono Nerd Font')
filter=$(awk -F'\t' -v s="$start" -v e="$end" -v font="$font" -v d="$d" '
	{ t[NR] = (NR == 1 ? 0 : $1 - s); f = d "/cap" NR; printf "%s", $2 > f; close(f) }
	END { t[NR + 1] = e - s + 5
		for (i = 1; i <= NR; i++) printf "%sdrawtext=fontfile=%s:textfile=%s/cap%d:expansion=none:fontsize=33:fontcolor=0xcdd6f4:box=1:boxcolor=0x11111b@0.88:boxborderw=16:x=(w-tw)/2:y=h-90:enable=between(t\\,%.2f\\,%.2f)", (i > 1 ? "," : ""), font, d, i, t[i], t[i + 1] }' "$d/captions")
ffmpeg -y -loglevel error -i "$d/raw.mp4" -vf "$filter" -c:v libx264 -preset slow -crf 23 -pix_fmt yuv420p -movflags +faststart "$video"
ffmpeg -y -loglevel error -i "$video" -vf 'setpts=PTS/1.5,fps=8,scale=800:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=96[p];[b][p]paletteuse=dither=none:diff_mode=rectangle' "$out/demo.gif"
echo "done: $out, $video"
