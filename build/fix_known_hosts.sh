#!/bin/bash
# Reconcile debian's rsh known_hosts with the keys that currently work.
set -e
KH=/root/.rsh/known_hosts
cp -f "$KH" "$KH.bak-$(date +%s)" 2>/dev/null || true
for h in '46.183.21.121' '[127.0.0.1]:2222' '[127.0.0.1]:8023' '[127.0.0.1]:8022'; do
    ssh-keygen -R "$h" -f "$KH" >/dev/null 2>&1 || true
done
cat >> "$KH" <<'EOF'
46.183.21.121 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJG9aga8F6yeroH000p/e09c2+set4UpKvhW33JNt37R
[127.0.0.1]:2222 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJvmNrlDApzrrjengxr+5/3mcvdp+xqlEtmZ9lWOOCu+
[127.0.0.1]:8023 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINlZC5it2+w8KUHjM+wlqAdUUC4nTTNaS0s2QJ/le6aO
[127.0.0.1]:8022 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDLBnRHt9wirW1V73Jjd34+YitTN4wRsXtjg0rupqtvv
EOF
chmod 600 "$KH"
echo "fixed $KH"
cat "$KH"
