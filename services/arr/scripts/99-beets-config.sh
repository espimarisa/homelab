#!/usr/bin/with-contenv bash
set -e

mkdir -p /config/beets /config/beets-logs

# env substr stuff since beets sucks
envsubst '$LASTFM_API_KEY $FANARTTV_API_KEY $GENIUS_API_KEY' </beets/config.yaml >/config/beets/config.yaml

chown -R "${PUID}:${PGID}" /config/beets /config/beets-logs
chmod 600 /config/beets/config.yaml
