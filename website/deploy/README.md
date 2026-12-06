# Deploying keepworking.revenuelyft.com

The site runs on your VPS as a Next.js server on `127.0.0.1:7006` under PM2. Nginx serves the domain over HTTPS in front of it.

## Before the first deploy

1. **DNS:** add an `A` record for `keepworking.revenuelyft.com` pointing to the VPS IP address. Certbot needs it to issue the certificate.
2. **SSH:** make sure `ssh youruser@your-vps` works from this PC. The user needs `sudo` rights.

## First deploy (sets up the server too)

From the `website` folder in PowerShell:

```powershell
.\deploy\deploy.ps1 -Server youruser@your-vps-ip -Setup -Email you@example.com
```

This installs Nginx, Node.js 22 (only if the server has Node older than 20.9), PM2 and Certbot. It adds the Nginx site and gets the HTTPS certificate, then builds and starts the site. It asks for your sudo password once. It leaves your other sites and Nginx configs alone.

## Every deploy after that

```powershell
.\deploy\deploy.ps1 -Server youruser@your-vps-ip
```

Each deploy builds into a new folder under `/var/www/keepworking/releases`. Only if the build succeeds does it switch over and reload PM2. If the new version doesn't respond on port 7006 within 20 seconds, it rolls back to the previous one automatically. The last 3 releases are kept.

## Useful commands on the server

```sh
pm2 status                 # is keepworking running?
pm2 logs keepworking       # app logs
sudo nginx -t && sudo systemctl reload nginx
ls /var/www/keepworking/releases
```

**Manual rollback:** `ln -sfn /var/www/keepworking/releases/<older> /var/www/keepworking/current && pm2 reload keepworking`

## Files

| File | Runs on | Purpose |
| --- | --- | --- |
| `deploy.ps1` | your PC | Packages the site, uploads it over SSH, runs the release |
| `server-setup.sh` | VPS, once | Installs Nginx, Node, PM2, Certbot; adds the site and HTTPS |
| `release.sh` | VPS, each deploy | Builds, switches, reloads, checks health, rolls back on failure |
| `ecosystem.config.cjs` | VPS | PM2 process (port 7006, localhost only) |
| `nginx.conf` | VPS | Nginx site template for the domain |
