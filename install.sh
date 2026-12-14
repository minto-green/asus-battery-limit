#!/bin/bash
# Install the ASUS battery charge limit helper. Run with sudo.
set -euo pipefail

[[ $EUID -eq 0 ]] || {
  echo "install.sh: run this with sudo" >&2
  exit 1
}

user=${SUDO_USER:-}
if [[ -z $user && -n ${PKEXEC_UID:-} ]]; then
  user=$(getent passwd "$PKEXEC_UID" | cut -d: -f1)
fi
[[ -n $user && $user != root ]] || {
  echo "install.sh: run via 'sudo bash install.sh' from your normal user" >&2
  exit 1
}
home=$(getent passwd "$user" | cut -d: -f6)
group=$(id -gn "$user")
src=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

install -Dm755 "$src/battery-charge-limit" /usr/local/bin/battery-charge-limit
install -Dm644 "$src/battery-charge-limit.service" /etc/systemd/system/battery-charge-limit.service
install -Dm755 "$src/50-battery-charge-limit" /usr/lib/systemd/system-sleep/50-battery-charge-limit

install -Dm755 -o "$user" -g "$group" "$src/battery-limit" "$home/.local/bin/battery-limit"

cat >/etc/sudoers.d/battery-charge-limit <<EOF
$user ALL=(root) NOPASSWD: /usr/local/bin/battery-charge-limit 60, /usr/local/bin/battery-charge-limit 80, /usr/local/bin/battery-charge-limit 100
EOF
chmod 0440 /etc/sudoers.d/battery-charge-limit
visudo -cf /etc/sudoers.d/battery-charge-limit >/dev/null

systemctl daemon-reload
systemctl enable battery-charge-limit.service >/dev/null

target=$(ls /sys/class/power_supply/BAT*/charge_control_end_threshold 2>/dev/null | head -n 1)
if [[ -z $target ]]; then
  echo "warning: charge_control_end_threshold not found on this machine" >&2
  exit 1
fi

echo "Installed. Current charge limit: $(cat "$target")%"
echo "Pick a limit with:  omarchy menu summon battery-limit"
