#!/usr/bin/env python3
import base64
import ipaddress
import json
import os
import time
import urllib.error
import urllib.request

PORTAL_PORT = int(os.environ.get("PORTAL_PORT", "8888"))
ADMIN_FILE = os.environ.get("ADMIN_FILE", "/var/lib/ojuny/wg-portal/admin.env")
DATABASE_FILE = os.environ.get("DATABASE_FILE", "/var/lib/ojuny/wg-portal/data/wg-portal.sqlite")
INTERFACE = os.environ.get("INTERFACE", "wg0")
ADDRESS = os.environ.get("ADDRESS", "10.44.0.1/24")
LISTEN_PORT = int(os.environ.get("LISTEN_PORT", "51820"))
ALLOWED_IPS = [value for value in os.environ.get("ALLOWED_IPS", "").split(",") if value]
EXTERNAL_HOST = os.environ.get("EXTERNAL_HOST", "")
AUTO_ENDPOINT = os.environ.get("AUTO_ENDPOINT", "0") == "1"
LOCAL_ADDRESS = os.environ.get("LOCAL_ADDRESS", "")
ENDPOINT = ""

BASE = "http://127.0.0.1:{}".format(PORTAL_PORT)


def log(message):
    print(message, flush=True)


def admin_credentials():
    password = ""
    token = ""
    try:
        with open(ADMIN_FILE, "r", encoding="utf-8") as handle:
            for line in handle:
                if line.startswith("WG_PORTAL_ADMIN_PASSWORD="):
                    password = line.split("=", 1)[1].strip()
                elif line.startswith("WG_PORTAL_API_TOKEN="):
                    token = line.split("=", 1)[1].strip()
    except OSError:
        pass
    return password, token


def basic(username, secret):
    value = base64.b64encode("{}:{}".format(username, secret).encode("utf-8")).decode("ascii")
    return "Basic " + value


def auth_candidates(password, token):
    # The REST API may accept the admin password, the API token as a basic
    # auth password, or the token as a bearer credential.
    candidates = []
    if password:
        candidates.append(basic("admin", password))
    if token:
        candidates.append(basic("admin", token))
        candidates.append("Bearer " + token)
    return candidates


def http(path, method="GET", data=None, auth=""):
    headers = {"Accept": "application/json"}
    if auth:
        headers["Authorization"] = auth
    body = None
    if data is not None:
        body = json.dumps(data).encode("utf-8")
        headers["Content-Type"] = "application/json"
    request = urllib.request.Request(BASE + "/api/v1" + path, data=body, headers=headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            raw = response.read()
            return response.status, json.loads(raw) if raw else None
    except urllib.error.HTTPError as error:
        return error.code, error.read().decode("utf-8", errors="replace")
    except Exception as error:  # noqa: BLE001
        return None, str(error)


def wait(candidates):
    for _ in range(90):
        for auth in candidates:
            status, _body = http("/interface/all", auth=auth)
            if status == 200:
                return auth
        time.sleep(2)
    return None


def desired():
    interface = ipaddress.ip_interface(ADDRESS)
    network = str(interface.network)
    value = {
        "Identifier": INTERFACE,
        "DisplayName": "Ojuny VPN",
        "Mode": "server",
        "Addresses": [ADDRESS],
        "ListenPort": LISTEN_PORT,
        # Peers get an address from the VPN network, the server as DNS and
        # may route the VPN network plus any extra networks (the proxy).
        "PeerDefNetwork": [network],
        "PeerDefDns": [str(interface.ip)],
        "PeerDefAllowedIPs": [network] + ALLOWED_IPS,
        "CreateDefaultPeer": True,
    }
    if ENDPOINT:
        value["PeerDefEndpoint"] = ENDPOINT
    return value


def fetch_text(url, timeout=10):
    request = urllib.request.Request(url, headers={"Accept": "text/plain"})
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            return response.read().decode("utf-8", errors="replace").strip()
    except Exception:  # noqa: BLE001
        return ""


def detect_endpoint():
    # The endpoint written into client configs must be reachable from the
    # client: the configured host, the detected public address, or - when
    # nothing better is known - the server's own address.
    if EXTERNAL_HOST:
        return "{}:{}".format(EXTERNAL_HOST, LISTEN_PORT)
    if AUTO_ENDPOINT:
        for url in (
            "https://api.ipify.org",
            "https://ifconfig.me/ip",
            "https://checkip.amazonaws.com",
        ):
            value = fetch_text(url)
            try:
                address = ipaddress.ip_address(value)
            except ValueError:
                continue
            if address.version == 4 and not address.is_private:
                return "{}:{}".format(address, LISTEN_PORT)
    if LOCAL_ADDRESS:
        return "{}:{}".format(LOCAL_ADDRESS, LISTEN_PORT)
    return ""


def ensure_interface(auth):
    status, interfaces = http("/interface/all", auth=auth)
    if status != 200 or not isinstance(interfaces, list):
        log("warning: wg-portal interface list unavailable: {}".format(status))
        return
    wanted = desired()
    current = next((item for item in interfaces if item.get("Identifier") == INTERFACE), None)
    if current is None:
        status, template = http("/interface/prepare", auth=auth)
        if status != 200 or not isinstance(template, dict):
            log("warning: wg-portal interface template unavailable: {}".format(status))
            return
        template.update(wanted)
        status, body = http("/interface/new", method="POST", data=template, auth=auth)
        if status not in (200, 201):
            log("warning: VPN interface creation failed: {} {}".format(status, body))
            return
        log("VPN interface created: {}".format(INTERFACE))
        # The create endpoint may ignore non-essential fields, so compare
        # against the stored record and repair them with an update.
        status, current = http("/interface/by-id/{}".format(INTERFACE), auth=auth)
        if status != 200 or not isinstance(current, dict):
            log("warning: VPN interface read-back failed: {}".format(status))
            return
    changed = {key: value for key, value in wanted.items() if current.get(key) != value}
    if not changed:
        log("VPN interface already present: {}".format(INTERFACE))
        return
    current.update(changed)
    status, body = http(
        "/interface/by-id/{}".format(INTERFACE),
        method="PUT",
        data=current,
        auth=auth,
    )
    if status == 200:
        log("VPN interface updated: {}".format(", ".join(sorted(changed))))
    else:
        log("warning: VPN interface update failed: {} {}".format(status, body))


def ensure_peer_endpoints(auth):
    # Peers created before the endpoint was configured keep an empty
    # "Endpoint = " line, which clients refuse to import.
    if not ENDPOINT:
        return
    status, peers = http("/peer/by-interface/{}".format(INTERFACE), auth=auth)
    if status != 200 or not isinstance(peers, list):
        log("warning: wg-portal peer list unavailable: {}".format(status))
        return
    for peer in peers:
        endpoint = peer.get("Endpoint")
        if isinstance(endpoint, dict):
            if endpoint.get("Value"):
                continue
            endpoint["Value"] = ENDPOINT
        else:
            if endpoint:
                continue
            peer["Endpoint"] = {"Value": ENDPOINT, "Overridable": True}
        status, body = http(
            "/peer/by-id/{}".format(peer.get("Identifier")),
            method="PUT",
            data=peer,
            auth=auth,
        )
        if status == 200:
            log("peer endpoint repaired: {}".format(peer.get("Identifier")))
        else:
            log("warning: peer endpoint repair failed: {} {}".format(status, body))


def main():
    global ENDPOINT
    ENDPOINT = detect_endpoint()
    log("client endpoint: {}".format(ENDPOINT or "not configured"))
    password, token = admin_credentials()
    candidates = auth_candidates(password, token)
    if not candidates:
        log("warning: wg-portal admin credentials unavailable")
        raise SystemExit(1)
    auth = wait(candidates)
    if auth is None:
        log("warning: wg-portal did not become reachable")
        # The API token is only stored when the admin user is first created,
        # so a database from before the token existed can never authenticate.
        log(
            "hint: if the admin user predates the API token, reset the portal "
            "database once by removing {} and restarting docker-wg-portal".format(DATABASE_FILE)
        )
        raise SystemExit(1)
    ensure_interface(auth)
    ensure_peer_endpoints(auth)


if __name__ == "__main__":
    main()
