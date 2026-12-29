#!/usr/bin/env bash
set -euo pipefail

default_clone_dir="${OJUNY_CLONE_DIR:-$HOME/repos/nix-flake}"
branch="${OJUNY_BRANCH:-}"

while [ "$#" -gt 0 ]; do
  case "$1" in
  --branch | -b)
    if [ "$#" -lt 2 ] || [ -z "$2" ]; then
      echo "setup: --branch needs a value" >&2
      exit 2
    fi
    branch="$2"
    shift 2
    ;;
  *)
    echo "setup: unknown argument: $1" >&2
    exit 2
    ;;
  esac
done

printf '\033[2J\033[H'
cat <<'EOF'
Ojuny minimal template setup

Fork the template, then enter the URL of your fork.
EOF

read -rp "Git URL of your fork: " fork_url
[ -n "${fork_url:-}" ] || {
  echo "setup: no URL given, aborting" >&2
  exit 1
}

list_branches() {
  git ls-remote --heads -- "$fork_url" 2>/dev/null | sed 's#.*refs/heads/##' | sort -u || true
}

if [ -z "$branch" ]; then
  branches="$(list_branches)"
  if [ -n "$branches" ]; then
    echo "Branches in your fork:"
    while IFS= read -r listed_branch; do
      printf '  %s\n' "$listed_branch"
    done <<<"$branches"
  fi
  read -rp "Branch of your fork [repository default]: " branch_answer
  branch="${branch_answer:-}"
fi

if [ -n "$branch" ] && ! git check-ref-format --branch "$branch" >/dev/null 2>&1; then
  echo "setup: invalid branch: $branch" >&2
  exit 2
fi

read -rp "Location to clone into [$default_clone_dir]: " answer
clone_dir="${answer:-$default_clone_dir}"
if [ -e "$clone_dir" ]; then
  echo "setup: $clone_dir already exists" >&2
  exit 1
fi

mkdir -p "$(dirname "$clone_dir")"
if [ -n "$branch" ]; then
  git clone --branch "$branch" "$fork_url" "$clone_dir"
else
  git clone "$fork_url" "$clone_dir"
fi
clone_dir="$(cd "$clone_dir" && pwd)"
export OJUNY_ROOT="$clone_dir"
export OJUNY_CLONE_PATH="$clone_dir"
cd "$clone_dir"

state_version="26.11"
if grep -q '^ID=ojuny' /etc/os-release 2>/dev/null &&
  [ -L /etc/ojuny/flake-source ]; then
  source="$(readlink -f /etc/ojuny/flake-source)"
  candidate="$(
    nix eval --raw "path:$source#nixosConfigurations.$(uname -n).config.system.stateVersion" 2>/dev/null || true
  )"
  [ -n "$candidate" ] && state_version="$candidate"
fi
if [ -z "${candidate:-}" ] && [ -f /etc/nixos/configuration.nix ]; then
  candidate="$(
    sed -n 's/.*system\.stateVersion[[:space:]]*=[[:space:]]*"\([0-9][0-9.]*\)".*/\1/p' \
      /etc/nixos/configuration.nix | head -n1
  )"
  [ -n "$candidate" ] && state_version="$candidate"
fi

echo "==> generate-hw"
generate-hw --force
echo "==> generate-user"
generate-user --force --state-version "$state_version"
read -rp "Hostname [$(uname -n)]: " hostname
hostname="${hostname:-$(uname -n)}"
echo "==> create-new-system"
create-new-system --force --state-version="$state_version" --hostname="$hostname"

users_file="$(python3 "$clone_dir/scripts/flake_structure.py" --root "$clone_dir" --non-interactive path --module users --fallback modules/00-user.nix 2>/dev/null || true)"
username=""
login_shell=""
if [ -n "$users_file" ] && [ -f "$users_file" ]; then
  username="$(sed -n 's/.*ojuny\.primaryUser = "\([^"]*\)".*/\1/p' "$users_file" | head -n1 || true)"
  login_shell="$(sed -n 's/.*shell = pkgs\.\([A-Za-z0-9_-]*\);.*/\1/p' "$users_file" | head -n1 || true)"
fi
username="${username:-${USER:-$(id -un)}}"
login_shell="${login_shell:-${SHELL:-bash}}"
login_shell="${login_shell##*/}"
echo "==> seed-home"
nix run "$clone_dir#seed-home" -- \
  --home "$HOME" \
  --flake-path "$clone_dir" \
  --username "$username" \
  --hostname "$hostname" \
  --shell "$login_shell"

git add -A
host="$hostname"

echo
read -rp "Rebuild and reboot now? [y/N] " rebuild
case "$rebuild" in
[yY] | [yY][eE][sS])
  nixos-rebuild boot --flake "$clone_dir#$host" --sudo
  read -rp "Reboot now? [y/N] " reboot
  case "$reboot" in
  [yY] | [yY][eE][sS]) sudo systemctl reboot ;;
  esac
  ;;
*)
  echo "setup: done. Rebuild later with:"
  echo "  nixos-rebuild boot --flake $clone_dir#$host"
  ;;
esac
