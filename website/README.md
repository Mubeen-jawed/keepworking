# keepworking website

A single-page hero for keepworking, built with Next.js 16 (App Router, CSS modules).

```sh
npm install
npm run dev      # http://localhost:3000
npm run build && npm start
```

## Add the video

1. Put the file in `public/video/`, e.g. `public/video/keepworking.mp4`. Keep it short, muted and looping; under ~8 MB is ideal.
2. In `app/page.tsx`, set:

   ```ts
   const VIDEO_SRC: string | null = "/video/keepworking.mp4";
   ```

The illustrated placeholder disappears and the video plays muted on loop inside the taped frame (16:10; other ratios are cropped to fill). For a still shown while it loads, pass `poster="/video/poster.jpg"` to `<VideoSlot>`.

## Downloads

Each button's target is set in `app/downloads.ts`:

| Platform | File | Notes |
| --- | --- | --- |
| Windows | `public/downloads/keepworking-setup.exe` | 2 MB per-user installer; no admin, no extra runtime. |
| Linux | `public/downloads/keepworking-linux.tar.gz` | Unpack, then `sh install.sh`. |
| macOS | `public/install-mac.sh` (Terminal command) | The button copies `curl -fsSL https://raw.githubusercontent.com/Mubeen-jawed/keepworking/main/website/public/install-mac.sh \| bash`. The script downloads the app from the `macos-latest` GitHub release, which `.github/workflows/macos.yml` builds. A Terminal download isn't quarantined, so Gatekeeper doesn't block the unnotarized app. |

To host the files elsewhere, for example as GitHub release assets, set each `href` to the full URL.

The page detects the visitor's OS and highlights that button. Phones don't get a highlight, since there's no laptop to keep awake.

## Rebuilding the downloads

From the repo root:

```powershell
# Windows installer (builds the app too, then copies keepworking-setup.exe here)
windows\build.ps1 -Website
```

```sh
# Linux
mkdir -p build/keepworking-linux/icons
cp linux/keepworking.py linux/install.sh linux/README.md build/keepworking-linux/
cp linux/icons/*.svg build/keepworking-linux/icons/
tar -C build -czf website/public/downloads/keepworking-linux.tar.gz keepworking-linux
```
