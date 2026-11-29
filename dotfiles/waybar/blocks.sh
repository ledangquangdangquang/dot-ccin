#!/usr/bin/env bash
# Waybar custom blocks: same commands as dotfiles/i3status-rust/config.toml
case "$1" in
sys)
	read -r _ u1 n1 s1 i1 _ </proc/stat
	sleep 0.3
	read -r _ u2 n2 s2 i2 _ </proc/stat
	used=$(((u2 - u1) + (n2 - n1) + (s2 - s1)))
	idle=$((i2 - i1))
	total=$((used + idle))
	cpu=0
	[ "$total" -gt 0 ] && cpu=$((used * 100 / total))
	mt=$(awk '/MemTotal/{print $2}' /proc/meminfo)
	ma=$(awk '/MemAvailable/{print $2}' /proc/meminfo)
	ram=$(((mt - ma) * 100 / mt))
	vram=$(nvidia-smi --query-gpu=memory.used,memory.total --format=csv,noheader,nounits | awk -F', ' '{printf "%d", $1*100/$2}')
	printf ' %d%%  󰍛 %d%%  󰢮 %d%%\n' "$cpu" "$ram" "${vram:-0}"
	;;
bt)
	bluetoothctl show | grep -q 'Powered: yes' || {
		echo "󰂲"
		exit
	}
	d=$(bluetoothctl devices Connected | sed 's/\x1b\[[0-9;]*m//g' | cut -d' ' -f3- | head -1)
	[ -n "$d" ] && echo "󰂱 $d" || echo "󰂯"
	;;
vol)
	pactl get-sink-mute @DEFAULT_SINK@ | grep -q yes && {
		echo "󰝟"
		exit
	}
	v=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -o '[0-9]*%' | head -1 | tr -d %)
	if [ "$v" -lt 34 ]; then i=""; elif [ "$v" -lt 67 ]; then i=""; else i=""; fi
	echo "$i $v%"
	;;
esac
