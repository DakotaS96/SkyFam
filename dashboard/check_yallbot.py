#!/usr/bin/env python3

import json
import os
import re
import sys
import fcntl
import tempfile
import subprocess
import requests

from pathlib import Path
from datetime import datetime
from zoneinfo import ZoneInfo

BASE = Path(__file__).resolve().parent
CACHE = BASE / "static" / "yallbot_channel.json"
SEARCH_STATE = BASE / "static" / ".yallbot_search_state"
YT_DLP = "/opt/yallbot-venv/bin/yt-dlp"

CHANNEL_ID = "UCBBsPuUY-8UwkSim4zLXp1w"
CHANNEL_URL = (
    f"https://www.youtube.com/channel/{CHANNEL_ID}/streams"
)

def log(message):
    print(f"{datetime.now():%Y-%m-%d %H:%M:%S} {message}", flush=True)

def valid_id(video_id):
    return bool(
        isinstance(video_id, str)
        and re.fullmatch(r"[A-Za-z0-9_-]{11}", video_id)
    )

def read_cache():
    try:
        return json.loads(CACHE.read_text())
    except (OSError, ValueError):
        return {}

def save_video(video_id, title, source):

    if not valid_id(video_id):
        return False

    if read_cache().get("videoId") == video_id:
        log(f"Current video is correct: {video_id} ({source})")
        return True

    status = {
        "videoId": video_id,
        "title": title,
        "source": source,
        "updated": datetime.now().isoformat()
    }

    CACHE.parent.mkdir(parents=True, exist_ok=True)

    fd, name = tempfile.mkstemp(
        dir=CACHE.parent,
        prefix=".yallbot-"
    )

    try:
        with os.fdopen(fd, "w") as file:
            json.dump(status, file, indent=4)

        os.chmod(name, 0o644)
        os.replace(name, CACHE)
    finally:
        if os.path.exists(name):
            os.unlink(name)

    log(f"Updated YallBot video: {video_id} ({source})")
    return True

def detect_ytdlp():

    log("Trying primary detection: yt-dlp")

    try:
        result = subprocess.run(
            [
                YT_DLP,
                "--ignore-config",
                "--flat-playlist",
                "--skip-download",
                "--playlist-end", "30",
                "--socket-timeout", "15",
                "--retries", "0",
                "--extractor-retries", "0",
                "--dump-json",
                CHANNEL_URL
            ],
            capture_output=True,
            text=True,
            timeout=90
        )

        if result.returncode != 0:
            log("yt-dlp detection failed.")
            return False

        for line in result.stdout.splitlines():

            try:
                item = json.loads(line)
            except ValueError:
                continue

            title = item.get("title") or ""
            video_id = item.get("id")

            if (
                item.get("live_status") == "is_live"
                and "#NTL" in title.upper()
                and valid_id(video_id)
            ):
                return save_video(video_id, title, "yt-dlp")

        log("yt-dlp found no national livestream.")

    except (OSError, subprocess.TimeoutExpired):
        log("yt-dlp unavailable.")

    return False

def api_request(endpoint, params, key):

    try:
        response = requests.get(
            "https://www.googleapis.com/youtube/v3/" + endpoint,
            params={**params, "key": key},
            timeout=15
        )

        if not response.ok:
            log(f"YouTube API returned HTTP {response.status_code}")
            return None

        return response.json()

    except (requests.RequestException, ValueError):
        log("YouTube API request failed.")
        return None

def detect_api(allow_search=True):

    try:
        from youtube_config import YOUTUBE_API_KEY
        key = YOUTUBE_API_KEY
    except (ImportError, OSError):
        key = None

    if not key:
        log("No API key configured. Skipping fallback.")
        return False

    log("Trying fallback detection: YouTube API")

    cached = read_cache()
    current_id = cached.get("videoId")

    if valid_id(current_id):

        data = api_request(
            "videos",
            {
                "part": "snippet",
                "id": current_id
            },
            key
        )

        if data is None:
            return False

        for item in data.get("items", []):

            snippet = item.get("snippet", {})

            if (
                snippet.get("channelId") == CHANNEL_ID
                and snippet.get("liveBroadcastContent") == "live"
                and "#NTL" in snippet.get("title", "").upper()
            ):
                log("Cached stream is still live. No search needed.")
                return True

    if not allow_search:
        log("Search disabled for this test.")
        return False

    today = datetime.now(
        ZoneInfo("America/Los_Angeles")
    ).date().isoformat()

    try:
        if SEARCH_STATE.read_text().strip() == today:
            log("Daily fallback search already attempted.")
            return False
    except FileNotFoundError:
        pass

    SEARCH_STATE.write_text(today)
    os.chmod(SEARCH_STATE, 0o600)

    log("Cached stream ended. Performing one fallback search.")

    data = api_request(
        "search",
        {
            "part": "snippet",
            "channelId": CHANNEL_ID,
            "eventType": "live",
            "type": "video",
            "maxResults": 50
        },
        key
    )

    if data is None:
        return False

    for item in data.get("items", []):

        title = item.get("snippet", {}).get("title", "")
        video_id = item.get("id", {}).get("videoId")

        if "#NTL" in title.upper() and valid_id(video_id):
            return save_video(video_id, title, "youtube-api")

    log("API found no national livestream.")
    return False

def main():

    with open("/run/lock/skyfam-yallbot.lock", "a") as lock:

        try:
            fcntl.flock(
                lock,
                fcntl.LOCK_EX | fcntl.LOCK_NB
            )
        except BlockingIOError:
            log("Another YallBot check is running.")
            return

        if "--test-api" in sys.argv:
            detect_api(allow_search=False)
            return

        if detect_ytdlp():
            return

        if detect_api():
            return

        log("Detection unsuccessful. Keeping last known video ID.")

if __name__ == "__main__":
    main()
