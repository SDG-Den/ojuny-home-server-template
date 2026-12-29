#!/usr/bin/env python3
"""Seed the home server nix-settings-gui configuration for a new install."""

import argparse
import json
import os


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--home", required=True, help="installer target home path")
    parser.add_argument("--flake-path", required=True, help="runtime installed flake path")
    parser.add_argument("--username", required=True, help="primary username")
    parser.add_argument("--hostname", required=True, help="system hostname")
    parser.add_argument("--shell", required=True, help="login shell name")
    args = parser.parse_args()

    for name in ("home", "flake_path", "username", "hostname"):
        if not getattr(args, name).strip():
            parser.error("--{} must not be empty".format(name.replace("_", "-")))

    config_dir = os.path.join(args.home, ".config", "nix-settings-gui")
    config_path = os.path.join(config_dir, "config.json")
    payload = {
        "flake_path": args.flake_path,
        "rebuild_command": "sudo ojuny rebuild",
    }

    os.makedirs(config_dir, exist_ok=True)
    with open(config_path, "w", encoding="utf-8") as handle:
        json.dump(payload, handle, indent=2)
        handle.write("\n")
    print("seed-home: wrote {}".format(config_path))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
