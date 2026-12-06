# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Stack

Next.js (user's choice), for the marketing site in `website/`. The desktop apps themselves are native: Swift/AppKit on macOS, C#/.NET 8 WinForms on Windows, Python/GTK on Linux.

## Users

Developers who run AI coding agents (Claude Code, Codex and similar) on their laptops and want those agents to keep working when they close the lid and walk away. The site targets this audience only.

## Product Purpose

keepworking keeps a laptop fully running with the lid closed, so a long agent session, build or script doesn't stop when the laptop goes in a bag. One switch turns it on and off; off means the laptop sleeps normally again.

## Positioning

A tray / menu bar switch built for the "close the lid, let the agent finish" moment, on all three desktop OSes, without changing what the user has to remember: it shows at a glance (a steaming cup) whether the laptop will stay awake.

## Operating Context

- macOS: menu bar cup; toggles `pmset disablesleep` (admin prompt or opt-in sudoers rule); timers.
- Windows: notification-area cup next to Bluetooth; flyout with one switch; sets the power plan's lid close action to "Do nothing" and blocks idle sleep; no admin needed; restores original settings when off.
- Linux: tray cup (AppIndicator); holds a systemd-logind `handle-lid-switch:sleep:idle` block inhibitor; released automatically if the app exits.

## Capabilities and Constraints

- The site is a single hero section: headline, short copy, three download buttons (Windows, macOS, Linux). The right side is reserved for a product video the user will add later.
- Download buttons download the app for that OS directly.
- The in-app name is still "Sleepless" in the current builds; the product name is **keepworking**.

## Brand Commitments

- Name: **keepworking** (lowercase, one word).
- Icon motif: a cup that steams while the laptop is kept awake, and sits on a saucer when it sleeps normally.
- Aesthetic requested by the user: Warm Minimalist + Organic Design + Lo-fi.

## Evidence on Hand

- Windows build: `windows/dist/Sleepless.exe`.
- Linux source package: `linux/`.
- No macOS binary is built yet (needs a Mac). No testimonials, user counts, press or benchmarks exist; do not invent them.
- Product video: to be supplied by the user.

## Product Principles

1. Speak to people running agents, in their words.
2. Be honest about what it does and doesn't do (manual sleep still sleeps, heat in a bag).
3. One obvious action: download for your OS.
