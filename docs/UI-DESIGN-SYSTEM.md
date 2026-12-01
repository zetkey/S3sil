# S3Sil — UI Design System

macOS desktop app. Single source of truth for every visual decision, so the FigCraft
prototype and the SwiftUI code stay identical. Follow Apple Human Interface Guidelines
(HIG) for macOS; when HIG is silent, the rules below win.

## 1. Design principles

1. **Native first.** Prefer the platform's own components over custom-drawn ones.
   `List(.sidebar)`, `Table`, `NavigationSplitView`, `ToolbarItemGroup`, `Divider`,
   `ContentUnavailableView`. If SwiftUI already renders it (row highlight, focus ring,
   toolbar), don't redraw it.
2. **Material over decoration.** Translucency (`Material`, semantic `NSColor`s) before
   color, border, or shadow. A panel should read as a surface, not a graphic.
3. **Color is information, not decoration.** Accent marks selection/action; provider
   tints identify the backend; semantic colors (red/orange/green) mean state. Never use
   color purely to look "nice".
4. **Desktop density.** Use the width. Multi-column grids, split panes, sidebars. Never
   port a mobile vertical stack.
5. **Restraint.** One visual divider strategy per layout. Subtle borders beat shadows
   beat gradients. If you reach for a shadow or gradient, stop and use a border.

## 2. Anti-"AI slop" checklist (blocking)

A change ships only when none of these are true:

- ❌ Thick floating card shadows (`shadow(radius: > 6)` on panels/cards).
- ❌ Obligatory purple-to-blue gradient, or any decorative gradient on a surface.
- ❌ Mobile layout forced on desktop (full-width vertical list where a grid/table fits).
- ❌ Rounded-cornered "cards" wrapping scrollable content (tables/lists want full bleed).
- ❌ `#000`/pure-white hard surfaces in place of semantic `NSColor`s.
- ✅ Subtle hairline borders `Color.primary.opacity(0.06…0.10)` or native `Divider`.
- ✅ `.ultraThinMaterial` / `Color(nsColor: .windowBackgroundColor)` / `.bar`.
- ✅ Hierarchical SF Symbols at `.callout`/`.subheadline`.
- ✅ Value-keyed micro animations (`.easeInOut(duration: 0.15)`).

## 3. Color schema

Two independent axes, both user-configurable, both persisted in `UserDefaults`.

### 3.1 Accent ("schema warna")

Drives `.tint()`, selection, focus, button emphasis, drop overlays. A curated Apple
system palette so every choice has correct light/dark contrast. Only 13 options: this is
a quality gate, not an arbitrary color wheel.

| Key | Name | Light | Dark |
|-----|------|-------|------|
| `system` | System (follows macOS) | `#0A84FF` | `#0A84FF` |
| `blue` | Blue | `#0A84FF` | `#0A84FF` |
| `indigo` | Indigo | `#5E5CE6` | `#5E5CE6` |
| `purple` | Purple | `#BF5AF2` | `#BF5AF2` |
| `pink` | Pink | `#FF375F` | `#FF375F` |
| `red` | Red | `#FF3B30` | `#FF453A` |
| `orange` | Orange | `#FF9500` | `#FF9F0A` |
| `yellow` | Yellow | `#FFCC00` | `#FFD60A` |
| `green` | Green | `#34C759` | `#30D158` |
| `mint` | Mint | `#00C7BE` | `#66D4CF` |
| `teal` | Teal | `#30B0C7` | `#40CBE0` |
| `cyan` | Cyan | `#32ADE6` | `#64D2FF` |
| `gray` | Graphite | `#8E8E93` | `#98989D` |

`system` keeps following the macOS accent in System Settings; the other 12 pin the color.

### 3.2 Provider tints

Identify the backend. Distinct, high-contrast, stable (do not reuse side by side).

| Provider | Tint |
|----------|------|
| AWS S3 | orange |
| Cloudflare R2 | indigo |
| Hitachi HCP/Vantara | red |
| MinIO | pink |
| S3-Compatible | teal |
| WebDAV | blue |
| FTP | yellow |
| SFTP | green |

### 3.3 "Colorful" mode

- **On (default):** sidebar rows, provider badges and bucket cards use the per-provider
  tint; accent still drives selection/actions. The app is "berwarna".
- **Off:** every provider chroma collapses to the accent color — one restrained scheme.

Rule: provider tints may *decorate an identifier* (icon, badge, card top accent) but never
carry state. State colors stay semantic: `.red` error, `.orange` warning, `.green` success.

## 4. Semantics (never hardcode)

- Surface: `Color(nsColor: .windowBackgroundColor)`, `.background(.thinMaterial)` /
  `.regularMaterial` / `.ultraThinMaterial`.
- Bars (sidebar footer, header, status bar): `.background(.bar)`.
- Text: `.primary` / `.secondary` / `.tertiary`, never raw hex on text.
- Borders: `.separator` or `Color.primary.opacity(0.08)`.
- Danger: `.red` only on destructive state; `.buttonStyle(.borderedProminent)` + role
  `destructive` for destructive buttons.

## 5. Typography & SFSymbols

- Fixed-width data (bucket names, object names, keys, endpoints): `.system(..., design: .monospaced)`.
- UI control labels: `.callout` or `.subheadline`; page titles `.largeTitle`, section `.title2`.
- Symbols: `.symbolRenderingMode(.hierarchical)` for multi-layer glyphs; monochrome
  otherwise. Sizes match their text (`.callout`/`.subheadline`/`.title3`).
- No all-caps; reuse system font weight tokens (.semibold, .medium, .bold).

## 6. Motion & interaction

- Hover: `.onHover` for non-native interactive surfaces (cards); native controls already
  highlight — don't add a second one.
- Keyboard focus: rely on native focus rings; write `.keyboardShortcut` on toolbar/menu
  actions, never custom focus UI.
- Animation: `.animation(.easeInOut(duration: 0.15), value: <state>)`; 0.2s for
  panel/toast slide. Nothing exceeds 0.25s; spring only for panel show/hide.

## 7. Architecture (macOS best practices)

- Views split: `SidebarView`, `ObjectBrowserView`, `InspectorView`, `BucketOverviewView`,
  `TransferQueueView`, plus `AppearanceSettingsView`. No god-views.
- State: `@Observable` + `@Environment` + `@Bindable` (Swift 5.9+). No `ObservableObject`.
- Persistence: `UserDefaults` for appearance (harmless, non-secret); Keychain only for
  secrets; profiles JSON on disk.
- Commands: shared `S3SilCommands` (`Cmd+N`, `Cmd+Shift+E`, `Cmd+Shift+T`, `…`); toolbar
  actions mirror menu items, not duplicate logic.