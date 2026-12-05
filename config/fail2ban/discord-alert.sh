#!/bin/sh
WEBHOOK_URL=""

# Grab the smartd environment variable, or use $1 for manual testing ig
MESSAGE="${SMARTD_MESSAGE:-$1}"

# Prevent curl from hanging the daemon by enforcing a 10-second timeout
curl -H "Content-Type: application/json" -d "{\"content\": \"$MESSAGE\"}" --max-time 10 "$WEBHOOK_URL"
