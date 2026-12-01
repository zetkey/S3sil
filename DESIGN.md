---
name: S3Sil
description: A native macOS filing cabinet for object storage and file-transfer protocols.
colors:
  accent-blue: "light-dark(#007AFF, #0A84FF)"
  accent-indigo: "light-dark(#5856D6, #5E5CE6)"
  accent-purple: "light-dark(#AF52DE, #BF5AF2)"
  accent-pink: "light-dark(#FF2D55, #FF375F)"
  accent-red: "light-dark(#FF3B30, #FF453A)"
  accent-orange: "light-dark(#FF9500, #FF9F0A)"
  accent-yellow: "light-dark(#FFCC00, #FFD60A)"
  accent-green: "light-dark(#28CD41, #32D74B)"
  accent-mint: "light-dark(#00C7BE, #66D4CF)"
  accent-teal: "light-dark(#30B0C7, #40CBE0)"
  accent-cyan: "light-dark(#32ADE6, #64D2FF)"
  accent-gray: "light-dark(#8E8E93, #98989D)"
  provider-aws: "light-dark(#FF9500, #FF9F0A)"
  provider-r2: "light-dark(#5856D6, #5E5CE6)"
  provider-hitachi: "light-dark(#FF3B30, #FF453A)"
  provider-minio: "light-dark(#FF2D55, #FF375F)"
  provider-generic: "light-dark(#30B0C7, #40CBE0)"
  provider-webdav: "light-dark(#007AFF, #0A84FF)"
  provider-ftp: "light-dark(#FFCC00, #FFD60A)"
  provider-sftp: "light-dark(#28CD41, #32D74B)"
  state-danger: "light-dark(#FF3B30, #FF453A)"
  state-warning: "light-dark(#FF9500, #FF9F0A)"
  state-success: "light-dark(#28CD41, #32D74B)"
  surface-window: "light-dark(#ECECEC, #1E1E1E)"
  surface-field: "light-dark(rgba(255,255,255,0.70), rgba(28,28,30,0.70))"
  text-label: "light-dark(rgba(0,0,0,0.85), rgba(255,255,255,0.85))"
  text-secondary: "light-dark(rgba(0,0,0,0.50), rgba(255,255,255,0.55))"
  border-hairline: "light-dark(rgba(0,0,0,0.10), rgba(255,255,255,0.10))"
typography:
  display:
    fontFamily: "SF Pro Display, -apple-system, system-ui"
    fontSize: "26pt"
    fontWeight: 700
    lineHeight: 1.2
  title:
    fontFamily: "SF Pro Text, -apple-system, system-ui"
    fontSize: "22pt"
    fontWeight: 600
    lineHeight: 1.25
  headline:
    fontFamily: "SF Pro Text, -apple-system, system-ui"
    fontSize: "13pt"
    fontWeight: 600
    lineHeight: 1.3
  body:
    fontFamily: "SF Pro Text, -apple-system, system-ui"
    fontSize: "13pt"
    fontWeight: 400
    lineHeight: 1.4
  callout:
    fontFamily: "SF Pro Text, -apple-system, system-ui"
    fontSize: "12pt"
    fontWeight: 400
    lineHeight: 1.4
  caption:
    fontFamily: "SF Pro Text, -apple-system, system-ui"
    fontSize: "11pt"
    fontWeight: 400
    lineHeight: 1.3
  mono:
    fontFamily: "SF Mono, ui-monospace, SFMono-Regular"
    fontSize: "13pt"
    fontWeight: 400
    lineHeight: 1.4
rounded:
  sm: "7px"
  md: "10px"
  lg: "12px"
  xl: "14px"
  badge: "6px"
  full: "999px"
spacing:
  2xs: "2px"
  xs: "4px"
  sm: "8px"
  md: "12px"
  lg: "16px"
  xl: "24px"
  2xl: "36px"
components:
  button-primary:
    backgroundColor: "{colors.accent-blue}"
    textColor: "#FFFFFF"
    rounded: "{rounded.sm}"
    padding: "6px 14px"
  button-secondary:
    textColor: "{colors.text-label}"
    rounded: "{rounded.sm}"
    padding: "6px 14px"
  input-field:
    backgroundColor: "{colors.surface-field}"
    textColor: "{colors.text-label}"
    rounded: "{rounded.sm}"
    padding: "7px 9px"
  pill-metadata:
    textColor: "{colors.text-secondary}"
    rounded: "{rounded.full}"
    padding: "6px 10px"
  card-bucket:
    textColor: "{colors.text-label}"
    rounded: "{rounded.lg}"
    padding: "15px"
  badge-provider:
    textColor: "#FFFFFF"
    rounded: "{rounded.badge}"
    size: "22px"
---

# Design System: S3Sil

## Overview

**Creative North Star: "The Filing Cabinet"**

S3Sil behaves like a well-kept filing cabinet that you never actually see. Structure does the work: labeled drawers for connections and buckets, a tabbed working surface for the current folder, a manifest in the status bar, and typed labels on everything that matters. No wood, no texture, no literal drawer fronts — the metaphor lives in hierarchy, naming, and the calm of knowing where a thing belongs. Every screen is a native macOS surface first: `NavigationSplitView`, `List(.sidebar)`, `Table`, `ContentUnavailableView`, system buttons and fields.

Warmth comes from material and restraint, not from decoration. Translucent panels, capsule pills, provider-tinted identity marks, and one quiet accent make the app feel kept rather than engineered, while the work stays dense and desk-scale. The app is an Operate surface: scanning speed, trust in destructive actions, and predictable placement beat expression on every screen.

The anti-reference is a skeuomorphic cabinet and a web admin dashboard in equal measure: no wood grain, no leather, no traffic-light status tiles, no gradients, no card wrapped around a scrollable table. Where state needs color, it lands on the element that owns the state, in the semantic red, orange, or green.

**Key Characteristics:**
- Native chrome and system controls; materials instead of decoration.
- One accent for action and selection; provider tints for identity only.
- Monospaced type wherever the content is data a user could copy.
- Continuous rounded rectangles at 7 / 12 / 14, capsules for labels and chips.
- Motion is a state change, not a performance: 0.15 s ease-in-out, never above 0.25 s.

## Colors

The palette is the macOS system palette bound to fixed roles. Saturation is rationed: the user's accent and provider identities are the only chromatic voices, and the neutrals are semantic AppKit colors rather than chosen hex values.

### Primary
- **Signal Blue** (`#007AFF` light / `#0A84FF` dark): the default accent. Selection fills, focus rings, primary buttons, the drop target, and emphasis glyphs. The user may pin any of the twelve system accents in Settings; "System" follows the macOS accent, so the token name is the contract and the resolved value tracks the OS.

### Secondary
- **Provider chroma** — AWS Ember (`#FF9500`), R2 Indigo (`#5856D6`), Hitachi Brick (`#FF3B30`), MinIO Rose (`#FF2D55`), Custom Lagoon (`#30B0C7`), WebDAV Ocean (`#007AFF`), FTP Amber (`#FFCC00`), SFTP Fern (`#28CD41`): identifies a backend on badges, sidebar rows, and card glyphs. Never carries state.

### Tertiary
- **State colors** — Danger (`#FF3B30`), Warning (`#FF9500`), Success (`#28CD41`): errors, validation, progress outcome, and destructive text.

### Neutral
- **Window Graphite** (`#ECECEC` / `#1E1E1E`): the detail surface, `Color(nsColor: .windowBackgroundColor)`.
- **Field Paper** (`rgba(255,255,255,0.70)` / `rgba(28,28,30,0.70)`): text-field and secret-field fills over `textBackgroundColor`.
- **Label Ink** (`rgba(0,0,0,0.85)` / `rgba(255,255,255,0.85)`): primary text through `.primary`.
- **Secondary Ink** (50% / 55%): captions, metadata, endpoint summaries.
- **Hairline** (10%): borders and separators, usually `.separator` or `Color.primary.opacity(0.08)`.

**The One Accent Rule.** The accent is for action and selection only. If a surface is merely decorative, it stays neutral or material.

**The Identity-Not-State Rule.** Provider tints decorate an identifier — badge, glyph, card accent — and never signal success or failure. State is red, orange, or green, on the element that owns it.

**The Semantic-Color Rule.** Text and surfaces resolve through `.primary`, `.secondary`, `.tertiary`, `.separator`, and `.bar`. Never hardcode a neutral hex.

## Typography

**Display Font:** SF Pro Display (system)
**Body Font:** SF Pro Text (system)
**Label/Mono Font:** SF Mono (system), with `monospacedDigit()` for numbers

**Character:** The system typeface throughout, so the app inherits macOS rendering, locale, and accessibility settings. Personality comes from allocation rather than from a font: data is monospaced and slightly muted; prose is system text and quiet.

### Hierarchy
- **Display** (bold, 26 pt, 1.2): the profile title on the overview screen and empty-state headlines.
- **Title** (semibold, 22 pt; 17 pt on cards and compact headers): container names, bucket card names, sheet identities.
- **Headline** (semibold, 13 pt): section headers inside sheets and error cards, plus sidebar error labels.
- **Body** (regular, 13 pt): row names, form values, paragraph text.
- **Callout** (regular, 12 pt): secondary descriptions, sidebar summaries, empty-state copy.
- **Caption** (regular, 11 pt / 10 pt for `.caption2`): metadata pills, endpoint summaries, status bar, footer counts.
- **Mono** (regular, 13 pt body / 11 pt caption / 10 pt caption2): bucket names, object keys, endpoints, addresses, port numbers, and sizes.

**The Monospace-Is-Data Rule.** Anything a user might copy or compare character by character — keys, bucket names, endpoints, paths, ETags, ports — is monospaced. Labels and prose never are.

**The System-Style Rule.** Hierarchy steps through SwiftUI text styles (`.largeTitle`, `.title2`, `.title3`, `.headline`, `.body`, `.callout`, `.caption`, `.caption2`). Arbitrary point sizes are reserved for symbol and badge geometry, not for text.

## Layout

A three-zone desktop window: sidebar, working surface, optional inspector.

- Window: minimum 940 × 580, default 1240 × 820; resizable, with the sidebar and inspector collapsible.
- Sidebar: 230–360 pt wide, 270 ideal, `List(.sidebar)` with sections (Connections, Buckets) and a pinned footer in the `.bar` material.
- Detail: full-bleed table or scroll view on `.thinMaterial`; content padding 24 pt on the overview screen, 18 pt horizontal on the browser header, 16 pt on the status bar.
- Inspector: 280–420 pt wide, 320 ideal, `regularMaterial`, content padding 16 pt.
- Sheets: fixed widths 400 (new folder), 460 (create bucket), 600 × 700 (connection editor), thrown as tasks, not as a separate window.
- Bucket grid: adaptive columns 240–360 pt with 12 pt gaps; cards padded 15 pt; section spacing 16–22 pt.
- Tables: full-bleed inside the surface (`.inset(alternatesRowBackgrounds: true)`), never wrapped in a rounded card.

Spacing follows a short rhythm: 2/4 pt for micro alignment inside a control, 8/12 pt for control internals and row gaps, 16/24 pt between groups and panels, 36–40 pt for empty states. There are no web breakpoints; the window is the breakpoint, and the split view columns carry the adaptation.

## Elevation & Depth

Depth is layered through material, not through shadow. The window background is the base plane; `.thinMaterial` marks the working surface; `.regularMaterial` raises cards, pills, sheets, and panels; `.bar` marks chrome. Surfaces separate from what is behind them with a hairline border — `Color.primary.opacity(0.08)` at rest, the provider or accent color at 0.6 on hover.

Shadows do two jobs and nothing else. Bucket cards carry a soft grounding shadow that seats them on the surface — small blur, small offset, never a glow. Layers that float above the window (toast, transfer panel) carry a stronger lift. Sheets take the system window shadow; fields and inline panels stay flat.

### Shadow Vocabulary
- **Card ground** (`0 2px 6px rgba(0,0,0,0.14)`): seats a bucket card on the grid surface; the 6 pt ceiling matches the project's no-thick-card-shadow rule.
- **Toast lift** (`0 4px 12px rgba(0,0,0,0.15)`): the transient capsule toast.
- **Panel lift** (`0 6px 18px rgba(0,0,0,0.18)`): the transfer queue panel.

**The Material-Not-Ornament Rule.** Reach for a material, then a hairline border, before any shadow. A shadow answers "this floats above the window", never "this is a card".

**The Grounded-Shadow Rule.** A card may rest with a soft grounding shadow up to 6 pt radius. Anything heavier belongs only to surfaces that float above the window. Nested cards are not allowed, and no shadow is ever decoration.

## Shapes

Continuous rounded rectangles, sized by role:

- **7 pt** — text fields, secret fields, compact inline surfaces.
- **10 pt** — small panels and callout blocks.
- **12 pt** — the standard card and error surface; the dominant radius.
- **14 pt** — the transfer panel and toast capsule body.
- **Capsule (999)** — metadata pills, status chips, progress pills, provider chips in the transfer list.
- **Badge squircle** — provider badges use a 26%-of-size corner (≈ 6 pt at 22 pt), larger when the badge is used as an identity mark.

Borders are hairline and single-weight: `.separator` at 50% for pills, `primary.opacity(0.08)` for cards, state color at 25% for error surfaces. No clipping beyond the rounded shape, no double borders, no drop shadows inside a surface.

## Components

### Buttons
- **Shape:** 7 pt continuous rounded rectangle, content inset 6 × 14 pt.
- **Primary:** `.borderedProminent` with the accent tint — Create, Retry, Save, Add Connection in the toolbar; white label.
- **Secondary:** `.bordered` or `.borderless` with the label color — Edit Connection, Cancel, Refresh.
- **Tertiary:** `.borderless` caption-sized actions in the sidebar footer and status bar.
- **Hover / Focus:** native macOS hover and focus rings; no custom highlight. Animations only where a custom hover exists (cards), at 0.15 s ease-in-out.

### Pills (metadata and status)
- **Style:** `.caption` secondary label inside a capsule of `.regularMaterial` with a `.separator` 50% border; padding 6 × 10 pt (5 × 9 pt in compact sheets).
- **State:** status pills inside the transfer list tint their text with the semantic color and set the background to that color at 12%; they never use a filled solid state.

### Cards / Containers
- **Corner Style:** 12 pt continuous.
- **Background:** `.regularMaterial`.
- **Border:** `primary.opacity(0.08)` at rest; provider color at 0.6 on hover.
- **Shadow Strategy:** soft grounding shadow (`0 2px 6px rgba(0,0,0,0.14)`) at rest; see Elevation.
- **Internal Padding:** 15 pt for bucket cards, 18 pt for callouts, 13 pt for inspector detail blocks.

### Inputs / Fields
- **Style:** 7 pt continuous rounded rectangle filled with `textBackgroundColor` at 70%, hairline border at `secondary` 25%.
- **Focus:** the native focus ring; no custom glow.
- **Error / Disabled:** border switches to red at 55%; a caption error line sits under the field; disabled fields drop fill opacity to 35%.
- **Labels:** `.caption.weight(.semibold)` in secondary above every field.

### Navigation
- **Sidebar:** `List(.sidebar)`; rows are a 22 pt provider badge, a medium body name, and a caption endpoint summary; selection uses the native accent fill.
- **Breadcrumbs:** folder segments below the browser header, monospaced caption; the root segment shows the connection name for container-less protocols.
- **Toolbar:** `ToolbarItemGroup(.primaryAction)` with SF Symbols and text labels; menu commands mirror the toolbar, never a second implementation.

### Table (signature)
Full-bleed `Table` with alternating row backgrounds, monospaced name column with a leading folder/file glyph, size and modified columns right-aligned in caption type, an optional storage-class column only for S3. Selection is native; folder rows sort before files; the last row triggers pagination on appearance.

### Transfer panel (signature)
A 14 pt `.regularMaterial` panel with the panel-lift shadow: headline "Transfers", aggregate progress bar, per-item direction glyph (upload blue, download green), caption key, status pill, progress bar, and cancel/reveal actions. Header actions are borderless caption buttons.

### Toast (signature)
A capsule of `.regularMaterial` with a hairline capsule border and the toast-lift shadow; a success glyph plus one `.callout` sentence, revealed for 2.2 s.

### Sheets
Fixed-width stacks with 20 pt padding: a 38–46 pt provider badge or tinted SF Symbol, headline title, caption subtitle, labeled fields, inline error lines, and a right-aligned Cancel / Create pair (default and cancel keyboard shortcuts).

### Drop overlay (signature)
A 12 pt dashed rounded rectangle in the accent color at low opacity, with a folder glyph and a monospaced destination path; appears only while a Finder drag is over the table.

## Do's and Don'ts

### Do:
- **Do** use the accent on selection, focus, primary buttons, and the drop target only.
- **Do** put provider identity in the badge, the row glyph, or the card accent — one tint per provider, never two on the same row.
- **Do** set data in a monospaced style and prose in the system text style.
- **Do** raise a surface with `.regularMaterial` plus a hairline border before considering a shadow.
- **Do** keep motion at 0.15 s ease-in-out for state, 0.2–0.25 s for panel and toast transitions.
- **Do** let system controls draw hover, focus, and selection; only custom surfaces get a custom hover.
- **Do** use `ContentUnavailableView` for empty and error states, with one primary action.

### Don't:
- **Don't** use wood, leather, paper texture, or literal filing-cabinet ornament.
- **Don't** wrap a scrollable table or list inside a rounded card.
- **Don't** use gradients as decoration, or a shadow on a surface that sits inside the window plane.
- **Don't** use provider tints to signal success, failure, or progress.
- **Don't** hardcode pure black, pure white, or a neutral hex where a semantic color exists.
- **Don't** add a second hover highlight on top of a native one, or animate longer than 0.25 s.
- **Don't** invent a status color outside the semantic red / orange / green set.
