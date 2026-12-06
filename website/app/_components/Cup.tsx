import styles from "./Cup.module.css";

/** The keepworking cup: same shape as the tray icon, with steam that drifts while "on". */
export function Cup({ size = 28, steaming = true, className }: { size?: number; steaming?: boolean; className?: string }) {
  return (
    <svg
      className={`${styles.cup} ${className ?? ""}`}
      width={size}
      height={size}
      viewBox="0 0 16 16"
      fill="none"
      stroke="currentColor"
      strokeWidth={1.35}
      strokeLinecap="round"
      strokeLinejoin="round"
      aria-hidden="true"
    >
      <path d="M2.2 6.8H11.4C11.4 11.2 9.6 13.4 6.8 13.4C4 13.4 2.2 11.2 2.2 6.8Z" fill="currentColor" />
      <path d="M12.06 7.63A2.1 1.8 0 0 1 11.52 11.19" />
      {steaming && (
        <g className={styles.steam}>
          <path d="M4.3 5C3.4 4 5.2 2.6 4.3 1.4" />
          <path d="M6.8 5C5.9 4 7.7 2.6 6.8 1.4" />
          <path d="M9.3 5C8.4 4 10.2 2.6 9.3 1.4" />
        </g>
      )}
    </svg>
  );
}
