// PM2 process for the keepworking site. release.sh starts or reloads it.
// The app only listens on localhost; Nginx serves keepworking.revenuelyft.com in front of it.
const APP_DIR = process.env.APP_DIR || "/var/www/keepworking";
const PORT = process.env.PORT || "7006";

module.exports = {
  apps: [
    {
      name: "keepworking",
      // `current` is a symlink to the latest release, so a reload picks up new code.
      cwd: `${APP_DIR}/current`,
      script: "node_modules/next/dist/bin/next",
      args: `start -p ${PORT} -H 127.0.0.1`,
      env: { NODE_ENV: "production", PORT },
      instances: 1,
      autorestart: true,
      max_memory_restart: "400M",
      time: true,
    },
  ],
};
