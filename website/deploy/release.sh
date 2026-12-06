#!/usr/bin/env bash
# Runs on the VPS for every deploy (deploy.ps1 uploads and calls it).
# Unpacks a new release, builds it, switches `current` to it, reloads PM2, and checks it answers.
# If the build or the health check fails, the previous release keeps serving.
#
#   bash release.sh <tarball> [app-dir] [port]
set -euo pipefail

TARBALL="$1"
APP_DIR="${2:-/var/www/keepworking}"
PORT="${3:-7006}"
RELEASE="$APP_DIR/releases/$(date +%Y%m%d-%H%M%S)"
PREVIOUS="$(readlink -f "$APP_DIR/current" 2>/dev/null || true)"

echo "==> Unpacking to $RELEASE"
mkdir -p "$RELEASE"
tar -xzf "$TARBALL" -C "$RELEASE"
rm -f "$TARBALL"

echo "==> Installing and building"
cd "$RELEASE"
# Dev dependencies (TypeScript etc.) are needed for the build.
NODE_ENV=development npm ci --no-audit --no-fund --loglevel=error
NEXT_TELEMETRY_DISABLED=1 npm run build

echo "==> Switching to the new release"
ln -sfn "$RELEASE" "$APP_DIR/current"
export APP_DIR PORT
if pm2 describe keepworking >/dev/null 2>&1; then
    pm2 reload "$RELEASE/deploy/ecosystem.config.cjs" --update-env
else
    pm2 start "$RELEASE/deploy/ecosystem.config.cjs"
fi
pm2 save >/dev/null

echo "==> Health check"
ok=0
for _ in $(seq 1 20); do
    if curl -fsS -o /dev/null "http://127.0.0.1:$PORT/"; then ok=1; break; fi
    sleep 1
done
if [ "$ok" -ne 1 ]; then
    echo "!! The new release didn't answer on port $PORT."
    if [ -n "$PREVIOUS" ] && [ -d "$PREVIOUS" ]; then
        echo "!! Rolling back to $PREVIOUS"
        ln -sfn "$PREVIOUS" "$APP_DIR/current"
        pm2 reload "$PREVIOUS/deploy/ecosystem.config.cjs" --update-env
    fi
    exit 1
fi

# Keep the last 3 releases for quick rollback.
ls -1dt "$APP_DIR"/releases/*/ | tail -n +4 | xargs -r rm -rf

echo "==> Live: $(basename "$RELEASE") on 127.0.0.1:$PORT"
