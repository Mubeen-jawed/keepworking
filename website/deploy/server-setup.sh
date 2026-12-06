#!/usr/bin/env bash
# One-time VPS setup for keepworking.revenuelyft.com (Ubuntu / Debian).
# Safe to re-run: it only adds what's missing and never touches other sites.
#
#   sudo bash server-setup.sh <deploy-user> [email-for-letsencrypt]
#
# Installs Nginx, Node.js 22 (if Node < 20.9), PM2 and Certbot; creates /var/www/keepworking;
# adds the Nginx site; gets an HTTPS certificate; and makes PM2 start on boot.
set -euo pipefail

DOMAIN="${DOMAIN:-keepworking.revenuelyft.com}"
PORT="${PORT:-7006}"
APP_DIR="${APP_DIR:-/var/www/keepworking}"
DEPLOY_USER="${1:-${SUDO_USER:-}}"
EMAIL="${2:-}"
HERE="$(cd "$(dirname "$0")" && pwd)"

[ "$(id -u)" -eq 0 ] || { echo "Run with sudo."; exit 1; }
[ -n "$DEPLOY_USER" ] && id "$DEPLOY_USER" >/dev/null 2>&1 || { echo "Usage: sudo bash server-setup.sh <deploy-user> [email]"; exit 1; }
DEPLOY_HOME="$(getent passwd "$DEPLOY_USER" | cut -d: -f6)"

echo "==> Packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq nginx curl ca-certificates certbot python3-certbot-nginx >/dev/null

echo "==> Node.js"
need_node=1
if command -v node >/dev/null 2>&1; then
    # Next.js 16 needs Node 20.9 or newer.
    if node -e 'const [a,b]=process.versions.node.split(".").map(Number); process.exit(a>20||(a===20&&b>=9)?0:1)'; then
        need_node=0
    fi
fi
if [ "$need_node" -eq 1 ]; then
    curl -fsSL https://deb.nodesource.com/setup_22.x | bash - >/dev/null
    apt-get install -y -qq nodejs >/dev/null
fi
echo "    node $(node -v), npm $(npm -v)"

echo "==> PM2"
command -v pm2 >/dev/null 2>&1 || npm install -g pm2 --silent
env PATH="$PATH" pm2 startup systemd -u "$DEPLOY_USER" --hp "$DEPLOY_HOME" >/dev/null

echo "==> App directory $APP_DIR"
mkdir -p "$APP_DIR/releases"
chown -R "$DEPLOY_USER":"$DEPLOY_USER" "$APP_DIR"

if ss -ltn "( sport = :$PORT )" | grep -q ":$PORT"; then
    echo "    Note: something is already listening on port $PORT. If it isn't keepworking, pick another PORT."
fi

echo "==> Nginx site $DOMAIN"
SITE="/etc/nginx/sites-available/$DOMAIN"
if [ ! -f "$SITE" ]; then
    sed -e "s/__DOMAIN__/$DOMAIN/g" -e "s/__PORT__/$PORT/g" "$HERE/keepworking-nginx.conf" > "$SITE"
    ln -sf "$SITE" "/etc/nginx/sites-enabled/$DOMAIN"
else
    echo "    $SITE already exists; leaving it (and its HTTPS settings) as is."
fi
nginx -t
systemctl reload nginx

if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
    ufw allow 'Nginx Full' >/dev/null
fi

echo "==> HTTPS certificate"
if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    echo "    Certificate already exists."
else
    if [ -n "$EMAIL" ]; then mail_opt=(-m "$EMAIL"); else mail_opt=(--register-unsafely-without-email); fi
    if ! certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos --redirect "${mail_opt[@]}"; then
        echo "    Certbot failed. Check that $DOMAIN's DNS A record points to this server, then run:"
        echo "    sudo certbot --nginx -d $DOMAIN --redirect"
    fi
fi

echo
echo "Server ready. Deploy the site from your computer with deploy\\deploy.ps1."
