import SwiftUI

// MARK: - Gemeinsamer Stil
// Reines Schwarz als Grundlage, wenige satte Farben, große Schrift, runde Formen, dünne Ränder.

enum Theme {
    static let corner: CGFloat = 24

    /// Seitenhintergrund: im dunklen Modus reines Schwarz
    static var pageBackground: Color { Color(uiColor: .systemBackground) }

    /// Karten: im dunklen Modus fast schwarz, im hellen weiß
    static var card: Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(white: 0.075, alpha: 1) : UIColor.white
        })
    }

    /// Dünner Rand um Karten
    static var border: Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.10) : UIColor(white: 0, alpha: 0.10)
        })
    }

    // Satte Farben. Auf diesen Farben steht immer schwarze Schrift.
    static let blue = Color(red: 0.20, green: 0.50, blue: 1.00)
    static let mint = Color(red: 0.13, green: 0.85, blue: 0.55)
    static let coral = Color(red: 1.00, green: 0.35, blue: 0.25)
    static let amber = Color(red: 1.00, green: 0.78, blue: 0.25)
}

/// Großer runder Hauptknopf: im dunklen Modus weiß mit schwarzer Schrift (grau, wenn gesperrt)
struct PillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(uiColor: .systemBackground))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Capsule().fill(isEnabled ? Color.primary : Color.secondary.opacity(0.4)))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed && isEnabled { Haptics.tap() }
            }
    }
}

/// Runder Knopf mit Rand für Nebenaktionen
struct OutlinePillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Capsule().stroke(Color.secondary.opacity(0.5), lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed { Haptics.tap() }
            }
    }
}

/// Karten und Kacheln: federn beim Drücken leicht ein, auf Wunsch mit leichtem Tippen
struct PressableStyle: ButtonStyle {
    var haptic: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                if pressed && haptic { Haptics.tap() }
            }
    }
}

/// Große Überschrift mit grauer Erklärung darunter
struct BigHeading: View {
    let title: String
    var subtitle: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 32, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Auswahlkarte mit Kreis rechts (ausgewählt = weißer Punkt)
struct ChoiceCard: View {
    let title: String
    var subtitle: String = ""
    let selected: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                if !subtitle.isEmpty {
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ZStack {
                Circle().stroke(Color.secondary.opacity(0.5), lineWidth: 1.5).frame(width: 28, height: 28)
                if selected {
                    Circle().fill(Color.primary).frame(width: 28, height: 28)
                    Circle().fill(Color(uiColor: .systemBackground)).frame(width: 9, height: 9)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(selected ? Color.primary : Theme.border, lineWidth: selected ? 2 : 1)
        )
        .contentShape(Rectangle())
    }
}

/// Runder Zurück-Knopf und dünne Fortschrittsleiste oben (Einrichtung Schritt für Schritt)
struct ProgressTop: View {
    let step: Int
    let total: Int
    let onBack: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundStyle(Color.primary)
                    .frame(width: 46, height: 46)
                    .background(Circle().fill(Color.secondary.opacity(0.15)))
            }
            .accessibilityLabel("Zurück")
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.25))
                    Capsule()
                        .fill(Color.primary)
                        .frame(width: geo.size.width * CGFloat(step + 1) / CGFloat(max(total, 1)))
                }
            }
            .frame(height: 4)
        }
    }
}
