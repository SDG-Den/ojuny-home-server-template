#!/usr/bin/env python3
import base64
from http.cookiejar import CookieJar
import json
import os
import re
import shutil
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

MEDIA_ROOT = os.environ.get("MEDIA_ROOT", "/var/lib/ojuny/media")
PASSWORD_FILE = os.environ.get("MEDIA_PASSWORD_FILE", "/var/lib/ojuny/media/admin.env")
QBIT_PASSWORD_FILE = os.environ.get("QBIT_PASSWORD_FILE", "/var/lib/ojuny/qbittorrent/admin.env")
INDEXERS = [x.strip() for x in os.environ.get("INDEXERS", "").split(",") if x.strip()]

QBIT_PORT = int(os.environ.get("QBIT_PORT", "8080"))
PROWLARR_PORT = int(os.environ.get("PROWLARR_PORT", "9696"))
RADARR_PORT = int(os.environ.get("RADARR_PORT", "7878"))
SONARR_PORT = int(os.environ.get("SONARR_PORT", "8989"))
LIDARR_PORT = int(os.environ.get("LIDARR_PORT", "8686"))
JELLYFIN_PORT = int(os.environ.get("JELLYFIN_PORT", "8096"))
SEERR_PORT = int(os.environ.get("SEERR_PORT", "5056"))

PROWLARR_DATA = os.environ.get("PROWLARR_DATA", "/var/lib/ojuny/media-config/prowlarr")
RADARR_DATA = os.environ.get("RADARR_DATA", "/var/lib/ojuny/media-config/radarr")
SONARR_DATA = os.environ.get("SONARR_DATA", "/var/lib/ojuny/media-config/sonarr")
LIDARR_DATA = os.environ.get("LIDARR_DATA", "/var/lib/ojuny/media-config/lidarr")
SEERR_CONFIG_DIR = os.environ.get("SEERR_CONFIG_DIR", "/var/lib/ojuny/media-config/seerr")
# Seerr runs in its own container and reaches Jellyfin either through the
# proxy's internal vhost (plain HTTP on port 80) or, when media services are
# exposed directly, through the docker bridge gateway. The port therefore
# differs from Jellyfin's own listening port.
SEERR_JELLYFIN_HOST = os.environ.get("SEERR_JELLYFIN_HOST", "172.17.0.1")
SEERR_JELLYFIN_PORT = int(os.environ.get("SEERR_JELLYFIN_PORT", str(JELLYFIN_PORT)))

BASE_LOCAL = "127.0.0.1"

# Seerr runs in its own container, so any host it is told about must be
# reachable from inside that namespace, not from this provisioning process.
SEERR_RADARR_HOST = os.environ.get("SEERR_RADARR_HOST", BASE_LOCAL)
SEERR_RADARR_PORT = int(os.environ.get("SEERR_RADARR_PORT", str(RADARR_PORT)))
SEERR_SONARR_HOST = os.environ.get("SEERR_SONARR_HOST", BASE_LOCAL)
SEERR_SONARR_PORT = int(os.environ.get("SEERR_SONARR_PORT", str(SONARR_PORT)))

# MANAGE_REQUESTS lets a user approve pending requests; the AUTO_APPROVE flags
# let a user's own requests skip approval entirely.
SEERR_APPROVE_PERMISSIONS = 16 | 128 | 256 | 512


def enabled(name):
    return os.environ.get(name, "0") == "1"


QBIT_ENABLED = enabled("QBIT_ENABLE")
PROWLARR_ENABLED = enabled("PROWLARR_ENABLE")
RADARR_ENABLED = enabled("RADARR_ENABLE")
SONARR_ENABLED = enabled("SONARR_ENABLE")
LIDARR_ENABLED = enabled("LIDARR_ENABLE")
JELLYFIN_ENABLED = enabled("JELLYFIN_ENABLE")
SEERR_ENABLED = enabled("SEERR_ENABLE")


def log(message):
    print(message, flush=True)


def read_env(path, key):
    try:
        with open(path, "r", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith(key + "="):
                    return line.split("=", 1)[1].strip()
    except OSError:
        pass
    return ""


def http(url, method="GET", data=None, headers=None, opener=None, timeout=10):
    body = None
    request_headers = dict(headers or {})
    if data is not None:
        body = json.dumps(data).encode("utf-8")
        request_headers.setdefault("Content-Type", "application/json")
    request = urllib.request.Request(url, data=body, headers=request_headers, method=method)
    if opener is None:
        open_url = urllib.request.urlopen
    else:
        open_url = opener.open
    try:
        with open_url(request, timeout=timeout) as response:
            raw = response.read()
            if not raw:
                return response.status, None
            try:
                return response.status, json.loads(raw)
            except json.JSONDecodeError:
                return response.status, raw.decode("utf-8", errors="replace")
    except urllib.error.HTTPError as error:
        raw = error.read().decode("utf-8", errors="replace")
        return error.code, raw
    except Exception as error:  # noqa: BLE001
        return None, str(error)


def wait(url, name, opener=None):
    for _ in range(90):
        status, _ = http(url, opener=opener, timeout=3)
        if status is not None and status < 500:
            return True
        time.sleep(2)
    log("warning: {} did not become reachable at {}".format(name, url))
    return False


def api_key(data_dir):
    config = os.path.join(data_dir, "config.xml")
    try:
        with open(config, "r", encoding="utf-8") as handle:
            text = handle.read()
    except OSError:
        return ""
    match = re.search(r"<ApiKey>([^<]+)</ApiKey>", text)
    return match.group(1) if match else ""


def arr_base(port):
    return "http://{}:{}".format(BASE_LOCAL, port)


def first_profile_id(base, key, kind):
    # Lidarr requires a default quality and metadata profile for a root folder.
    # The profiles are seeded during startup, so retry briefly after the ping.
    for _ in range(10):
        status, data = http(
            "{}/api/v1/{}".format(base, kind), headers={"X-Api-Key": key}
        )
        if status == 200 and isinstance(data, list) and data:
            return data[0].get("id") or 0
        time.sleep(2)
    return 0


def add_root(base, key, path, api="v3"):
    root_url = "{}/api/{}/rootfolder".format(base, api)
    status, data = http(root_url, headers={"X-Api-Key": key})
    if status == 200 and isinstance(data, list):
        if any(item.get("path") == path for item in data):
            log("root folder already present on {}: {}".format(base, path))
            return
    payload = {"path": path}
    if api == "v1":
        # Lidarr validates that the folder has a name and valid defaults.
        quality = first_profile_id(base, key, "qualityprofile")
        metadata = first_profile_id(base, key, "metadataprofile")
        if quality <= 0 or metadata <= 0:
            log(
                "warning: Lidarr profiles unavailable; root folder not added on {}".format(
                    base
                )
            )
            return
        payload.update(
            {
                "name": os.path.basename(path.rstrip("/")) or "Music",
                "defaultQualityProfileId": quality,
                "defaultMetadataProfileId": metadata,
            }
        )
    status, body = http(
        root_url,
        method="POST",
        headers={"X-Api-Key": key},
        data=payload,
    )
    if status in (200, 201, 202):
        log("root folder added on {}: {}".format(base, path))
    else:
        log("warning: root folder on {} failed: {} {}".format(base, status, body))


def quality_profile(base, key):
    status, data = http(
        base + "/api/v3/qualityprofile", headers={"X-Api-Key": key}
    )
    if status == 200 and isinstance(data, list) and data:
        return data[0]
    return {}


def add_download_client(
    base, key, qbt_password, category, api="v3", category_field="category"
):
    client_url = "{}/api/{}/downloadclient".format(base, api)
    status, existing = http(client_url, headers={"X-Api-Key": key})
    if status == 200 and isinstance(existing, list):
        if any(item.get("implementation") == "QBittorrent" for item in existing):
            log("download client already present on {}".format(base))
            return
    status, schema = http(
        client_url + "/schema", headers={"X-Api-Key": key}
    )
    if status != 200 or not isinstance(schema, list):
        log("warning: download client schema unavailable on {}: {}".format(base, status))
        return
    template = next((item for item in schema if item.get("implementation") == "QBittorrent"), None)
    if template is None:
        log("warning: qBittorrent download client schema missing on {}".format(base))
        return
    values = {
        "host": BASE_LOCAL,
        "port": QBIT_PORT,
        "useSsl": False,
        "username": "admin",
        "password": qbt_password,
        category_field: category,
    }
    for field in template.get("fields", []):
        if field.get("name") in values:
            field["value"] = values[field["name"]]
    template["enable"] = True
    template["name"] = "qBittorrent"
    template["priority"] = 1
    status, body = http(
        client_url,
        method="POST",
        headers={"X-Api-Key": key},
        data=template,
    )
    if status in (200, 201, 202):
        log("download client added on {}".format(base))
    else:
        log("warning: download client on {} failed: {} {}".format(base, status, body))


def rename_lidarr_artists(base, key):
    status, artists = http(base + "/api/v1/artist", headers={"X-Api-Key": key})
    ids = (
        [item.get("id") for item in artists if isinstance(item, dict) and item.get("id")]
        if status == 200 and isinstance(artists, list)
        else []
    )
    if not ids:
        return
    status, body = http(
        base + "/api/v1/command",
        method="POST",
        headers={"X-Api-Key": key},
        data={"name": "RenameArtist", "artistIds": ids},
    )
    if status in (200, 201, 202):
        log("Lidarr renaming tracks for {} artist(s)".format(len(ids)))
    else:
        log("warning: Lidarr rename command failed: {} {}".format(status, body))


def configure_lidarr_naming(base, key):
    # Jellyfin treats a folder as one album, so every release needs its own
    # album folder. Lidarr only creates those folders when track renaming is
    # enabled; its default format already includes the album folder.
    url = base + "/api/v1/config/naming"
    status, config = http(url, headers={"X-Api-Key": key})
    if status != 200 or not isinstance(config, dict):
        log("warning: Lidarr naming config unavailable: {}".format(status))
        return
    wanted = {
        "renameTracks": True,
        "standardTrackFormat": "{Album Title} ({Release Year})/{Artist Name} - {Album Title} - {track:00} - {Track Title}",
        "multiDiscTrackFormat": "{Album Title} ({Release Year})/{Medium Format} {medium:00}/{Artist Name} - {Album Title} - {track:00} - {Track Title}",
        "artistFolderFormat": "{Artist Name}",
    }
    if all(config.get(field) == value for field, value in wanted.items()):
        return
    config.update(wanted)
    status, body = http(
        "{}/{}".format(url, config.get("id") or 1),
        method="PUT",
        headers={"X-Api-Key": key},
        data=config,
    )
    if status not in (200, 202):
        log("warning: Lidarr naming config update failed: {} {}".format(status, body))
        return
    log("Lidarr track renaming enabled")
    rename_lidarr_artists(base, key)


def configure_qbittorrent():
    # Download into the shared media tree so the *arr apps, which run as the
    # same media group, can import and clean up completed torrents. The
    # qBittorrent default is its private profile directory.
    base = arr_base(QBIT_PORT)
    status, prefs = http(base + "/api/v2/app/preferences")
    if status != 200 or not isinstance(prefs, dict):
        log("warning: qBittorrent preferences unavailable: {}".format(status))
        return
    wanted = {
        "save_path": os.path.join(MEDIA_ROOT, "downloads"),
        "temp_path_enabled": False,
    }
    if all(prefs.get(key) == value for key, value in wanted.items()):
        return
    payload = urllib.parse.urlencode({"json": json.dumps(wanted)}).encode("utf-8")
    request = urllib.request.Request(
        base + "/api/v2/app/setPreferences",
        data=payload,
        headers={"Content-Type": "application/x-www-form-urlencoded"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            if response.status == 200:
                log("qBittorrent save path set to {}".format(wanted["save_path"]))
            else:
                log("warning: qBittorrent save path failed: {}".format(response.status))
    except Exception as error:  # noqa: BLE001
        log("warning: qBittorrent save path failed: {}".format(error))


def add_prowlarr_applications(prowlarr_key):
    base = arr_base(PROWLARR_PORT)
    status, schema = http(
        base + "/api/v1/applications/schema", headers={"X-Api-Key": prowlarr_key}
    )
    if status != 200 or not isinstance(schema, list):
        log("warning: Prowlarr application schema unavailable: {}".format(status))
        return
    apps = []
    if RADARR_ENABLED:
        apps.append(("Radarr", arr_base(RADARR_PORT), api_key(RADARR_DATA)))
    if SONARR_ENABLED:
        apps.append(("Sonarr", arr_base(SONARR_PORT), api_key(SONARR_DATA)))
    if LIDARR_ENABLED:
        apps.append(("Lidarr", arr_base(LIDARR_PORT), api_key(LIDARR_DATA)))
    status, existing = http(
        base + "/api/v1/applications", headers={"X-Api-Key": prowlarr_key}
    )
    existing_names = {item.get("name") for item in existing} if isinstance(existing, list) else set()
    for implementation, app_base, key in apps:
        if not key or implementation in existing_names:
            continue
        template = next(
            (item for item in schema if item.get("implementation") == implementation),
            None,
        )
        if template is None:
            log("warning: Prowlarr application schema missing for {}".format(implementation))
            continue
        values = {
            "prowlarrUrl": base,
            "baseUrl": app_base,
            "apiKey": key,
        }
        for field in template.get("fields", []):
            if field.get("name") in values:
                field["value"] = values[field["name"]]
        template["name"] = implementation
        template["syncLevel"] = "fullSync"
        status, body = http(
            base + "/api/v1/applications",
            method="POST",
            headers={"X-Api-Key": prowlarr_key},
            data=template,
        )
        if status in (200, 201, 202):
            log("Prowlarr application added: {}".format(implementation))
        else:
            log("warning: Prowlarr application {} failed: {} {}".format(implementation, status, body))


def add_prowlarr_indexers(prowlarr_key):
    base = arr_base(PROWLARR_PORT)
    status, schema = http(base + "/api/v1/indexer/schema", headers={"X-Api-Key": prowlarr_key})
    if status != 200 or not isinstance(schema, list):
        log("warning: Prowlarr indexer schema unavailable: {}".format(status))
        return
    # Every indexer must be attached to an app profile; Prowlarr rejects
    # the schema default of 0 with "App Profile Id must be greater than 0".
    status, profiles = http(base + "/api/v1/appprofile", headers={"X-Api-Key": prowlarr_key})
    app_profile_id = 0
    if status == 200 and isinstance(profiles, list) and profiles:
        app_profile_id = profiles[0].get("id") or 0
    if app_profile_id <= 0:
        log("warning: Prowlarr app profile unavailable: {}".format(status))
        return
    status, existing = http(base + "/api/v1/indexer", headers={"X-Api-Key": prowlarr_key})
    existing_names = {
        (item.get("name") or "").lower() for item in existing
    } if isinstance(existing, list) else set()
    for wanted in INDEXERS:
        if wanted.lower() in existing_names:
            continue

        def normalise(value):
            return "".join(ch for ch in str(value or "").lower() if ch.isalnum())

        target = normalise(wanted)
        candidates = [
            item
            for item in schema
            if normalise(item.get("definitionName")) == target
            or normalise(item.get("name")) == target
        ]
        if not candidates:
            candidates = [
                item
                for item in schema
                if normalise(item.get("definitionName")).startswith(target)
                or normalise(item.get("name")).startswith(target)
            ]
        if not candidates:
            log("warning: Prowlarr indexer definition not found: {}".format(wanted))
            continue
        template = candidates[0]
        template["name"] = wanted
        template["enable"] = True
        template["appProfileId"] = app_profile_id
        status, body = http(
            base + "/api/v1/indexer",
            method="POST",
            headers={"X-Api-Key": prowlarr_key},
            data=template,
        )
        if status in (200, 201, 202):
            log("Prowlarr indexer added: {}".format(wanted))
        else:
            log("warning: Prowlarr indexer {} failed: {} {}".format(wanted, status, body))


def reopen_wizard():
    # Jellyfin 12 can report the setup as complete while no account exists,
    # which is not recoverable through the API. The config file is the source
    # of truth, so clear the flag and let the wizard run again.
    directory = os.environ.get("JELLYFIN_CONFIG_DIR", "")
    if not directory:
        return False
    target = os.path.join(directory, "system.xml")
    try:
        with open(target, "r", encoding="utf-8") as handle:
            text = handle.read()
    except OSError as error:
        log("warning: cannot read {}: {}".format(target, error))
        return False
    updated = text.replace(
        "<IsStartupWizardCompleted>true</IsStartupWizardCompleted>",
        "<IsStartupWizardCompleted>false</IsStartupWizardCompleted>",
    )
    if updated == text:
        return False
    with open(target, "w", encoding="utf-8") as handle:
        handle.write(updated)
    return True


def emby_headers(token=None):
    fields = 'Client="ojuny", Device="server", DeviceId="ojuny", Version="1.0"'
    if token:
        fields = 'Token="{}", {}'.format(token, fields)
    value = "MediaBrowser " + fields
    headers = {
        "X-Emby-Authorization": value,
        "Authorization": value,
    }
    if token:
        headers["X-Emby-Token"] = token
    return headers


def authenticate_jellyfin(base, username, password):
    status, session = http(
        base + "/Users/AuthenticateByName",
        method="POST",
        headers=emby_headers(),
        data={"Username": username, "Pw": password},
    )
    if status == 200 and isinstance(session, dict) and session.get("AccessToken"):
        return session
    return None


def reset_incomplete_jellyfin():
    # The bootstrap marker is absent, so provisioning has never completed:
    # no human has logged in (the LDAP plugin is gated on the same marker) and
    # no library has been provisioned. A database left by an interrupted
    # attempt can contain a first user bound to the LDAP provider, and no API
    # call can repair that binding. Reset the database and the wizard flag so
    # the next start seeds a clean default-provider account.
    config_dir = os.environ.get("JELLYFIN_CONFIG_DIR", "")
    data_dir = os.environ.get("JELLYFIN_DATA_DIR", "")
    if not data_dir:
        return False
    removed = False
    for name in ("jellyfin.db", "jellyfin.db-shm", "jellyfin.db-wal"):
        try:
            os.remove(os.path.join(data_dir, name))
            removed = True
        except FileNotFoundError:
            pass
        except OSError as error:
            log("warning: cannot reset {}: {}".format(name, error))
    if config_dir:
        target = os.path.join(config_dir, "system.xml")
        try:
            with open(target, "r", encoding="utf-8") as handle:
                text = handle.read()
        except OSError:
            text = ""
        if text:
            updated = text.replace(
                "<IsStartupWizardCompleted>true</IsStartupWizardCompleted>",
                "<IsStartupWizardCompleted>false</IsStartupWizardCompleted>",
            )
            if updated != text:
                with open(target, "w", encoding="utf-8") as handle:
                    handle.write(updated)
                removed = True
    return removed


def reset_incomplete_seerr():
    # Seerr is gated on the same bootstrap marker, so a retry means setup never
    # completed. Seerr refuses to accept a Jellyfin hostname once one is stored
    # and appends Radarr/Sonarr entries instead of replacing them, so a partial
    # attempt cannot be repaired idempotently. Reset its state together with the
    # Jellyfin database, then restart the container so the fresh DB is loaded.
    if not SEERR_CONFIG_DIR:
        return False
    removed = False
    db_dir = os.path.join(SEERR_CONFIG_DIR, "db")
    if os.path.isdir(db_dir):
        shutil.rmtree(db_dir, ignore_errors=True)
        removed = True
    for name in ("settings.json", "settings.json.bak"):
        try:
            os.remove(os.path.join(SEERR_CONFIG_DIR, name))
            removed = True
        except FileNotFoundError:
            pass
        except OSError as error:
            log("warning: cannot reset Seerr {}: {}".format(name, error))
    if removed:
        systemctl = os.environ.get("SYSTEMCTL", "systemctl")
        os.system("{} restart docker-seerr.service".format(systemctl))
    return removed


def jellyfin_setup(password, opener):
    base = "http://{}:{}".format(BASE_LOCAL, JELLYFIN_PORT)
    if reset_incomplete_jellyfin():
        log("Jellyfin bootstrap state reset for a clean machine account")
        systemctl = os.environ.get("SYSTEMCTL", "systemctl")
        os.system("{} restart jellyfin.service".format(systemctl))
    if not wait(base + "/System/Info/Public", "Jellyfin"):
        return None
    status, info = http(base + "/System/Info/Public")
    completed = isinstance(info, dict) and info.get("StartupWizardCompleted")
    if completed:
        status, users = http(base + "/Users/Public")
        if isinstance(users, list) and not users and reopen_wizard():
            log("warning: Jellyfin setup was complete with no users; reopening the wizard")
            systemctl = os.environ.get("SYSTEMCTL", "systemctl")
            os.system("{} restart jellyfin.service".format(systemctl))
            if not wait(base + "/System/Info/Public", "Jellyfin"):
                return None
            completed = False

    username = None
    token = None
    if not completed:
        # Configuration is required before the wizard endpoints accept writes.
        http(
            base + "/Startup/Configuration",
            method="POST",
            data={
                "UICulture": "en-US",
                "MetadataCountryCode": "US",
                "PreferredMetadataLanguage": "en",
            },
        )
        # Jellyfin seeds the first account during the first read of
        # Startup/User. It is named after the service account (Environment.UserName,
        # i.e. "jellyfin") and has no password yet.
        for _ in range(30):
            status, first = http(base + "/Startup/User")
            if status == 200 and isinstance(first, dict) and first.get("Name"):
                username = first["Name"]
                break
            time.sleep(2)
        # A seeded account with an empty password authenticates with an empty
        # password. Use that session to set the known machine password through
        # the users API, which targets the account's own provider. The wizard
        # endpoint renames the account and delegates the password change to the
        # first user's configured provider, which fails when that provider is
        # the LDAP plugin.
        user_id = None
        for candidate in (username, "jellyfin"):
            if not candidate:
                continue
            session = authenticate_jellyfin(base, candidate, "")
            if session:
                token = session["AccessToken"]
                account = session.get("User") or {}
                user_id = account.get("Id")
                username = account.get("Name") or candidate
                break
        if token and not user_id:
            status, me = http(base + "/Users/Me", headers=emby_headers(token))
            user_id = me.get("Id") if isinstance(me, dict) else None
        if token and user_id:
            status, body = http(
                base + "/Users/{}/Password".format(user_id),
                method="POST",
                headers=emby_headers(token),
                data={"CurrentPw": "", "NewPw": password, "ResetPassword": False},
            )
            if status not in (200, 204):
                log("warning: Jellyfin machine password failed: {} {}".format(status, body))
                return None
            log("Jellyfin machine account ready: {}".format(username))
        else:
            # Fallback for a first account that already carries a password:
            # only the wizard endpoint can update it in that state.
            status, body = http(
                base + "/Startup/User",
                method="POST",
                data={"Name": "admin", "Password": password},
            )
            if status not in (200, 204):
                log("warning: Jellyfin startup user failed: {} {}".format(status, body))
                return None
            username = "admin"
        http(
            base + "/Startup/RemoteAccess",
            method="POST",
            data={"EnableRemoteAccess": True, "EnableAutomaticPortMapping": False},
        )
        http(base + "/Startup/Complete", method="POST")

    token = None
    for attempt in range(10):
        session = authenticate_jellyfin(base, username or "admin", password)
        if session:
            token = session["AccessToken"]
            break
        time.sleep(3)
    if not token:
        status, session = http(
            base + "/Users/AuthenticateByName",
            method="POST",
            headers=emby_headers(),
            data={"Username": username or "admin", "Pw": password},
        )
        log("warning: Jellyfin authentication failed: {} {}".format(status, session))
        return None
    headers = emby_headers(token)
    reconcile_libraries(base, headers)
    return {"base": base, "token": token, "adminUser": username or "admin"}


def library_specs():
    return [
        ("Movies", "movies", os.path.join(MEDIA_ROOT, "movies")),
        ("TV Shows", "tvshows", os.path.join(MEDIA_ROOT, "tv")),
        ("Music", "music", os.path.join(MEDIA_ROOT, "music")),
    ]


def reconcile_libraries(base, headers):
    # Jellyfin does not reject a duplicate library name: AddVirtualFolder
    # creates Movies, Movies2, Movies3, ... when the internal folder already
    # exists. Keep exactly one library per name, pointing at the expected
    # path, and drop the numbered duplicates.
    libraries = library_specs()
    for name, kind, path in libraries:
        status, existing = http(base + "/Library/VirtualFolders", headers=headers)
        entries = existing if status == 200 and isinstance(existing, list) else []
        pattern = re.compile(r"^{}\d*$".format(re.escape(name)), re.IGNORECASE)
        matching = [item for item in entries if pattern.match(item.get("Name") or "")]
        keep = next((item for item in matching if (item.get("Name") or "") == name), None)
        for item in matching:
            if keep is not None and item.get("Name") == keep.get("Name") and item.get("ItemId") == keep.get("ItemId"):
                continue
            query = urllib.parse.urlencode(
                {"name": item.get("Name"), "refreshLibrary": "false"}
            )
            status, body = http(
                base + "/Library/VirtualFolders?" + query,
                method="DELETE",
                headers=headers,
            )
            if status in (200, 204):
                log("Jellyfin library removed: {}".format(item.get("Name")))
            else:
                log(
                    "warning: Jellyfin library {} removal failed: {} {}".format(
                        item.get("Name"), status, body
                    )
                )
        if keep is not None and (keep.get("Locations") or []) == [path]:
            log("Jellyfin library already present: {}".format(name))
            continue
        # A POST with an existing name only replaces the media paths, so this
        # creates the library or repairs its locations.
        query = urllib.parse.urlencode(
            {"name": name, "collectionType": kind, "paths": path, "refreshLibrary": "true"}
        )
        status, body = http(
            base + "/Library/VirtualFolders?" + query,
            method="POST",
            headers=headers,
        )
        if status in (200, 204):
            log("Jellyfin library ensured: {}".format(name))
        else:
            log("warning: Jellyfin library {} failed: {} {}".format(name, status, body))


def seerr_setup(password, jellyfin):
    if jellyfin is None:
        log("warning: Seerr setup skipped because Jellyfin setup failed")
        return False
    base = "http://{}:{}".format(BASE_LOCAL, SEERR_PORT)
    if not wait(base + "/api/v1/status", "Seerr"):
        return False
    cookie_jar = CookieJar()
    opener = urllib.request.build_opener(urllib.request.HTTPCookieProcessor(cookie_jar))
    status, body = http(
        base + "/api/v1/auth/jellyfin",
        method="POST",
        data={
            "username": jellyfin["adminUser"],
            "password": password,
            "hostname": SEERR_JELLYFIN_HOST,
            "port": SEERR_JELLYFIN_PORT,
            "urlBase": "",
            "useSsl": False,
            # MediaServerType.JELLYFIN is 2 (PLEX=1, JELLYFIN=2, EMBY=3).
            "serverType": 2,
        },
        opener=opener,
    )
    if status not in (200, 201, 204):
        log("warning: Seerr Jellyfin login failed; complete Seerr setup manually: {} {}".format(status, body))
        return False
    log("Seerr Jellyfin login succeeded")
    # The auth route already stores the Jellyfin host, API key and server id.
    # Mark the instance initialized so the first-run wizard is not shown.
    status, body = http(
        base + "/api/v1/settings/initialize",
        method="POST",
        opener=opener,
    )
    if status in (200, 201, 204):
        log("Seerr initialized")
    else:
        log("warning: Seerr initialization failed: {} {}".format(status, body))
        return False
    radarr_key = api_key(RADARR_DATA)
    sonarr_key = api_key(SONARR_DATA)
    radarr_profile = quality_profile(arr_base(RADARR_PORT), radarr_key) if radarr_key else {}
    sonarr_profile = quality_profile(arr_base(SONARR_PORT), sonarr_key) if sonarr_key else {}
    if radarr_key:
        status, body = http(
            base + "/api/v1/settings/radarr",
            method="POST",
            data={
                "name": "Radarr",
                "hostname": SEERR_RADARR_HOST,
                "port": SEERR_RADARR_PORT,
                "apiKey": radarr_key,
                "useSsl": False,
                "baseUrl": "",
                "activeProfileId": radarr_profile.get("id", 1),
                "activeProfileName": radarr_profile.get("name", "Any"),
                "activeDirectory": os.path.join(MEDIA_ROOT, "movies"),
                "is4k": False,
                "isDefault": True,
                "minimumAvailability": "released",
                "tags": [],
                "overrideRule": [],
                "syncEnabled": True,
                "preventSearch": False,
                "tagRequests": False,
            },
            opener=opener,
        )
        if status in (200, 201, 204):
            log("Seerr Radarr settings saved")
        else:
            log("warning: Seerr Radarr settings failed: {} {}".format(status, body))
    if sonarr_key:
        status, body = http(
            base + "/api/v1/settings/sonarr",
            method="POST",
            data={
                "name": "Sonarr",
                "hostname": SEERR_SONARR_HOST,
                "port": SEERR_SONARR_PORT,
                "apiKey": sonarr_key,
                "useSsl": False,
                "baseUrl": "",
                "activeProfileId": sonarr_profile.get("id", 1),
                "activeProfileName": sonarr_profile.get("name", "Any"),
                "activeDirectory": os.path.join(MEDIA_ROOT, "tv"),
                "is4k": False,
                "isDefault": True,
                "languageProfileId": 1,
                "tags": [],
                "overrideRule": [],
                "syncEnabled": True,
                "preventSearch": False,
                "tagRequests": False,
                "seriesType": "standard",
                "animeSeriesType": "standard",
                "enableSeasonFolders": True,
                "monitorNewItems": "all",
            },
            opener=opener,
        )
        if status in (200, 201, 204):
            log("Seerr Sonarr settings saved")
        else:
            log("warning: Seerr Sonarr settings failed: {} {}".format(status, body))
    return True


def seerr_api_key():
    path = os.path.join(SEERR_CONFIG_DIR, "settings.json")
    try:
        with open(path, "r", encoding="utf-8") as handle:
            return (json.load(handle).get("main") or {}).get("apiKey") or ""
    except (OSError, json.JSONDecodeError):
        return ""


def seerr_configure():
    # Idempotent post-setup repairs. Runs on every provisioning pass so an
    # existing Seerr database is fixed without resetting it.
    key = seerr_api_key()
    if not key:
        log("warning: Seerr API key unavailable; skipping permission and server repair")
        return
    base = "http://{}:{}".format(BASE_LOCAL, SEERR_PORT)
    if not wait(base + "/api/v1/status", "Seerr"):
        return
    headers = {"X-Api-Key": key}

    status, main = http(base + "/api/v1/settings/main", headers=headers)
    if status == 200 and isinstance(main, dict):
        current = int(main.get("defaultPermissions") or 0)
        wanted = current | SEERR_APPROVE_PERMISSIONS
        if wanted != current:
            status, body = http(
                base + "/api/v1/settings/main",
                method="POST",
                headers=headers,
                data={"defaultPermissions": wanted},
            )
            if status == 200:
                log("Seerr default permissions updated: {}".format(wanted))
            else:
                log("warning: Seerr default permissions failed: {} {}".format(status, body))
    else:
        log("warning: Seerr main settings unavailable: {}".format(status))

    status, users = http(base + "/api/v1/user", headers=headers)
    if status == 200 and isinstance(users, dict):
        for user in users.get("results") or []:
            current = int(user.get("permissions") or 0)
            wanted = current | SEERR_APPROVE_PERMISSIONS
            if wanted == current:
                continue
            if current & 2:
                # ADMIN already implies every permission.
                continue
            status, body = http(
                base + "/api/v1/user/{}".format(user.get("id")),
                method="PUT",
                headers=headers,
                data={"permissions": wanted},
            )
            if status == 200:
                log("Seerr permissions updated for user {}".format(user.get("id")))
            else:
                log(
                    "warning: Seerr permissions for user {} failed: {} {}".format(
                        user.get("id"), status, body
                    )
                )
    else:
        log("warning: Seerr user list unavailable: {}".format(status))

    for name, host, port in (
        ("radarr", SEERR_RADARR_HOST, SEERR_RADARR_PORT),
        ("sonarr", SEERR_SONARR_HOST, SEERR_SONARR_PORT),
    ):
        status, entries = http(base + "/api/v1/settings/" + name, headers=headers)
        if status != 200 or not isinstance(entries, list):
            continue
        for entry in entries:
            if entry.get("hostname") == host and entry.get("port") == port:
                continue
            payload = {key: value for key, value in entry.items() if key != "id"}
            payload["hostname"] = host
            payload["port"] = port
            status, body = http(
                base + "/api/v1/settings/{}/{}".format(name, entry.get("id")),
                method="PUT",
                headers=headers,
                data=payload,
            )
            if status == 200:
                log("Seerr {} connection repaired: {}:{}".format(name, host, port))
            else:
                log(
                    "warning: Seerr {} connection repair failed: {} {}".format(
                        name, status, body
                    )
                )


def jellyfin_reconcile():
    # Runs on every pass so accumulated libraries are repaired in place,
    # without resetting Jellyfin's database.
    base = "http://{}:{}".format(BASE_LOCAL, JELLYFIN_PORT)
    password = read_env(PASSWORD_FILE, "MEDIA_ADMIN_PASSWORD")
    status, _ = http(base + "/System/Info/Public")
    if status != 200:
        log("warning: Jellyfin unreachable; skipping library reconcile")
        return
    session = authenticate_jellyfin(base, "jellyfin", password)
    if not session:
        log("warning: Jellyfin machine login failed; skipping library reconcile")
        return
    headers = emby_headers(session["AccessToken"])
    reconcile_libraries(base, headers)
    status, folders = http(base + "/Library/VirtualFolders", headers=headers)
    library_ids = set()
    if status == 200 and isinstance(folders, list):
        library_ids = {
            normalize_id(item.get("ItemId")) for item in folders if item.get("ItemId")
        }
    reconcile_user_views(base, headers, library_ids)


def normalize_id(value):
    return (value or "").replace("-", "").lower()


def reconcile_user_views(base, headers, library_ids):
    # Deleting a library leaves its CollectionFolder row behind until a
    # library validation runs (RemoveVirtualFolder with refreshLibrary=false
    # does not validate). The home page keeps rendering those rows, so detect
    # them from the resolved views and request one refresh to prune them.
    status, users = http(base + "/Users", headers=headers)
    if status != 200 or not isinstance(users, list):
        log("warning: Jellyfin user list unavailable: {}".format(status))
        return
    seen = set()
    for user in users:
        user_id = user.get("Id")
        name = user.get("Name")
        policy = user.get("Policy") or {}
        changed = False
        for key in ("EnabledFolders", "GroupedFolders"):
            values = policy.get(key) or []
            kept = [value for value in values if normalize_id(value) in library_ids]
            if kept != values:
                policy[key] = kept
                changed = True
        if changed:
            status, body = http(
                base + "/Users/{}/Policy".format(user_id),
                method="POST",
                headers=headers,
                data=policy,
            )
            if status in (200, 204):
                log("Jellyfin user policy cleaned for: {}".format(name))
            else:
                log(
                    "warning: Jellyfin user {} policy failed: {} {}".format(
                        name, status, body
                    )
                )
        status, views = http(base + "/Users/{}/Views".format(user_id), headers=headers)
        if status == 200 and isinstance(views, dict):
            names = [item.get("Name") or "" for item in views.get("Items") or []]
            seen.update(names)
            log("Jellyfin views for {}: {}".format(name, ", ".join(names)))
    stale = sorted(
        name
        for name in seen
        if any(
            re.match(r"^{}\d+$".format(re.escape(library)), name, re.IGNORECASE)
            for library, _, _ in library_specs()
        )
    )
    if stale:
        status, body = http(base + "/Library/Refresh", method="POST", headers=headers)
        if status in (200, 204):
            log(
                "Jellyfin library refresh requested to prune stale views: {}".format(
                    ", ".join(stale)
                )
            )
        else:
            log("warning: Jellyfin library refresh failed: {} {}".format(status, body))


def main():
    password = read_env(PASSWORD_FILE, "MEDIA_ADMIN_PASSWORD")
    qbt_password = read_env(QBIT_PASSWORD_FILE, "QBITTORRENT_PASSWORD")
    if not password:
        log("warning: missing MEDIA_ADMIN_PASSWORD in {}".format(PASSWORD_FILE))
    if not qbt_password:
        log("warning: missing QBITTORRENT_PASSWORD in {}".format(QBIT_PASSWORD_FILE))

    if QBIT_ENABLED:
        wait(arr_base(QBIT_PORT) + "/api/v2/app/version", "qBittorrent")
        configure_qbittorrent()
    if PROWLARR_ENABLED:
        wait(arr_base(PROWLARR_PORT) + "/ping", "Prowlarr")
    if RADARR_ENABLED:
        wait(arr_base(RADARR_PORT) + "/ping", "Radarr")
    if SONARR_ENABLED:
        wait(arr_base(SONARR_PORT) + "/ping", "Sonarr")
    if LIDARR_ENABLED:
        wait(arr_base(LIDARR_PORT) + "/ping", "Lidarr")

    apps = []
    if RADARR_ENABLED:
        apps.append((RADARR_PORT, RADARR_DATA, os.path.join(MEDIA_ROOT, "movies"), "v3"))
    if SONARR_ENABLED:
        apps.append((SONARR_PORT, SONARR_DATA, os.path.join(MEDIA_ROOT, "tv"), "v3"))
    if LIDARR_ENABLED:
        apps.append((LIDARR_PORT, LIDARR_DATA, os.path.join(MEDIA_ROOT, "music"), "v1"))

    for port, data_dir, path, api in apps:
        key = api_key(data_dir)
        if key:
            add_root(arr_base(port), key, path, api)

    if QBIT_ENABLED:
        # Each app names its qBittorrent category field differently.
        clients = (
            (RADARR_PORT, RADARR_DATA, "radarr", "v3", "movieCategory"),
            (SONARR_PORT, SONARR_DATA, "sonarr", "v3", "tvCategory"),
            (LIDARR_PORT, LIDARR_DATA, "lidarr", "v1", "musicCategory"),
        )
        for port, data_dir, category, api, category_field in clients:
            if not any(port == app[0] for app in apps):
                continue
            key = api_key(data_dir)
            if key:
                add_download_client(
                    arr_base(port), key, qbt_password, category, api, category_field
                )

    if LIDARR_ENABLED:
        key = api_key(LIDARR_DATA)
        if key:
            configure_lidarr_naming(arr_base(LIDARR_PORT), key)

    if PROWLARR_ENABLED:
        prowlarr_key = api_key(PROWLARR_DATA)
        if prowlarr_key:
            add_prowlarr_applications(prowlarr_key)
            add_prowlarr_indexers(prowlarr_key)

    marker = os.environ.get("JELLYFIN_BOOTSTRAP_MARKER", "")
    bootstrapped = bool(marker) and os.path.exists(marker)
    if SEERR_ENABLED and not bootstrapped and reset_incomplete_seerr():
        log("Seerr bootstrap state reset for a clean setup")
    jellyfin = None
    if JELLYFIN_ENABLED and not bootstrapped:
        jellyfin = jellyfin_setup(password, None)
        if jellyfin is None:
            log("warning: Jellyfin bootstrap incomplete, Seerr setup skipped")
    if SEERR_ENABLED and jellyfin is not None:
        if not seerr_setup(password, jellyfin):
            log("warning: Seerr setup incomplete; bootstrap will retry")
            jellyfin = None
    if JELLYFIN_ENABLED and not bootstrapped and jellyfin is not None and marker:
        with open(marker, "w", encoding="utf-8") as handle:
            handle.write("done\n")
    if SEERR_ENABLED:
        seerr_configure()
    if JELLYFIN_ENABLED and bootstrapped:
        jellyfin_reconcile()
    log("media provisioning finished")


if __name__ == "__main__":
    main()
