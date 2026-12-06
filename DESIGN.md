---
name: keepworking
description: Close the lid. Your agent keeps working. A late-night desk, drawn by hand.
colors:
  matcha: "#c3c49a"
  matcha-deep: "#b0b283"
  moss: "#22261a"
  moss-soft: "#40452d"
  clay: "#a8481f"
  clay-deep: "#873716"
  on-clay: "#fff3e6"
  paper: "#efe8d4"
  tape: "rgb(233 214 160 / 0.82)"
  night: "#2a2b21"
  lamp-glow: "#f2c879"
typography:
  display:
    fontFamily: "Young Serif, Iowan Old Style, Georgia, serif"
    fontSize: "clamp(2.6rem, 5vw, 4.9rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  title:
    fontFamily: "Young Serif, Iowan Old Style, Georgia, serif"
    fontSize: "1.22rem"
    fontWeight: 400
    lineHeight: 1.1
  body-lead:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "clamp(1.06rem, 1.25vw, 1.2rem)"
    fontWeight: 400
    lineHeight: 1.55
  body:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 400
    lineHeight: 1.5
  label:
    fontFamily: "Bricolage Grotesque, system-ui, sans-serif"
    fontSize: "0.78rem"
    fontWeight: 400
    lineHeight: 1.1
  mono:
    fontFamily: "JetBrains Mono, ui-monospace, monospace"
    fontSize: "clamp(0.62rem, 0.95vw, 0.8rem)"
    fontWeight: 400
    lineHeight: 1.55
rounded:
  card-sm: "10px 8px 11px 9px"
  frame: "16px 12px 15px 13px"
  button: "18px 14px 17px 13px"
  sheet: "26px 20px 28px 22px / 22px 26px 20px 28px"
spacing:
  xs: "0.5rem"
  sm: "0.75rem"
  md: "1rem"
  lg: "clamp(1.5rem, 2.4vw, 2.1rem)"
  xl: "clamp(2.5rem, 5vw, 5.5rem)"
  gutter: "clamp(1.25rem, 4.5vw, 4.5rem)"
components:
  button-primary:
    backgroundColor: "{colors.clay}"
    textColor: "{colors.on-clay}"
    typography: "{typography.title}"
    rounded: "{rounded.button}"
    padding: "0.75rem 1rem 0.8rem"
    height: "4rem"
  button-paper:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.moss}"
    typography: "{typography.title}"
    rounded: "{rounded.button}"
    padding: "0.75rem 1rem 0.8rem"
    height: "4rem"
  button-soon:
    textColor: "{colors.moss-soft}"
    typography: "{typography.title}"
    rounded: "{rounded.button}"
    padding: "0.75rem 1rem 0.8rem"
    height: "4rem"
  sheet:
    backgroundColor: "{colors.paper}"
    rounded: "{rounded.sheet}"
    padding: "clamp(0.7rem, 1.2vw, 1rem)"
  sheet-frame:
    backgroundColor: "{colors.night}"
    rounded: "{rounded.frame}"
  terminal-card:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.moss}"
    typography: "{typography.mono}"
    rounded: "{rounded.card-sm}"
    padding: "0.7rem 0.85rem 0.75rem"
---

# Design System: keepworking

## Overview

**Creative North Star: "The Late-Night Desk"**

The whole surface is one quiet desk after midnight: a matcha-green wall washed by warm lamp light, a tabletop band along the bottom, a taped sheet of tea-paper, and a cup that keeps steaming. Everything is drawn by hand and slightly off true. Corners are irregular, strokes wobble, the paper sheet tilts, and a film grain sits over the entire page. Nothing is glossy, nothing is a device mockup, and nothing glows that does not have a light source in the scene.

Density is low and calm. One display headline, one paragraph, one row of buttons, one picture. Color is almost entirely earthy neutrals (matcha, moss, paper); a single burnt clay carries the one action and the one hand-drawn emphasis mark. Type pairs a soft, rounded old-style serif for voice with a warm grotesque for reading, and keeps monospace strictly for real terminal output.

Motion is slow and ambient: steam drifts, a seam of light breathes, an underline draws itself once. All of it stops under reduced motion.

**Key Characteristics:**
- Muted matcha ground, moss-black ink, clay as the single accent.
- Irregular, asymmetric corner radii on every container; nothing is perfectly round-rectangled.
- Hand-drawn SVG strokes (underline, desk edge, tape, wobble-filtered illustration) with round caps.
- Fixed film grain over everything (multiply, 0.32 opacity).
- Soft, diffuse, downward shadows that read as objects resting on a desk.
- Slow, looping, source-motivated motion; reduced-motion respected everywhere.

## Colors

An earthy, low-saturation tea-house palette with one fired-clay accent.

### Primary
- **Fired Clay** (clay): the one primary action (the detected-OS download button), the hand-drawn underline under the headline's key phrase, the terminal prompt, text selection, and the focus ring. It never fills large areas.
- **Kiln Shadow** (clay-deep): the border of the clay button; the darker edge of the same material.
- **Steamed Milk** (on-clay): text on clay surfaces and selection text.

### Secondary
- **Lamp Glow** (lamp-glow): warm light only. The radial lamp wash on the wall (at 0.42 fading to 0.14 alpha) and the light leaking from a closed laptop's seam in illustration.

### Neutral
- **Matcha Wall** (matcha): page ground, scrollbar track, browser theme color.
- **Tabletop** (matcha-deep): the desk band along the bottom of the page.
- **Moss Ink** (moss): headlines, primary text, button borders, the logo cup.
- **Soft Moss** (moss-soft): body lede, hints, captions, the scrollbar thumb, disabled-button text.
- **Tea Paper** (paper): the taped video sheet, secondary buttons, the terminal card, illustrated objects that are lit.
- **Washi** (tape): translucent tape strips holding paper to the wall.
- **Night Window** (night): the inside of the video frame; the room after dark.

### Named Rules
**The One Clay Rule.** Clay marks exactly one action and one emphasis per view. A second clay button or a clay background panel breaks the desk.

**The Motivated Light Rule.** Warm glow exists only where something in the scene emits it: the lamp, a laptop seam, an LED. No free-floating gradient blobs.

## Typography

**Display Font:** Young Serif (with Iowan Old Style, Georgia, serif)
**Body Font:** Bricolage Grotesque, optical-size axis enabled (with system-ui, sans-serif)
**Label/Mono Font:** JetBrains Mono (with ui-monospace, monospace)

**Character:** A soft, ink-heavy serif speaks in a calm late-night voice; the grotesque underneath is warm and slightly quirky, never clinical. Young Serif ships at a single weight (400) and gets its presence from size, not boldness.

### Hierarchy
- **Display** (400, clamp(2.6rem, 5vw, 4.9rem), 1.04, -0.02em, balanced wrap): the hero headline only, set in short deliberate lines.
- **Title** (400, 1.22rem, 1.1): Young Serif at small scale for platform names in buttons; the same face at 1.4rem for the wordmark and clamp(0.95rem, 1.2vw, 1.1rem) with 0.01em tracking for sheet captions.
- **Body Lead** (400, clamp(1.06rem, 1.25vw, 1.2rem), 1.55): the hero paragraph in Soft Moss, max 34em.
- **Body** (400, 1rem, 1.5): default text; hints at 0.92rem with the platform name in 600 Moss Ink.
- **Label** (400, 0.78rem, 1.1): the small line above a platform name inside a button ("Download for", "Coming soon"). Sentence case, no tracking, no uppercase.
- **Mono** (400, clamp(0.62rem, 0.95vw, 0.8rem), 1.55): real terminal lines inside the terminal card only.

### Named Rules
**The Real Terminal Rule.** Monospace appears only for text a terminal would actually print. It is never used for labels, captions, or decoration.

**The Weight-Free Display Rule.** Display and title type stay at 400. Hierarchy comes from size and the serif/grotesque switch, not from bold.

## Layout

The page is a full-viewport column: header, hero, desk band. The side gutter is fluid (clamp(1.25rem, 4.5vw, 4.5rem)) and the desk band breaks out of it to run edge to edge. The hero is a two-column grid (copy 0.95fr, picture 1.15fr) capped at 1480px, vertically centered, with a fluid column gap (spacing xl). The copy column stacks with a fluid gap (spacing lg) and caps at 36rem.

Responsive behavior: between 861px and 1100px the columns flip weight (copy 1.15fr, picture 1fr) and button padding tightens to 0.5rem gaps. At 860px and below the hero becomes a single column with a 3rem gap, top-aligned; the lamp glow moves down behind the picture and the desk band shrinks to 72px. At 520px and below, download buttons stack one per row. Download buttons always share a three-column equal grid with 0.75rem gaps above that breakpoint.

## Elevation & Depth

Depth is physical and soft: objects rest on a desk under one warm lamp. Shadows are tinted with Moss Ink, offset downward, heavily blurred, and often given negative spread so they pool under the object rather than outline it. Layering is reinforced by tilt (paper at 1.4deg, terminal card at -2.2deg, tape at -7deg and 5deg) and by translucent tape crossing the paper's edge. The film grain sits above everything at z-index 50.

### Shadow Vocabulary
- **Resting button** (`box-shadow: 0 1px 0 rgb(34 38 26 / 0.25), 0 10px 20px -14px rgb(34 38 26 / 0.55)`): a thin lip plus a pooled contact shadow.
- **Lifted button** (`box-shadow: 0 2px 0 rgb(34 38 26 / 0.25), 0 16px 26px -14px rgb(34 38 26 / 0.6)`): hover, paired with a small lift and counter-tilt.
- **Pressed button** (`box-shadow: 0 0 0 rgb(34 38 26 / 0.25), 0 6px 12px -10px rgb(34 38 26 / 0.55)`): active.
- **Paper sheet** (`filter: drop-shadow(0 26px 30px rgb(34 38 26 / 0.32)) drop-shadow(0 2px 1px rgb(34 38 26 / 0.12))`): a large sheet lying slightly off the wall.
- **Tape** (`filter: drop-shadow(0 2px 2px rgb(34 38 26 / 0.14))`).
- **Card on dark** (`box-shadow: 0 14px 24px -16px rgb(0 0 0 / 0.7)`): small paper cards inside the night frame.

### Named Rules
**The Desk Shadow Rule.** Every shadow is soft, downward, and moss-tinted, as if cast by a lamp above. No crisp offset blocks, no colored glows as elevation.

## Shapes

Corners are rounded but never equal: each container carries four slightly different radii (button 18/14/17/13px, frame 16/12/15/13px, card 10/8/11/9px, sheet with independent horizontal and vertical radii). The paper sheet's edge is further roughened with an SVG turbulence displacement filter (scale 6). Strokes are drawn, not ruled: round line caps everywhere, a single wobbly clay underline, a gently curving desk edge, torn-ended tape. Illustration groups pass through a wobble filter (scale 3.2) so straight geometry looks inked. Borders, where present, are 1.5px Moss Ink; dashed borders mean unavailable.

## Components

### Buttons
Tactile paper tags you could pick up off the desk.
- **Shape:** irregular soft corners (18px 14px 17px 13px), 1.5px Moss Ink border, min-height 4rem, padding 0.75rem 1rem 0.8rem. Content is a 1.35rem platform glyph (filled SVG, currentColor) beside a two-line stack: Label line over a Title-face platform name.
- **Primary (clay):** Fired Clay fill, Kiln Shadow border, Steamed Milk text. Assigned to the visitor's detected platform only.
- **Paper (default):** Tea Paper fill, Moss Ink text and border.
- **Hover / Focus:** lift 2px with a -0.6deg counter-tilt and the Lifted shadow over 400ms cubic-bezier(0.16, 1, 0.3, 1); active returns flat with the Pressed shadow. Focus uses the global ring: 2.5px clay outline, 3px offset, 10px radius. Reduced motion removes the transition and the hover transform.
- **Unavailable:** dashed border at 45% Moss Ink, Tea Paper at 45% alpha, Soft Moss text, no shadow, not-allowed cursor, rendered as a non-link with aria-disabled.

### Taped Sheet (signature)
The picture slot: a Tea Paper sheet tilted 1.4deg, its edge roughened by the paper filter, held by two Washi tape strips (104x30px, torn ends) at the top corners. Inside sits a 16:10 Night Window frame with its own irregular corners, then a centered Young Serif caption in Soft Moss beneath. Holds a looping muted video, or an illustrated night scene until one exists.

### Terminal Card
A small Tea Paper card (94% alpha) with irregular 10/8/11/9px corners, tilted -2.2deg, set in Mono with a clay prompt, Soft Moss progress line, and a blinking block caret (1.1s, stepped).

### Navigation
A single wordmark link top-left: the Cup mark (30px, filled moss cup with three steam strokes) beside "keepworking" in Young Serif at 1.4rem, lowercase, no underline. No other nav.

### Cup Mark (signature)
The brand glyph: a filled cup with an open handle stroke (1.35 stroke width, round caps) and three steam strokes that rise and fade on a staggered 3.4s loop (ease cubic-bezier(0.16, 1, 0.3, 1)). Steam means "on". Static at 85% opacity under reduced motion.

### Hand-drawn Underline
One clay stroke (4.2 width, round caps) under the key phrase of the display headline, drawn once on load over 1.1s after a 0.35s delay. Shown fully drawn under reduced motion.

## Do's and Don'ts

### Do:
- **Do** give every container four unequal corner radii, using the rounded scale (button, frame, card-sm, sheet).
- **Do** keep clay to one action and one emphasis mark per view (The One Clay Rule).
- **Do** use soft, downward, moss-tinted shadows with negative spread (The Desk Shadow Rule).
- **Do** keep the film grain overlay on every page (fixed, multiply, 0.32 opacity).
- **Do** draw strokes as SVG paths with round caps, and pass illustration through the wobble filter.
- **Do** loop ambient motion slowly with cubic-bezier(0.16, 1, 0.3, 1) or ease-in-out, and disable it under prefers-reduced-motion.
- **Do** mark unavailable actions with a dashed border and honest "Coming soon" text rather than hiding them.

### Don't:
- **Don't** use monospace for anything but real terminal output (The Real Terminal Rule).
- **Don't** add glows or gradients without a light source in the scene (The Motivated Light Rule).
- **Don't** bold Young Serif or set display type above weight 400.
- **Don't** use crisp, unblurred offset shadows or perfectly uniform corner radii.
- **Don't** place device mockups or glossy screenshots; product imagery lives on the taped sheet, drawn or filmed.
