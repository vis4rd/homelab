#!/bin/sh
set -eu

read_secret() {
  file="/run/secrets/$1"
  [ -s "$file" ] || { echo "Secret $1 is missing or empty" >&2; exit 1; }
  cat "$file"
}

JELLYFIN_API_KEY=$(read_secret jellyfin_api_key)
SONARR_API_KEY=$(read_secret sonarr_api_key)
RADARR_API_KEY=$(read_secret radarr_api_key)
PROWLARR_API_KEY=$(read_secret prowlarr_api_key)

# Pass secrets via the environment (not -v) so values with backslashes are not mangled by awk
export JELLYFIN_API_KEY SONARR_API_KEY RADARR_API_KEY PROWLARR_API_KEY

awk '{
  gsub("__JELLYFIN_API_KEY__", ENVIRON["JELLYFIN_API_KEY"])
  gsub("__SONARR_API_KEY__", ENVIRON["SONARR_API_KEY"])
  gsub("__RADARR_API_KEY__", ENVIRON["RADARR_API_KEY"])
  gsub("__PROWLARR_API_KEY__", ENVIRON["PROWLARR_API_KEY"])
  print
}' /config/config.yml.template > /tmp/config.yml

exec /bin/json_exporter --config.file=/tmp/config.yml --log.level=warn
