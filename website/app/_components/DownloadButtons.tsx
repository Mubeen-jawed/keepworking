"use client";

import { useEffect, useState, useSyncExternalStore } from "react";
import { siApple, siLinux } from "simple-icons";
import { downloads, type Download, type Platform } from "../downloads";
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

function useCopy() {
  const [copied, setCopied] = useState(false);
  useEffect(() => {
    if (!copied) return;
    const t = setTimeout(() => setCopied(false), 2200);
    return () => clearTimeout(t);
  }, [copied]);
  const copy = async (text: string) => {
    try {
      await navigator.clipboard.writeText(text);
      setCopied(true);
    } catch {
      setCopied(false); // the command stays on screen to copy by hand
    }
  };
  return { copied, copy };
}

function CommandLine({ command, copied, onCopy }: { command: string; copied: boolean; onCopy: () => void }) {
  return (
    <div className={styles.command}>
      <code className={styles.code}>{command}</code>
      <button type="button" className={styles.copy} onClick={onCopy}>
        {copied ? "Copied" : "Copy"}
      </button>
    </div>
  );
}

export function DownloadButtons() {
  const detected = useDetectedPlatform();
  const [chosen, setChosen] = useState<Platform | null>(null);
  const { copied, copy } = useCopy();
  const shown: Download | undefined = downloads.find((d) => d.platform === (chosen ?? detected));

  return (
    <div className={styles.wrap}>
      <ul className={styles.buttons} aria-label="Download keepworking">
        {downloads.map((d) => {
          const available = d.href !== null || Boolean(d.command);
          const primary = d.platform === detected && available;
          const content = (
            <>
              <span className={styles.icon}>
                <PlatformIcon platform={d.platform} />
              </span>
              <span className={styles.text}>
                <span className={styles.small}>
                  {d.storeUrl ? (d.storeName ?? "Get it for") : d.href ? "Download for" : d.command ? (copied && shown === d ? "Copied for" : "Install on") : "Coming soon"}
                </span>
                <span className={styles.name}>{d.name}</span>
              </span>
            </>
          );
          let control;
          if (d.storeUrl) {
            control = (
              <a
                className={`${styles.button} ${primary ? styles.primary : ""}`}
                href={d.storeUrl}
                target="_blank"
                rel="noopener"
                aria-label={`Get keepworking for ${d.name} from the ${d.storeName ?? "store"}`}
              >
                {content}
              </a>
            );
          } else if (d.href) {
            control = (
              <a
                className={`${styles.button} ${primary ? styles.primary : ""}`}
                href={d.href}
                download={d.fileName}
                aria-label={`Download keepworking for ${d.name}`}
              >
                {content}
              </a>
            );
          } else if (d.command) {
            const command = d.command;
            control = (
              <button
                type="button"
                className={`${styles.button} ${primary ? styles.primary : ""}`}
                onClick={() => {
                  setChosen(d.platform);
                  void copy(command);
                }}
                aria-label={`Copy the keepworking install command for ${d.name}`}
              >
                {content}
              </button>
            );
          } else {
            control = (
              <span className={`${styles.button} ${styles.soon}`} aria-disabled="true" aria-label={`keepworking for ${d.name}: coming soon`}>
                {content}
              </span>
            );
          }
          return <li key={d.platform}>{control}</li>;
        })}
      </ul>
      <div className={styles.hint} aria-live="polite">
        {shown ? (
          <>
            <p>
              <strong>{shown.name}:</strong> {shown.storeUrl ? (shown.storeHint ?? shown.hint) : shown.hint}
              {shown.storeUrl && shown.href && (
                <>
                  {" "}
                  <a className={styles.alt} href={shown.href} download={shown.fileName}>
                    Or download the installer
                  </a>
                </>
              )}
            </p>
            {shown.command && (
              <CommandLine command={shown.command} copied={copied} onCopy={() => void copy(shown.command!)} />
            )}
          </>
        ) : (
          <p>Open this page on your laptop to download. Windows, macOS and Linux.</p>
        )}
      </div>
    </div>
  );
}
