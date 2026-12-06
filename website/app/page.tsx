import Link from "next/link";
import { Cup } from "./_components/Cup";
import { DownloadButtons } from "./_components/DownloadButtons";
import { VideoSlot } from "./_components/VideoSlot";
import styles from "./page.module.css";

// Drop your video in /public/video and set this, e.g. "/video/keepworking.mp4".
const VIDEO_SRC: string | null = null;

export default function Home() {
  return (
    <div className={styles.page}>
      {/* warm lamp light on the wall */}
      <div className={styles.lamp} aria-hidden="true" />

      <header className={styles.header}>
        <Link className={styles.logo} href="/" aria-label="keepworking home">
          <Cup size={30} />
          <span>keepworking</span>
        </Link>
      </header>

      <main className={styles.hero}>
        <div className={styles.copy}>
          <h1 className={styles.title}>
            Close the lid.
            <br />
            Your agent{" "}
            <span className={styles.mark}>
              keeps working.
              <svg
                className={styles.underline}
                viewBox="0 0 300 18"
                preserveAspectRatio="none"
                aria-hidden="true"
              >
                <path
                  pathLength={1}
                  d="M4 12c38-6 74-8 112-6 33 2 54 6 88 4 30-2 58-6 92-4"
                />
              </svg>
            </span>
          </h1>

          <p className={styles.lede}>
            Keep working with claude, codex or any AI agent even when your
            laptop is sleeping.
          </p>

          <DownloadButtons />
        </div>

        <div className={styles.media}>
          <VideoSlot src={VIDEO_SRC} />
        </div>
      </main>
    </div>
  );
}
