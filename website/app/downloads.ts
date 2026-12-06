// Where each download button points. Files in /public/downloads are served from the site itself;
// swap any href for a full URL (e.g. a GitHub release asset) when you host them elsewhere.
// Set href to null to show that platform as "coming soon".

export type Platform = "macos" | "windows" | "linux";

export type Download = {
  platform: Platform;
  name: string;
  href: string | null;
  fileName?: string;
  /** Shown under the buttons when this platform is detected. */
  hint: string;
};

export const downloads: Download[] = [
  {
    platform: "windows",
    name: "Windows",
    href: "/downloads/keepworking-setup.exe",
    fileName: "keepworking-setup.exe",
    hint: "Windows 10 & 11 · 2 MB installer · no admin needed. Then click the cup by the clock.",
  },
  {
    platform: "macos",
    name: "macOS",
    href: null, // build on a Mac (`make build`), zip Sleepless.app, then point this at e.g. "/downloads/keepworking-macos.zip"
    hint: "The Mac build isn't out yet. Windows and Linux are ready now.",
  },
  {
    platform: "linux",
    name: "Linux",
    href: "/downloads/keepworking-linux.tar.gz",
    fileName: "keepworking-linux.tar.gz",
    hint: "Needs systemd, Python 3, GTK 3 and AppIndicator. Unpack it, then run sh install.sh.",
  },
];
