import SwiftUI

// MARK: - Gemeinsamer Stil
// Weißer Hintergrund, große fette Überschriften mit grauer Erklärung darunter,
// schwarze runde Knöpfe, Auswahlkarten mit dünnem Rand und eine Fortschrittsleiste oben.

enum Theme {
    static let corner: CGFloat = 20
    static var border: Color { Color.secondary.opacity(0.28) }
    static var pageBackground: Color { Color(uiColor: .systemBackground) }
}

/// Großer schwarzer runder Knopf (grau, wenn gesperrt)
struct PillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(uiColor: .systemBackground))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Capsule().fill(isEnabled ? Color.primary : Color.secondary.opacity(0.4)))
            .opacity(configuration.isPressed ? 0.8 : 1)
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
            .background(Capsule().stroke(Theme.border, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

/// Große Überschrift mit grauer Erklärung darunter
struct BigHeading: View {
    let title: String
    var subtitle: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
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

/// Auswahlkarte mit Kreis rechts (ausgewählt = schwarzer Punkt)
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
                Circle().stroke(Theme.border, lineWidth: 1.5).frame(width: 28, height: 28)
                if selected {
                    Circle().fill(Color.primary).frame(width: 28, height: 28)
                    Circle().fill(Color(uiColor: .systemBackground)).frame(width: 9, height: 9)
                }
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(selected ? Color.primary : Theme.border, lineWidth: selected ? 2 : 1)
        )
        .contentShape(Rectangle())
    }
}

/// Runder Zurück-Knopf und dünne Fortschrittsleiste oben (wie in einer Einrichtung Schritt für Schritt)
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
                    .background(Circle().fill(Color.secondary.opacity(0.12)))
            }
            .accessibilityLabel("Zurück")
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.secondary.opacity(0.2))
                    Capsule()
                        .fill(Color.primary)
                        .frame(width: geo.size.width * CGFloat(step + 1) / CGFloat(max(total, 1)))
                }
            }
            .frame(height: 4)
        }
    }
}
