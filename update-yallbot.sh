#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$EUID" -ne 0 ]]; then
    echo "Please run this script using sudo."
    exit 1
fi

if [[ ! -f /opt/dashboard/app.py ]]; then
    echo "Existing SkyFam installation not found."
    exit 1
fi

if [[ ! -f "${SCRIPT_DIR}/dashboard/check_yallbot.py" ]]; then
    echo "YallBot source files not found."
    exit 1
fi

echo "Updating SkyFam YallBot detection..."

BACKUP="/var/backups/skyfam-yallbot/$(date +%Y%m%d-%H%M%S)"
install -d -m 700 "$BACKUP"

cp -a /opt/dashboard/templates/index.html "$BACKUP/"

if [[ -f /opt/dashboard/check_yallbot.py ]]; then
    cp -a /opt/dashboard/check_yallbot.py "$BACKUP/"
fi

if [[ -f /etc/cron.d/yallbot ]]; then
    cp -a /etc/cron.d/yallbot "$BACKUP/"
fi

echo "Backup created: $BACKUP"

apt install -y python3-venv python3-requests

if python3 -m venv /opt/yallbot-venv && \
    /opt/yallbot-venv/bin/python -m pip install --upgrade yt-dlp
then
    echo "yt-dlp installed successfully."
else
    echo "WARNING: yt-dlp installation failed."
    echo "Optional API fallback remains available."
fi

install -m 644 \
    "${SCRIPT_DIR}/dashboard/check_yallbot.py" \
    /opt/dashboard/check_yallbot.py

install -m 644 \
    "${SCRIPT_DIR}/dashboard/templates/index.html" \
    /opt/dashboard/templates/index.html

cat > /etc/systemd/system/skyfam-yallbot.service <<'SERVICE'
[Unit]
Description=SkyFam YallBot livestream detection
Wants=network-online.target
After=network-online.target

[Service]
Type=oneshot
WorkingDirectory=/opt/dashboard
ExecStart=/usr/bin/python3 /opt/dashboard/check_yallbot.py
TimeoutStartSec=180
SERVICE

cat > /etc/systemd/system/skyfam-yallbot.timer <<'TIMER'
[Unit]
Description=Daily SkyFam YallBot livestream check

[Timer]
OnCalendar=*-*-* 08:00:00
Persistent=true
Unit=skyfam-yallbot.service

[Install]
WantedBy=timers.target
TIMER

systemctl daemon-reload
systemctl enable --now skyfam-yallbot.timer

# Remove the legacy dedicated YallBot cron job.
# Ryan Hall's existing cron schedule is not modified.
if [[ -f /etc/cron.d/yallbot ]] && \
    grep -Fq '/opt/dashboard/check_yallbot.py' /etc/cron.d/yallbot
then
    rm /etc/cron.d/yallbot
fi

if ! systemctl start skyfam-yallbot.service; then
    echo "WARNING: Initial detection failed."
fi

systemctl restart dashboard.service

echo
echo "SkyFam YallBot update completed."
echo "Refresh your dashboard after the service starts."
echo "Backup location: $BACKUP"
echo
systemctl list-timers skyfam-yallbot.timer --no-pager
