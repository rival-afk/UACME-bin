#!/bin/bash
# Disable automatic sleep / idle suspend on debian.
set -e

echo "=== before ==="
systemctl is-enabled sleep.target suspend.target hibernate.target hybrid-sleep.target 2>/dev/null || true

systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

mkdir -p /etc/systemd/logind.conf.d
cat > /etc/systemd/logind.conf.d/99-no-idle-sleep.conf <<'EOF'
[Login]
IdleAction=ignore
HandleSuspendKey=ignore
HandleHibernateKey=ignore
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF

# Some desktop environments have their own idle settings.
for u in $(ls /home 2>/dev/null); do
    [ -d "/home/$u" ] || continue
    if command -v runuser >/dev/null; then
        runuser -u "$u" -- env DISPLAY=:0 gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-ac-type 'nothing' 2>/dev/null || true
        runuser -u "$u" -- env DISPLAY=:0 gsettings set org.gnome.settings-daemon.plugins.power sleep-inactive-battery-type 'nothing' 2>/dev/null || true
    fi
done

systemctl restart systemd-logind

echo "=== after ==="
systemctl is-enabled sleep.target suspend.target hibernate.target hybrid-sleep.target 2>/dev/null || true
systemctl status systemd-logind --no-pager -l | head -12
