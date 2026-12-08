#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  ojuny-server password list
  ojuny-server password get <service>
  ojuny-server password set <service>
  ojuny-server password rotate <service>

Services: pihole, media, grafana, qbittorrent, ldap, nextcloud
EOF
}

die() {
  printf 'ojuny-server: %s\n' "$*" >&2
  exit 1
}

service_file() {
  case "$1" in
    pihole) printf '%s\n' "/var/lib/ojuny/pihole/pihole.env" ;;
    media) printf '%s\n' "/var/lib/ojuny/media/admin.env" ;;
    grafana) printf '%s\n' "/var/lib/ojuny/grafana/admin.env" ;;
    qbittorrent) printf '%s\n' "/var/lib/ojuny/qbittorrent/admin.env" ;;
    ldap) printf '%s\n' "/var/lib/ojuny/ldap/admin-password" ;;
    nextcloud) printf '%s\n' "/var/lib/ojuny/nextcloud/admin.env" ;;
    *) return 1 ;;
  esac
}

service_key() {
  case "$1" in
    pihole) printf '%s\n' "FTLCONF_webserver_api_password" ;;
    media) printf '%s\n' "MEDIA_ADMIN_PASSWORD" ;;
    grafana) printf '%s\n' "GF_SECURITY_ADMIN_PASSWORD" ;;
    qbittorrent) printf '%s\n' "QBITTORRENT_PASSWORD" ;;
    ldap) printf '%s\n' "LDAP_ADMIN_PASSWORD" ;;
    nextcloud) printf '%s\n' "NEXTCLOUD_ADMIN_PASSWORD" ;;
    *) return 1 ;;
  esac
}

service_unit() {
  case "$1" in
    pihole) printf '%s\n' "docker-pihole.service" ;;
    media) printf '%s\n' "ojuny-media-provision.service" ;;
    grafana) printf '%s\n' "grafana.service" ;;
    qbittorrent) printf '%s\n' "ojuny-qbittorrent-secrets.service" ;;
    ldap) printf '%s\n' "ojuny-ldap-secrets.service" ;;
    nextcloud) printf '%s\n' "ojuny-nextcloud-secrets.service" ;;
    *) return 1 ;;
  esac
}

read_value() {
  local file="$1" key="$2"
  if [ "$(id -u)" -eq 0 ]; then
    sed -n "s/^${key}=//p" "$file"
  else
    sudo sed -n "s/^${key}=//p" "$file"
  fi
}

write_value() {
  local file="$1" key="$2" value="$3"
  local tmp dir
  tmp="$(mktemp)"
  trap 'rm -f "$tmp"' RETURN

  dir="$(dirname "$file")"
  [ -d "$dir" ] || install -d -m 0700 "$dir"
  if [ -f "$file" ]; then
    grep -v "^${key}=" "$file" >"$tmp" || true
  fi
  printf '%s=%s\n' "$key" "$value" >>"$tmp"
  install -m 0600 "$tmp" "$file"
}

restart_unit() {
  local unit="$1"
  if systemctl list-unit-files "$unit" >/dev/null 2>&1; then
    systemctl restart "$unit" || true
  fi
}

password_list() {
  local service file
  for service in pihole media grafana qbittorrent ldap nextcloud; do
    file="$(service_file "$service")"
    printf '%-12s %s\n' "$service" "$file"
  done
}

password_get() {
  local service="${1:-}"
  local file key
  [ -n "$service" ] || die "password get needs a service"
  file="$(service_file "$service")" || die "unknown service: $service"
  key="$(service_key "$service")"
  [ -r "$file" ] || [ "$(id -u)" -eq 0 ] || sudo test -r "$file" || die "password file not readable: $file"
  read_value "$file" "$key"
}

password_set() {
  local service="${1:-}"
  local file key unit value confirm
  [ -n "$service" ] || die "password set needs a service"
  [ "$service" = nextcloud ] && die "change the Nextcloud admin password in the Nextcloud UI"
  file="$(service_file "$service")" || die "unknown service: $service"
  key="$(service_key "$service")"
  unit="$(service_unit "$service")"

  read -rsp "New password for ${service}: " value
  printf '\n'
  read -rsp "Confirm password: " confirm
  printf '\n'
  [ "$value" = "$confirm" ] || die "passwords do not match"
  [ -n "$value" ] || die "password cannot be empty"

  write_value "$file" "$key" "$value"
  restart_unit "$unit"
  printf 'updated %s\n' "$service"
}

password_rotate() {
  local service="${1:-}"
  local file key unit value
  [ -n "$service" ] || die "password rotate needs a service"
  [ "$service" = nextcloud ] && die "change the Nextcloud admin password in the Nextcloud UI"
  file="$(service_file "$service")" || die "unknown service: $service"
  key="$(service_key "$service")"
  unit="$(service_unit "$service")"
  value="$(openssl rand -hex 16)"
  write_value "$file" "$key" "$value"
  restart_unit "$unit"
  printf '%s\n' "$value"
}

main() {
  local group="${1:-}" action="${2:-}" service="${3:-}"

  case "$group" in
    password)
      case "$action" in
        list) password_list ;;
        get) password_get "$service" ;;
        set)
          if [ "$(id -u)" -ne 0 ]; then
            exec sudo "$0" "$@"
          fi
          password_set "$service"
          ;;
        rotate)
          if [ "$(id -u)" -ne 0 ]; then
            exec sudo "$0" "$@"
          fi
          password_rotate "$service"
          ;;
        *) usage; exit 1 ;;
      esac
      ;;
    *) usage; exit 1 ;;
  esac
}

main "$@"
