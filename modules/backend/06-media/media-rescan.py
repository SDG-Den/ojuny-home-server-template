#!/usr/bin/env python3
import json
import os
import re
import time
import urllib.error
import urllib.request

BASE_LOCAL = "127.0.0.1"

SONARR_ENABLE = os.environ.get("SONARR_ENABLE", "0") == "1"
SONARR_PORT = int(os.environ.get("SONARR_PORT", "8989"))
SONARR_DATA = os.environ.get("SONARR_DATA", "/var/lib/ojuny/media-config/sonarr")
RADARR_ENABLE = os.environ.get("RADARR_ENABLE", "0") == "1"
RADARR_PORT = int(os.environ.get("RADARR_PORT", "7878"))
RADARR_DATA = os.environ.get("RADARR_DATA", "/var/lib/ojuny/media-config/radarr")
STATE_FILE = os.environ.get("STATE_FILE", "/var/lib/ojuny/media-rescan-state.json")
MAX_SEARCHES = int(os.environ.get("MAX_SEARCHES", "5"))

# Retry delays per item, in seconds: each failed attempt waits longer before
# the next search, so a permanently unavailable item is cheap to keep checking.
BACKOFF = [3600, 6 * 3600, 24 * 3600, 3 * 24 * 3600, 7 * 24 * 3600]


def log(message):
    print(message, flush=True)


def api_key(data_dir):
    try:
        with open(os.path.join(data_dir, "config.xml"), "r", encoding="utf-8") as handle:
            match = re.search(r"<ApiKey>([^<]+)</ApiKey>", handle.read())
        return match.group(1) if match else ""
    except OSError:
        return ""


def http(url, method="GET", data=None, headers=None, timeout=30):
    body = None
    request_headers = dict(headers or {})
    if data is not None:
        body = json.dumps(data).encode("utf-8")
        request_headers.setdefault("Content-Type", "application/json")
    request = urllib.request.Request(url, data=body, headers=request_headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            raw = response.read()
            if not raw:
                return response.status, None
            try:
                return response.status, json.loads(raw)
            except json.JSONDecodeError:
                return response.status, raw.decode("utf-8", errors="replace")
    except urllib.error.HTTPError as error:
        return error.code, error.read().decode("utf-8", errors="replace")
    except Exception as error:  # noqa: BLE001
        return None, str(error)


def load_state():
    try:
        with open(STATE_FILE, "r", encoding="utf-8") as handle:
            return json.load(handle)
    except (OSError, json.JSONDecodeError):
        return {}


def save_state(state):
    directory = os.path.dirname(STATE_FILE)
    if directory:
        os.makedirs(directory, exist_ok=True)
    temporary = STATE_FILE + ".tmp"
    with open(temporary, "w", encoding="utf-8") as handle:
        json.dump(state, handle)
    os.replace(temporary, STATE_FILE)


def is_due(state, key, now):
    entry = state.get(key) or {}
    attempts = int(entry.get("attempts") or 0)
    last = float(entry.get("last") or 0)
    delay = BACKOFF[min(attempts, len(BACKOFF) - 1)]
    return now - last >= delay, attempts


def mark(state, key, attempts, now):
    state[key] = {"attempts": attempts + 1, "last": now}


def running_searches(base, headers):
    status, commands = http(base + "/api/v3/command", headers=headers)
    if status != 200 or not isinstance(commands, list):
        return set()
    busy = set()
    for command in commands:
        if command.get("status") not in ("queued", "started"):
            continue
        body = command.get("body") or {}
        if command.get("name") in ("MissingEpisodeSearch", "SeriesSearch") and body.get("seriesId"):
            busy.add(body["seriesId"])
        if command.get("name") in ("MoviesSearch", "MovieSearch"):
            for movie_id in body.get("movieIds") or []:
                busy.add(movie_id)
    return busy


def sonarr_searches(state, now, budget):
    base = "http://{}:{}".format(BASE_LOCAL, SONARR_PORT)
    key = api_key(SONARR_DATA)
    if not key:
        log("warning: Sonarr API key unavailable")
        return budget
    headers = {"X-Api-Key": key}
    status, series = http(base + "/api/v3/series", headers=headers)
    if status != 200 or not isinstance(series, list):
        log("warning: Sonarr series list unavailable: {}".format(status))
        return budget
    status, queue = http(base + "/api/v3/queue?pageSize=200", headers=headers)
    queued = set()
    if status == 200 and isinstance(queue, dict):
        queued = {record.get("seriesId") for record in queue.get("records") or []}
    busy = running_searches(base, headers)

    for item in series:
        if budget <= 0:
            break
        series_id = item.get("id")
        state_key = "sonarr:{}".format(series_id)
        statistics = item.get("statistics") or {}
        missing = statistics.get("episodeCount", 0) - statistics.get("episodeFileCount", 0)
        if not item.get("monitored") or missing <= 0:
            state.pop(state_key, None)
            continue
        if series_id in queued or series_id in busy:
            continue
        due, attempts = is_due(state, state_key, now)
        if not due:
            continue
        status, body = http(
            base + "/api/v3/command",
            method="POST",
            headers=headers,
            data={"name": "MissingEpisodeSearch", "seriesId": series_id},
        )
        if status in (200, 201, 202):
            log("search queued for series {}: {}".format(series_id, item.get("title")))
            mark(state, state_key, attempts, now)
            budget -= 1
        else:
            log("warning: search for series {} failed: {} {}".format(series_id, status, body))
    return budget


def radarr_searches(state, now, budget):
    base = "http://{}:{}".format(BASE_LOCAL, RADARR_PORT)
    key = api_key(RADARR_DATA)
    if not key:
        log("warning: Radarr API key unavailable")
        return budget
    headers = {"X-Api-Key": key}
    status, movies = http(base + "/api/v3/movie", headers=headers)
    if status != 200 or not isinstance(movies, list):
        log("warning: Radarr movie list unavailable: {}".format(status))
        return budget
    status, queue = http(base + "/api/v3/queue?pageSize=200", headers=headers)
    queued = set()
    if status == 200 and isinstance(queue, dict):
        queued = {record.get("movieId") for record in queue.get("records") or []}
    busy = running_searches(base, headers)

    for item in movies:
        if budget <= 0:
            break
        movie_id = item.get("id")
        state_key = "radarr:{}".format(movie_id)
        if not item.get("monitored") or item.get("hasFile") or not item.get("isAvailable", True):
            state.pop(state_key, None)
            continue
        if movie_id in queued or movie_id in busy:
            continue
        due, attempts = is_due(state, state_key, now)
        if not due:
            continue
        status, body = http(
            base + "/api/v3/command",
            method="POST",
            headers=headers,
            data={"name": "MoviesSearch", "movieIds": [movie_id]},
        )
        if status in (200, 201, 202):
            log("search queued for movie {}: {}".format(movie_id, item.get("title")))
            mark(state, state_key, attempts, now)
            budget -= 1
        else:
            log("warning: search for movie {} failed: {} {}".format(movie_id, status, body))
    return budget


def main():
    state = load_state()
    now = time.time()
    budget = MAX_SEARCHES
    if SONARR_ENABLE:
        budget = sonarr_searches(state, now, budget)
    if RADARR_ENABLE:
        budget = radarr_searches(state, now, budget)
    save_state(state)
    log("media rescan finished")


if __name__ == "__main__":
    main()
