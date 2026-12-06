#!/usr/bin/env bash
# Deploy the keepworking website to this server (Ubuntu / Debian). One file, safe to re-run.
#
#   curl -fsSL https://raw.githubusercontent.com/Mubeen-jawed/keepworking/main/deploy.sh | sudo bash
#   or: sudo bash deploy.sh
#
# Optional settings, e.g.  curl ... | sudo EMAIL=you@example.com bash
#   EMAIL   email for Let's Encrypt expiry notices
#   DOMAIN  (default keepworking.revenuelyft.com)   PORT (default 7006)
#   REPO / BRANCH  where to pull the code from
#
# Each step checks first and only does something when it's needed:
# missing packages are installed, existing ones are left alone; an unchanged commit isn't rebuilt;
# an existing Nginx site / HTTPS certificate isn't touched. A failed build or a new version that
# doesn't start leaves the previous version serving.
set -euo pipefail

DOMAIN="${DOMAIN:-keepworking.revenuelyft.com}"
PORT="${PORT:-7006}"
REPO="${REPO:-https://github.com/Mubeen-jawed/keepworking.git}"
BRANCH="${BRANCH:-main}"
EMAIL="${EMAIL:-}"
APP_USER="keepworking"
APP_DIR="/opt/keepworking"
SERVICE="keepworking"

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { printf '    \033[32m✓\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!\033[0m %s\n' "$*"; }
die()  { printf '\n\033[1;31mError:\033[0m %s\n' "$*" >&2; exit 1; }
as_app() { runuser -u "$APP_USER" -- "$@"; }

[ "$(id -u)" -eq 0 ] || die "Run as root: sudo bash deploy.sh"
command -v apt-get >/dev/null || die "This script supports Ubuntu / Debian (apt) servers."
export DEBIAN_FRONTEND=noninteractive

# ---------------------------------------------------------------- packages
step "System packages"
missing=()
for pkg in git curl ca-certificates nginx certbot python3-certbot-nginx; do
    if dpkg -s "$pkg" >/dev/null 2>&1; then ok "$pkg already installed"; else missing+=("$pkg"); fi
done
if [ ${#missing[@]} -gt 0 ]; then
    echo "    Installing: ${missing[*]}"
    apt-get update -qq
    apt-get install -y -qq "${missing[@]}" >/dev/null
    ok "installed ${missing[*]}"
fi
systemctl is-enabled --quiet nginx || systemctl enable --quiet nginx
systemctl is-active --quiet nginx || systemctl start nginx

step "Node.js (Next.js needs 20.9 or newer)"
node_ok() {
    command -v node >/dev/null 2>&1 &&
    node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>20||(a===20&&b>=9)?0:1)'
}
if node_ok; then
    ok "node $(node -v) already installed"
else
    echo "    Installing Node.js 22"
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null
    apt-get install -y -qq nodejs >/dev/null
    node_ok || die "Node.js install failed."
    ok "installed node $(node -v)"
fi
NODE_BIN="$(command -v node)"

# ---------------------------------------------------------------- app user
step "App user"
if id "$APP_USER" >/dev/null 2>&1; then
    ok "user $APP_USER exists"
else
    useradd --system --home-dir "$APP_DIR" --create-home --shell /usr/sbin/nologin "$APP_USER"
    ok "created user $APP_USER (no login)"
fi
mkdir -p "$APP_DIR/releases"
chown "$APP_USER":"$APP_USER" "$APP_DIR" "$APP_DIR/releases"

# ---------------------------------------------------------------- code
step "Code from $REPO ($BRANCH)"
export GIT_TERMINAL_PROMPT=0
if [ -d "$APP_DIR/repo/.git" ]; then
    as_app git -C "$APP_DIR/repo" fetch -q origin "$BRANCH" || die "Couldn't fetch from $REPO."
    as_app git -C "$APP_DIR/repo" reset -q --hard "origin/$BRANCH"
    ok "updated"
else
    as_app git clone -q --branch "$BRANCH" "$REPO" "$APP_DIR/repo" ||
        die "Couldn't clone $REPO. If the repository is private, make it public or add this server's SSH key as a deploy key and set REPO=git@github.com:Mubeen-jawed/keepworking.git"
    ok "cloned"
fi
COMMIT="$(as_app git -C "$APP_DIR/repo" rev-parse --short HEAD)"
RELEASE="$APP_DIR/releases/$COMMIT"
PREVIOUS="$(readlink -f "$APP_DIR/current" 2>/dev/null || true)"
ok "commit $COMMIT"

# ---------------------------------------------------------------- build
step "Build"
if [ "$PREVIOUS" = "$RELEASE" ] && [ -d "$RELEASE/.next" ] && systemctl is-active --quiet "$SERVICE"; then
    ok "commit $COMMIT is already built and running; skipping build"
    rebuilt=0
else
    rm -rf "$RELEASE"
    as_app cp -r "$APP_DIR/repo/website" "$RELEASE"
    cd "$RELEASE"
    echo "    npm ci"
    as_app env NODE_ENV=development npm ci --no-audit --no-fund --loglevel=error ||
        { rm -rf "$RELEASE"; die "npm ci failed; the previous version is still live."; }
    echo "    next build"
    as_app env NEXT_TELEMETRY_DISABLED=1 npm run build ||
        { rm -rf "$RELEASE"; die "Build failed; the previous version is still live."; }
    ok "built $COMMIT"
    rebuilt=1
fi

# ---------------------------------------------------------------- service
step "Service on 127.0.0.1:$PORT"
owner="$(ss -ltnpH "sport = :$PORT" 2>/dev/null | head -1 || true)"
if [ -n "$owner" ] && ! systemctl is-active --quiet "$SERVICE"; then
    die "Port $PORT is already used by another program: $owner
       Free it, or re-run with a different port: PORT=7007 ... (and update DNS/Nginx accordingly)."
fi

UNIT="/etc/systemd/system/$SERVICE.service"
unit_content="[Unit]
Description=keepworking website (Next.js)
After=network.target

[Service]
Type=simple
User=$APP_USER
WorkingDirectory=$APP_DIR/current
Environment=NODE_ENV=production NEXT_TELEMETRY_DISABLED=1
ExecStart=$NODE_BIN $APP_DIR/current/node_modules/next/dist/bin/next start -p $PORT -H 127.0.0.1
Restart=always
RestartSec=3

[Install]
WantedBy=multi-user.target
"
if [ -f "$UNIT" ] && [ "$(cat "$UNIT")" = "$unit_content" ]; then
    ok "systemd service unchanged"
else
    printf '%s' "$unit_content" > "$UNIT"
    systemctl daemon-reload
    ok "systemd service written"
fi
systemctl is-enabled --quiet "$SERVICE" || systemctl enable --quiet "$SERVICE"

ln -sfn "$RELEASE" "$APP_DIR/current"
if [ "$rebuilt" -eq 1 ] || ! systemctl is-active --quiet "$SERVICE"; then
    systemctl restart "$SERVICE"
fi

healthy=0
for _ in $(seq 1 30); do
    if curl -fsS -o /dev/null "http://127.0.0.1:$PORT/"; then healthy=1; break; fi
    sleep 1
done
if [ "$healthy" -ne 1 ]; then
    journalctl -u "$SERVICE" -n 20 --no-pager || true
    if [ -n "$PREVIOUS" ] && [ -d "$PREVIOUS" ] && [ "$PREVIOUS" != "$RELEASE" ]; then
        ln -sfn "$PREVIOUS" "$APP_DIR/current"
        systemctl restart "$SERVICE"
        die "The new version didn't start, so the previous one ($(basename "$PREVIOUS")) was restored."
    fi
    die "The site didn't start on port $PORT. See the log above."
fi
ok "site answering on 127.0.0.1:$PORT"

# Keep the 3 newest releases.
ls -1dt "$APP_DIR"/releases/*/ 2>/dev/null | tail -n +4 | xargs -r rm -rf

# ---------------------------------------------------------------- nginx
step "Nginx site $DOMAIN"
SITE="/etc/nginx/sites-available/$DOMAIN"
if [ -f "$SITE" ]; then
    ok "site config exists; left as is"
else
    cat > "$SITE" <<NGINX
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;

    gzip on;
    gzip_types text/css application/javascript application/json image/svg+xml;

    location /_next/static/ {
        proxy_pass http://127.0.0.1:$PORT;
        proxy_set_header Host \$host;
        add_header Cache-Control "public, max-age=31536000, immutable";
    }

    location / {
        proxy_pass http://127.0.0.1:$PORT;
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
NGINX
    ok "site config written"
fi
[ -L "/etc/nginx/sites-enabled/$DOMAIN" ] || ln -s "$SITE" "/etc/nginx/sites-enabled/$DOMAIN"
nginx -t -q || die "Nginx config test failed (see above). Nothing was reloaded."
systemctl reload nginx
ok "nginx reloaded"

if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
    if ufw status | grep -q "Nginx Full"; then ok "firewall already allows web traffic"
    else ufw allow 'Nginx Full' >/dev/null; ok "firewall opened for HTTP/HTTPS"; fi
fi

# ---------------------------------------------------------------- https
step "HTTPS"
if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    ok "certificate already exists (renews automatically)"
else
    if [ -n "$EMAIL" ]; then mail_opt=(-m "$EMAIL"); else mail_opt=(--register-unsafely-without-email); fi
    if certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos --redirect "${mail_opt[@]}" >/dev/null 2>&1; then
        ok "certificate issued; http now redirects to https"
    else
        warn "Couldn't get a certificate yet. Make sure $DOMAIN has a DNS A record pointing to this"
        warn "server's IP, then re-run this script. The site works over http in the meantime."
    fi
fi

proto=http; [ -d "/etc/letsencrypt/live/$DOMAIN" ] && proto=https
printf '\n\033[1;32mDone.\033[0m %s://%s is serving commit %s\n' "$proto" "$DOMAIN" "$COMMIT"
printf 'Logs: journalctl -u %s -f    Redeploy: run this script again\n' "$SERVICE"
