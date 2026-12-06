import styles from "./VideoSlot.module.css";

type Props = {
  /** Path or URL of the product video, e.g. "/video/keepworking.mp4". Leave empty to show the illustrated placeholder. */
  src?: string | null;
  /** Optional still shown before the video loads. */
  poster?: string;
  caption?: string;
};

/**
 * A taped sheet of paper holding the product video.
 * Until a video exists it shows a drawn scene: a closed laptop, still working, and a cup that's still steaming.
 */
export function VideoSlot({ src, poster, caption = "lid closed · 2:47 am · still working" }: Props) {
  return (
    <figure className={styles.sheet}>
      {/* the paper itself, on its own layer so only its edge goes hand-drawn */}
      <svg className={styles.filters} aria-hidden="true" focusable="false">
        <filter id="kw-paper" x="-3%" y="-3%" width="106%" height="106%">
          <feTurbulence type="fractalNoise" baseFrequency="0.022" numOctaves="2" seed="3" />
          <feDisplacementMap in="SourceGraphic" scale="6" />
        </filter>
      </svg>
      <span className={styles.paper} aria-hidden="true" />
      <Tape className={`${styles.tape} ${styles.tapeLeft}`} />
      <Tape className={`${styles.tape} ${styles.tapeRight}`} />

      <div className={styles.frame}>
        {src ? (
          <video className={styles.video} src={src} poster={poster} autoPlay muted loop playsInline controls={false} />
        ) : (
          <Scene />
        )}
      </div>

      <figcaption className={styles.caption}>{caption}</figcaption>
    </figure>
  );
}

/** Washi tape with torn ends, slightly see-through where it crosses the paper's edge. */
function Tape({ className }: { className: string }) {
  return (
    <svg className={className} viewBox="0 0 104 30" aria-hidden="true">
      <path d="M3 1 L101 2 L99 6 L103 10 L98 14 L102 18 L99 23 L102 29 L4 28 L1 24 L5 20 L1 15 L4 11 L0 6 Z" />
    </svg>
  );
}

function Scene() {
  return (
    <div className={styles.scene} role="img" aria-label="Illustration: a closed laptop on a desk at night, still running an agent, next to a steaming cup">
      <svg className={styles.art} viewBox="0 0 640 400" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
        <defs>
          <filter id="kw-wobble" x="-5%" y="-5%" width="110%" height="110%">
            <feTurbulence type="fractalNoise" baseFrequency="0.035" numOctaves="2" seed="7" />
            <feDisplacementMap in="SourceGraphic" scale="3.2" />
          </filter>
          <filter id="kw-glow" x="-20%" y="-200%" width="140%" height="500%">
            <feGaussianBlur stdDeviation="3" />
          </filter>
        </defs>

        {/* window */}
        <g filter="url(#kw-wobble)">
          <rect x="372" y="44" width="200" height="150" rx="14" className={styles.window} />
          <line x1="472" y1="46" x2="472" y2="192" className={styles.mullion} />
          <line x1="374" y1="119" x2="570" y2="119" className={styles.mullion} />
          <circle cx="528" cy="86" r="17" className={styles.moon} />
          <circle cx="410" cy="70" r="1.6" className={styles.star} />
          <circle cx="440" cy="150" r="1.2" className={styles.star} />
          <circle cx="545" cy="160" r="1.4" className={styles.star} />

          {/* plant */}
          <path d="M108 300 C 96 250, 70 236, 58 214" className={styles.stem} />
          <path d="M108 300 C 112 246, 132 224, 150 206" className={styles.stem} />
          <path d="M108 300 C 104 262, 106 236, 104 206" className={styles.stem} />
          <ellipse cx="60" cy="214" rx="16" ry="8" transform="rotate(-35 60 214)" className={styles.leaf} />
          <ellipse cx="148" cy="208" rx="16" ry="8" transform="rotate(30 148 208)" className={styles.leaf} />
          <ellipse cx="104" cy="204" rx="8" ry="15" className={styles.leaf} />
          <path d="M86 300 h44 l-6 38 h-32 z" className={styles.pot} />

          {/* desk */}
          <path d="M0 338 C 160 334, 480 342, 640 336" className={styles.desk} />

          {/* closed laptop, side-on: base, lid, rounded hinge at the back */}
          <rect x="178" y="320" width="252" height="15" rx="4" className={styles.laptopBase} />
          <path d="M186 320 V310 Q186 305 192 305 H418 Q426 305 426 311 V320 Z" className={styles.laptopLid} />
          <path d="M180 333 Q170 327 178 318 Q182 314 188 316" className={styles.hinge} />

          {/* cup */}
          <g transform="translate(468 254) scale(5.2)" className={styles.mug}>
            <path d="M2.2 6.8H11.4C11.4 11.2 9.6 13.4 6.8 13.4C4 13.4 2.2 11.2 2.2 6.8Z" />
            <path d="M12.06 7.63A2.1 1.8 0 0 1 11.52 11.19" fill="none" />
          </g>
        </g>

        {/* steam drifts outside the wobble so it stays soft */}
        <g transform="translate(468 254) scale(5.2)" className={styles.steam}>
          <path d="M4.3 5C3.4 4 5.2 2.6 4.3 1.4" />
          <path d="M6.8 5C5.9 4 7.7 2.6 6.8 1.4" />
          <path d="M9.3 5C8.4 4 10.2 2.6 9.3 1.4" />
        </g>

        {/* it's still on: light leaks from the seam onto the desk */}
        <ellipse cx="306" cy="338" rx="150" ry="9" className={styles.pool} filter="url(#kw-glow)" />
        <line x1="194" y1="320" x2="420" y2="320" className={styles.seam} filter="url(#kw-glow)" />
        <path d="M300 300 C 296 282, 306 268, 300 252" className={styles.thread} />
        <circle cx="412" cy="328" r="2.6" className={styles.led} />
      </svg>

      <div className={styles.terminal} aria-hidden="true">
        <p>
          <span className={styles.prompt}>~/api</span> claude
        </p>
        <p>refactoring auth module…</p>
        <p className={styles.progress}>
          47 / 112 files<span className={styles.caret} />
        </p>
      </div>

      <p className={styles.placeholder}>illustration · video coming soon</p>
    </div>
  );
}
