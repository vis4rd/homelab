#!/bin/sh
set -eu

: "${JELLYFIN_API_KEY:?JELLYFIN_API_KEY is required}"
: "${SONARR_API_KEY:?SONARR_API_KEY is required}"
: "${RADARR_API_KEY:?RADARR_API_KEY is required}"
: "${PROWLARR_API_KEY:?PROWLARR_API_KEY is required}"

awk -v jf="$JELLYFIN_API_KEY" -v so="$SONARR_API_KEY" -v ra="$RADARR_API_KEY" -v pr="$PROWLARR_API_KEY" '{
  gsub("__JELLYFIN_API_KEY__", jf)
  gsub("__SONARR_API_KEY__", so)
  gsub("__RADARR_API_KEY__", ra)
  gsub("__PROWLARR_API_KEY__", pr)
  print
}' /config/config.yml.template > /tmp/config.yml

exec /bin/json_exporter --config.file=/tmp/config.yml --log.level=warn
