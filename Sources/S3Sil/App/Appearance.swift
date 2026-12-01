import SwiftUI

/// The user-selectable accent ("schema warna"). `system` follows the macOS accent in
/// System Settings; the other 12 pin a fixed color with correct light/dark contrast.
enum AccentTint: String, CaseIterable, Identifiable {
    case system, blue, indigo, purple, pink, red, orange, yellow, green, mint, teal, cyan, gray

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "System"
        case .blue:   return "Blue"
        case .indigo: return "Indigo"
        case .purple: return "Purple"
        case .pink:   return "Pink"
        case .red:    return "Red"
        case .orange: return "Orange"
        case .yellow: return "Yellow"
        case .green:  return "Green"
        case .mint:   return "Mint"
        case .teal:   return "Teal"
        case .cyan:   return "Cyan"
        case .gray:   return "Graphite"
        }
    }

    /// Concrete color; `nil` only for `.system`, meaning "follow the macOS accent".
    var color: Color? {
        switch self {
        case .system: return nil
        case .blue:   return .blue
        case .indigo: return .indigo
        case .purple: return .purple
        case .pink:   return .pink
        case .red:    return .red
        case .orange: return .orange
        case .yellow: return .yellow
        case .green:  return .green
        case .mint:   return .mint
        case .teal:   return .teal
        case .cyan:   return .cyan
        case .gray:   return .gray
        }
    }

    /// Foreground that reads on top of `color`; light hues get dark glyphs.
    var onColor: Color {
        switch self {
        case .yellow, .mint, .cyan: return .black
        default: return .white
        }
    }
}

/// The Appearance pane in System Settings (S3Sil → Settings, ⌘,).
struct AppearanceSettingsView: View {
    @Environment(AppState.self) private var app

    private let columns = [GridItem(.adaptive(minimum: 44, maximum: 60), spacing: 10)]

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: columns, alignment: .leading, spacing: 14) {
                    ForEach(AccentTint.allCases) { tint in
                        AccentSwatch(
                            tint: tint,
                            selected: app.accentTint == tint,
                            select: { app.setAccentTint(tint) }
                        )
                    }
                }
                .padding(.vertical, 4)

                Text("Used for selection, buttons, and highlights. “System” follows your Mac’s accent color.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Accent Color")
            }

            Section {
                Toggle(isOn: Binding(
                    get: { app.colorfulProviders },
                    set: { app.setColorfulProviders($0) }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Colorful providers")
                        Text("Give each provider its own color in the sidebar, badges, and bucket cards.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 470, height: 380)
    }
}

private struct AccentSwatch: View {
    let tint: AccentTint
    let selected: Bool
    let select: () -> Void

    var body: some View {
        VStack(spacing: 7) {
            // The button wraps only the swatch, so the keyboard focus ring
            // outlines the circle instead of the whole labelled cell.
            Button(action: select) {
                ZStack {
                    Circle()
                        .fill(tint.color ?? .accentColor)
                        .frame(width: 34, height: 34)
                    if selected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(tint.onColor)
                    }
                }
                .overlay(
                    Circle()
                        .strokeBorder(
                            selected ? (tint.color ?? .accentColor) : Color.primary.opacity(0.12),
                            lineWidth: selected ? 2.5 : 1
                        )
                        .padding(selected ? -3 : 0)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tint.title)
            .accessibilityAddTraits(selected ? .isSelected : [])

            Text(tint.title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .accessibilityHidden(true)
        }
        .frame(maxWidth: .infinity)
        .animation(.easeInOut(duration: 0.15), value: selected)
    }
}