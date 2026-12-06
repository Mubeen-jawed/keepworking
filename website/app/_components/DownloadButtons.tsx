"use client";

import { useSyncExternalStore } from "react";
import { siApple, siLinux } from "simple-icons";
import { downloads, type Platform } from "../downloads";
import styles from "./DownloadButtons.module.css";

function detectPlatform(): Platform | null {
  const nav = navigator as Navigator & { userAgentData?: { platform?: string } };
  const ua = `${nav.userAgentData?.platform ?? ""} ${navigator.platform} ${navigator.userAgent}`;
  if (/android|iphone|ipad|ipod/i.test(ua)) return null; // phones: no laptop to keep awake
  if (/mac/i.test(ua)) return "macos";
  if (/win/i.test(ua)) return "windows";
  if (/linux|x11|cros/i.test(ua)) return "linux";
  return null;
}

const noop = () => () => {};

function useDetectedPlatform() {
  return useSyncExternalStore(noop, detectPlatform, () => null);
}

function PlatformIcon({ platform }: { platform: Platform }) {
  if (platform === "windows") {
    return (
      <svg viewBox="0 0 24 24" aria-hidden="true">
        <path d="M2 2h9.5v9.5H2zM12.5 2H22v9.5h-9.5zM2 12.5h9.5V22H2zM12.5 12.5H22V22h-9.5z" />
      </svg>
    );
  }
  const icon = platform === "macos" ? siApple : siLinux;
  return (
    <svg viewBox="0 0 24 24" aria-hidden="true">
      <path d={icon.path} />
    </svg>
  );
}

export function DownloadButtons() {
  const detected = useDetectedPlatform();
  const detectedDownload = downloads.find((d) => d.platform === detected);

  return (
    <div className={styles.wrap}>
      <ul className={styles.buttons} aria-label="Download keepworking">
        {downloads.map((d) => {
          const primary = d.platform === detected && d.href !== null;
          const content = (
            <>
              <span className={styles.icon}>
                <PlatformIcon platform={d.platform} />
              </span>
              <span className={styles.text}>
                <span className={styles.small}>{d.href ? "Download for" : "Coming soon"}</span>
                <span className={styles.name}>{d.name}</span>
              </span>
            </>
          );
          return (
            <li key={d.platform}>
              {d.href ? (
                <a
                  className={`${styles.button} ${primary ? styles.primary : ""}`}
                  href={d.href}
                  download={d.fileName}
                  aria-label={`Download keepworking for ${d.name}`}
                >
                  {content}
                </a>
              ) : (
                <span className={`${styles.button} ${styles.soon}`} aria-disabled="true" aria-label={`keepworking for ${d.name}: coming soon`}>
                  {content}
                </span>
              )}
            </li>
          );
        })}
      </ul>
      <p className={styles.hint} aria-live="polite">
        {detectedDownload ? (
          <>
            <strong>{detectedDownload.name}:</strong> {detectedDownload.hint}
          </>
        ) : (
          "Open this page on your laptop to download. Windows 10 & 11 · Linux with systemd."
        )}
      </p>
    </div>
  );
}
