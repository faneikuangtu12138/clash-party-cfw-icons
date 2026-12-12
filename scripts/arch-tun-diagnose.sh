#!/usr/bin/env bash
# Local, read-only diagnostics. No network, elevated privileges, or config dumps.
set -u
export LC_ALL=C
kernel=$(uname -r)
printf 'Running kernel: %s\n' "$kernel"
pacman -Q clash-party-cfw-icons-bin linux linux-lts linux-zen linux-hardened kmod systemd iproute2 nftables libcap glib2 dbus networkmanager gnome-shell 2>/dev/null || :
for path in "/usr/lib/modules/$kernel/kernel" /sys/class/misc/tun /dev/net/tun /sys/class/net/Mihomo /usr/share/libalpm/hooks/05-clash-party-tun.hook /usr/lib/clash-party/prepare-tun; do
    if [[ -e $path ]]; then
        stat -Lc '%n %F uid=%u mode=%a' "$path"
    else
        printf '%s missing\n' "$path"
    fi
done
for core in /opt/clash-party/resources/sidecar/mihomo{,-alpha,-smart}; do
    [[ -f $core ]] || continue
    stat -c '%n uid=%u mode=%a' "$core"
    if findmnt -no OPTIONS -T "$core" | grep -Eq '(^|,)nosuid(,|$)'; then
        printf 'nosuid is set for %s\n' "$core"
    fi
done
if [[ -r /var/log/pacman.log ]]; then
    grep -E '\[ALPM\] (upgraded (linux(-lts|-zen|-hardened)?|kmod|clash-party-cfw-icons-bin) |running .05-clash-party-tun\.hook)' /var/log/pacman.log | tail -n 12
fi
# Return only fixed categories, never the original log line, addresses or profile.
logs="${XDG_CONFIG_HOME:-$HOME/.config}/mihomo-party/logs"
shopt -s nullglob
files=("$logs"/core-*.log)
if (( ${#files[@]} > 2 )); then files=("${files[@]: -2}"); fi
for file in "${files[@]}"; do
    [[ -r $file ]] || continue
    awk '
      /Start TUN listening error|configure tun interface:/ {
        cause = "other"
        if (/no such device|no such file/) cause = "missing"
        else if (/not permitted|permission denied/) cause = "permission"
        else if (/device or resource busy/) cause = "busy"
        else if (/file exists/) cause = "conflict"
        print "TUN failure", cause
      }
      /Tun adapter listening at/ {print "TUN started"}
    ' "$file" | tail -n 8
done
