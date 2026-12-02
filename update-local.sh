#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$EUID" -ne 0 ]]; then
    echo "Root privileges required."
    exit 1
fi

echo "===== VERIFYING INSTALLATION ====="

for directory in dashboard familychat skyfam-radio; do
    if [[ ! -d "/opt/$directory" ]]; then
        echo "Missing application: $directory"
        exit 1
    fi
done

for file in \
    dashboard/app.py \
    dashboard/check_yallbot.py \
    dashboard/templates/index.html \
    familychat/app.py \
    radio/server.py
do
    if [[ ! -f "$SCRIPT_DIR/$file" ]]; then
        echo "Missing source file: $file"
        exit 1
    fi
done

echo "===== INSTALLING DEPENDENCIES ====="

apt-get update
apt-get install -y \
    rsync \
    python3-venv \
    python3-requests

if python3 -m venv /opt/yallbot-venv && \
    /opt/yallbot-venv/bin/python -m pip install --upgrade yt-dlp
then
    echo "yt-dlp ready."
else
    echo "WARNING: yt-dlp installation failed."
    echo "Optional API fallback remains available."
fi

echo "===== PREPARING BACKUP ====="

BACKUP="$(mktemp -d /var/backups/skyfam-update.XXXXXXXX)"
chmod 700 "$BACKUP"

echo "Backup location: $BACKUP"

DASH_EXCLUDES=(
    --exclude='/static/photos/'
    --exclude='/face_positions.json'
    --exclude='/static/featured_video.json'
    --exclude='/static/live_channel.json'
    --exclude='/static/yallbot_channel.json'
    --exclude='/static/.yallbot*'
)

CHAT_EXCLUDES=(
    --exclude='/messages.json'
    --exclude='/static/uploads/'
)

RADIO_EXCLUDES=(
    --exclude='/stations.json'
    --exclude='/logos/'
)

COMMON_EXCLUDES=(
    --exclude='*.bak'
    --exclude='*BAK*'
    --exclude='*.save'
    --exclude='*.old'
    --exclude='*.orig'
    --exclude='*.backup'
    --exclude='*before-*'
    --exclude='*.pre-*'
    --exclude='*_before_*'
    --exclude='.angular/cache/'
    --exclude='node_modules/'
    --exclude='.git/'
    --exclude='*.tmp'
    --exclude='__pycache__/'
    --exclude='*.pyc'
    --exclude='.env'
    --exclude='.env.*'
    --exclude='*.env'
)

SERVICES=(
    dashboard.service
    familychat.service
    skyfam-radio.service
)

health_check() {
    local port

    for port in 5000 5050 5080; do
        local ready=false

        for attempt in $(seq 1 20); do
            if curl -fsS \
                --connect-timeout 2 \
                --max-time 5 \
                "http://127.0.0.1:$port/" \
                >/dev/null
            then
                ready=true
                echo "Port $port: OK"
                break
            fi

            sleep 2
        done

        if [[ "$ready" != true ]]; then
            echo "Port $port: FAILED"
            return 1
        fi
    done
}

echo "===== BACKING UP APPLICATION FILES ====="

mkdir -p \
    "$BACKUP/dashboard" \
    "$BACKUP/familychat" \
    "$BACKUP/skyfam-radio"

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${DASH_EXCLUDES[@]}" \
    /opt/dashboard/ "$BACKUP/dashboard/"

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${CHAT_EXCLUDES[@]}" \
    /opt/familychat/ "$BACKUP/familychat/"

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${RADIO_EXCLUDES[@]}" \
    /opt/skyfam-radio/ "$BACKUP/skyfam-radio/"

rollback() {
    trap - ERR
    set +e

    local failed=0

    echo
    echo "UPDATE FAILED. Attempting recovery."
    echo "Backup location: $BACKUP"

    systemctl disable --now skyfam-yallbot.timer || true
    systemctl stop skyfam-yallbot.service || true

    systemctl stop "${SERVICES[@]}" || failed=1

    rsync -a --delete \
        "${COMMON_EXCLUDES[@]}" \
        "${DASH_EXCLUDES[@]}" \
        "$BACKUP/dashboard/" /opt/dashboard/ || failed=1

    rsync -a --delete \
        "${COMMON_EXCLUDES[@]}" \
        "${CHAT_EXCLUDES[@]}" \
        "$BACKUP/familychat/" /opt/familychat/ || failed=1

    rsync -a --delete \
        "${COMMON_EXCLUDES[@]}" \
        "${RADIO_EXCLUDES[@]}" \
        "$BACKUP/skyfam-radio/" /opt/skyfam-radio/ || failed=1

    echo "Restoring previous system configuration..."

    for file in "${SYSTEM_FILES[@]}"; do
        if [[ -f "$BACKUP/system$file" ]]; then
            cp -a "$BACKUP/system$file" "$file" || failed=1
        else
            rm -f -- "$file" || failed=1
        fi
    done

    systemctl daemon-reload || failed=1

    if [[ "$YALLBOT_TIMER_ENABLED" == "enabled" ]]; then
        systemctl enable skyfam-yallbot.timer || failed=1
    fi

    if [[ "$YALLBOT_TIMER_ACTIVE" == "active" ]]; then
        systemctl start skyfam-yallbot.timer || failed=1
    fi

    for service in "${SERVICES[@]}"; do
        systemctl start "$service" || failed=1
    done

    health_check || failed=1

    if [[ "$failed" == 0 ]]; then
        echo "Rollback completed successfully."
    else
        echo "WARNING: Recovery requires manual attention."
    fi

    echo "Backup retained at: $BACKUP"

    exit 1
}

echo "===== BACKING UP UPDATE CONFIGURATION ====="

SYSTEM_FILES=(
    /etc/systemd/system/skyfam-yallbot.service
    /etc/systemd/system/skyfam-yallbot.timer
    /etc/cron.d/yallbot
    /usr/local/bin/skyfam-update
)

mkdir -p "$BACKUP/system"

for file in "${SYSTEM_FILES[@]}"; do
    if [[ -f "$file" ]]; then
        cp -a --parents "$file" "$BACKUP/system/"
    fi
done


YALLBOT_TIMER_ENABLED="$(systemctl is-enabled skyfam-yallbot.timer 2>/dev/null || true)"
YALLBOT_TIMER_ACTIVE="$(systemctl is-active skyfam-yallbot.timer 2>/dev/null || true)"

trap rollback ERR

echo "===== STOPPING APPLICATION SERVICES ====="

systemctl stop "${SERVICES[@]}"

echo "===== DEPLOYING UPDATED APPLICATIONS ====="

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${DASH_EXCLUDES[@]}" \
    "$SCRIPT_DIR/dashboard/" /opt/dashboard/

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${CHAT_EXCLUDES[@]}" \
    "$SCRIPT_DIR/familychat/" /opt/familychat/

rsync -a "${COMMON_EXCLUDES[@]}" \
    "${RADIO_EXCLUDES[@]}" \
    "$SCRIPT_DIR/radio/" /opt/skyfam-radio/

echo "===== STARTING APPLICATION SERVICES ====="

systemctl start "${SERVICES[@]}"

echo "===== VERIFYING APPLICATION HEALTH ====="

health_check

echo "===== CONFIGURING YALLBOT SCHEDULE ====="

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

if systemctl enable --now skyfam-yallbot.timer; then

    if [[ -f /etc/cron.d/yallbot ]] && \
        grep -Fq '/opt/dashboard/check_yallbot.py' /etc/cron.d/yallbot
    then
        cp -a /etc/cron.d/yallbot "$BACKUP/yallbot-cron"
        rm /etc/cron.d/yallbot
    fi

else
    echo "ERROR: Could not enable YallBot timer."
    rollback
fi

if ! systemctl start skyfam-yallbot.service; then
    echo "WARNING: Initial YallBot detection failed."
fi

echo "===== INSTALLING PERMANENT UPDATER ====="

install -m 755 "$SCRIPT_DIR/update.sh" /usr/local/bin/skyfam-update


echo
trap - ERR

echo "Application deployment successful."
echo "Backup retained at: $BACKUP"
