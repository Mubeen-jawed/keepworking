// Where each download button points. Files in /public/downloads are served from the site itself;
// swap any href for a full URL (e.g. a GitHub release asset) when you host them elsewhere.
// Set href to null to show that platform as "coming soon", or give it a Terminal `command` instead:
// its button then copies the command, and the hint shows it.

export type Platform = "macos" | "windows" | "linux";

export type Download = {
  platform: Platform;
  name: string;
  href: string | null;
  fileName?: string;
  /**
   * A store page (e.g. the Microsoft Store listing). When set, the button opens it instead of
   * downloading `href`, and the hint offers `href` as a direct download for people without the store.
   */
  storeUrl?: string | null;
  storeName?: string;
  /** Hint shown instead of `hint` while `storeUrl` is in use. */
  storeHint?: string;
  /** A Terminal install command, used instead of a file download. */
  command?: string;
  /** Shown under the buttons when this platform is detected. */
  hint: string;
};

export const downloads: Download[] = [
  {
    platform: "windows",
    name: "Windows",
    href: "/downloads/keepworking-setup.exe",
    fileName: "keepworking-setup.exe",
    hint: "Windows 10 & 11 Â· 2 MB installer Â· Just install it and use from task bar at the bottom right",
    // Paste the Microsoft Store link here once the app is live, e.g.
    // "https://apps.microsoft.com/detail/9XXXXXXXXXXX". Until then the button downloads the installer.
    storeUrl: null,
    storeName: "Microsoft Store",
    storeHint: "Windows 10 & 11 Â· free, installs in one click. Then use it from the taskbar at the bottom right.",
  },
  {
    platform: "macos",
    name: "macOS",
    href: null,
    // A Terminal install isn't quarantined, so Gatekeeper doesn't block the unnotarized app.
    // The app is built by .github/workflows/macos.yml; the script is public/install-mac.sh.
    command: "curl -fsSL https://raw.githubusercontent.com/Mubeen-jawed/keepworking/main/website/public/install-mac.sh | bash",
    hint: "macOS 14 or newer. Paste this in Terminal:",
  },
  {
    platform: "linux",
    name: "Linux",
    href: "/downloads/keepworking-linux.tar.gz",
    fileName: "keepworking-linux.tar.gz",
    hint: "Needs systemd, Python 3, GTK 3 and AppIndicator. Unpack it, then run sh install.sh.",
  },
];
