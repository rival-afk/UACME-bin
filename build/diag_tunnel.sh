#!/bin/bash
echo "=== display manager ==="
systemctl status display-manager --no-pager -l 2>&1 | head -12 || true
echo "=== graphical target ==="
systemctl get-default
echo "=== desktop procs ==="
ps -eo user,pid,cmd | grep -E 'gnome-shell|kwin|plasmashell|xfce4-session|startx|Xorg|gdm|Xvfb' | grep -v grep | head -20 || true
echo "=== reverse tunnel procs ==="
ps -eo user,pid,ppid,cmd | grep -E 'ssh .*8023|autossh|rsh .*vps' | grep -v grep | head -20 || true
echo "=== tunnel systemd units ==="
systemctl list-units --all --no-pager 2>/dev/null | grep -iE 'autossh|tunnel|rsh' | head -20 || true
echo "=== user units ==="
for u in $(ls /home 2>/dev/null); do
    echo "-- $u --"
    runuser -u "$u" -- systemctl --user list-units --all --no-pager 2>/dev/null | grep -iE 'autossh|tunnel|rsh' | head -10 || true
done
