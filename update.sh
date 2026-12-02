#!/usr/bin/env bash
set -Eeuo pipefail

REPO="https://github.com/DakotaS96/SkyFam.git"

if [[ "$EUID" -ne 0 ]]; then
    echo "Please run using sudo bash update.sh"
    exit 1
fi

if [[ ! -f /opt/dashboard/app.py ]]; then
    echo "Existing SkyFam installation not found."
    exit 1
fi

exec 9>/run/lock/skyfam-update.lock

if ! flock -n 9; then
    echo "Another SkyFam update is already running."
    exit 1
fi

WORKDIR="$(mktemp -d /var/tmp/skyfam-update.XXXXXXXX)"

trap 'rm -rf -- "$WORKDIR"' EXIT

echo "========================================"
echo "         SkyFam Software Update"
echo "========================================"
echo
echo "Downloading the latest SkyFam version..."

git clone --depth 1 --branch main \
    "$REPO" "$WORKDIR/SkyFam"

echo
echo "Downloaded version:"
git -C "$WORKDIR/SkyFam" log -1 --oneline

if [[ ! -f "$WORKDIR/SkyFam/update-local.sh" ]]; then
    echo "Deployment script missing."
    echo "No changes made to your installation."
    exit 1
fi

bash -n "$WORKDIR/SkyFam/update-local.sh"

echo
echo "Applying SkyFam update..."

bash "$WORKDIR/SkyFam/update-local.sh"
