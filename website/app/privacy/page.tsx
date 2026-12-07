import type { Metadata } from "next";
import Link from "next/link";
import styles from "./privacy.module.css";

export const metadata: Metadata = {
  title: "Privacy policy · keepworking",
  description: "keepworking collects no data. Here's exactly what the app does and doesn't do.",
};

export default function Privacy() {
  return (
    <main className={styles.page}>
      <article className={styles.doc}>
        <Link href="/" className={styles.back}>
          ← keepworking
        </Link>
        <h1>Privacy policy</h1>
        <p className={styles.date}>Last updated: December 7, 2026</p>

        <p>
          keepworking is a small app for Windows, macOS and Linux that keeps your laptop running
          with the lid closed. It collects no personal data. This page explains exactly what it
          does.
        </p>

        <h2>What the app collects</h2>
        <p>
          Nothing. keepworking has no accounts, analytics, telemetry, advertising or crash
          reporting, and it never connects to the internet.
        </p>

        <h2>What the app stores on your computer</h2>
        <p>
          To put your settings back when you turn it off, keepworking saves a small file on your
          own computer with whether the switch is on and your original lid-close setting. On
          Windows, it also adds a &ldquo;start with Windows&rdquo; entry if you leave that option
          on. This information never leaves your computer. Uninstalling on Windows removes the file; on
          macOS and Linux you can delete it yourself.
        </p>

        <h2>What the app changes</h2>
        <p>
          When the switch is on, keepworking changes your power settings so that closing the lid
          doesn&rsquo;t put your computer to sleep. Turning it off or quitting puts your original
          setting back.
        </p>

        <h2>This website</h2>
        <p>
          This website doesn&rsquo;t use cookies or analytics. Like any web server, ours may keep
          standard access logs (such as IP address, browser and the page requested) for a short
          time to keep the site running and secure. These logs aren&rsquo;t used to identify you
          or shared with anyone.
        </p>

        <h2>Downloads and app stores</h2>
        <p>
          If you install keepworking from the Microsoft Store, GitHub or another store, that
          service handles the download under its own privacy policy. We don&rsquo;t receive any
          personal information about you from them beyond anonymous totals such as download
          counts.
        </p>

        <h2>Children</h2>
        <p>keepworking doesn&rsquo;t collect information from anyone, including children.</p>

        <h2>Changes</h2>
        <p>
          If this policy changes, the new version will be posted on this page with a new date. If a
          future version of the app collects any data, this page will say so before that version
          is released.
        </p>

        <h2>Contact</h2>
        <p>
          Questions? Open an issue at{" "}
          <a href="https://github.com/Mubeen-jawed/keepworking/issues">
            github.com/Mubeen-jawed/keepworking
          </a>
          .
        </p>
      </article>
    </main>
  );
}
