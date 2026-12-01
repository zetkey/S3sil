# S3Sil — UI Prototyping Workflow (FigCraft)

Design before code. Every UI change starts as a FigCraft frame; the SwiftUI port must
match it. This keeps every screen (sidebar, browser, inspector, settings) consistent and
lets us iterate on pixels before touching Swift.

## 1. Which mode

| Task | Mode | Command |
|------|------|---------|
| Sketch frames, iterate alone | Headless + script | `figcraft-cli run design.json --out design.figcraft` |
| Watch it live, present a flow | Attached app | `FigCraft --control 7979` then MCP `figcraft-app` |
| Export flat PNG for a doc/review | Headless | `figcraft-cli export design.figcraft -o out.png --format png --scale 1` |

Default is headless: scripts are versioned, deterministic, and reviewable. Attach only
when we need `screenshot {window:true}` or `proto.present`.

## 2. One script = one screen

- A screen is **one `frame.create`** named after the view: `Sidebar`, `Bucket Overview`,
  `Object Browser`, `Inspector`, `Appearance`.
- Reuse the tested idioms (auto layout, components, instances, prototype links) from
  `skill://figcraft-agent-prototyping`.
- Frames are laid out left-to-right, 500px apart, 1240×820 (the real window aspect).
- Every command script is all-or-nothing: a bad param fails the whole step and names it.

## 3. Colors must come from the design system

Never hand-pick a hex in FigCraft that isn't in
`docs/UI-DESIGN-SYSTEM.md`. The accent palette and provider tints are numbered there;
reference the same values in the script. (FigCraft fills accept these hexes directly;
Swift uses the matching semantic `Color`s.)

## 4. Prototype → code handoff

1. `figcraft-cli info design.figcraft --json` and confirm frames/nodes/missingFonts.
2. `figcraft-cli export` a PNG and read it back — verify visually before writing Swift.
3. Port each frame to its SwiftUI view **1:1** (same labels, same tints, same hierarchy).
4. Re-run the export `swift build` + launch; update the frame if the build forces a change.
5. Commit both `design/s3sil.figcraft`, the script, and the PNG together.

## 5. Files & naming

```
design/
  s3sil-redesign.json        # the run script (source of truth)
  s3sil-redesign.figcraft    # generated file
  s3sil-redesign.png         # export for review
docs/
  UI-DESIGN-SYSTEM.md        # principles + palette (read first)
  UI-PROTOTYPING-WORKFLOW.md # this file
```

`as:` aliases (`{"as":"home"}`, later `{"$ref":"home"}`) keep multi-step scripts readable;
use them for every frame so steps reference each other by meaning, not index.

## 6. Verification checklist (per screen)

- [ ] Frame exists at 1240×820, correctly named.
- [ ] No missing fonts (`info --json` → `missingFonts` is empty; else set
      `FIGCRAFT_NO_SYSTEM_FONTS=1` for deterministic text).
- [ ] Palette colors match `UI-DESIGN-SYSTEM.md` exactly.
- [ ] PNG read-back matches the intended SwiftUI layout.
- [ ] No leftover gradient/shadow that violates the anti-AI-slop checklist.

## 7. Gotchas (alpha, ~49% parity)

- Not for production handoff; `.fig` opens best-effort only. Keep the `.figcraft` + script.
- Every mutation is one undo step; a failed command leaves the doc unchanged — so fix the
  param and re-run the whole script (never hand-patch).
- `--attach` refuses `--automation-read-root/-write-root`; give them to the app instead.
- Attached calls fail with `no open document` until `run_command file.new` or `open_file`.