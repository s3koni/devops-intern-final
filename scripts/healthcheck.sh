#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://localhost:8080}"

echo "Checking application: $URL"

if ! STATUS=$(curl \
    --silent \
    --show-error \
    --output /dev/null \
    --write-out '%{http_code}' \
    --max-time 5 \
    "$URL"); then
    echo "ERROR: Unable to reach application at $URL" >&2
    exit 1
fi

if [[ "$STATUS" != "200" ]]; then
    echo "ERROR: Expected HTTP 200, received HTTP $STATUS" >&2
    exit 1
fi

echo "SUCCESS: Application returned HTTP 200"
exit 0
