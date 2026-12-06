import type { Metadata, Viewport } from "next";
import { Bricolage_Grotesque, JetBrains_Mono, Young_Serif } from "next/font/google";
import "./globals.css";

const display = Young_Serif({
  weight: "400",
  subsets: ["latin"],
  variable: "--font-young-serif",
});

const text = Bricolage_Grotesque({
  subsets: ["latin"],
  axes: ["opsz"],
  variable: "--font-bricolage",
});

const mono = JetBrains_Mono({
  subsets: ["latin"],
  variable: "--font-jetbrains",
});

export const metadata: Metadata = {
  title: "keepworking: close the lid, your agent keeps working",
  description:
    "A tiny menu bar and tray switch that keeps your laptop awake with the lid closed, so Claude Code, Codex and other AI agents finish the job. For Windows, macOS and Linux.",
};

export const viewport: Viewport = {
  themeColor: "#c3c49a",
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${display.variable} ${text.variable} ${mono.variable}`}>
      <body>{children}</body>
    </html>
  );
}
