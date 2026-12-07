import SwiftUI
import Charts

// MARK: - Karten-Stil

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

extension View {
    /// Abgerundete Karte mit dünnem Rand auf weißem Hintergrund
    func card() -> some View {
        modifier(CardBackground())
    }
}

/// Karte mit farbigem Titel und Symbol
struct PhaseCard<Content: View>: View {
    let icon: String
    let title: String
    let color: Color
    let content: Content

    init(icon: String, title: String, color: Color, @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.title = title
        self.color = color
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.title3.bold())
                .foregroundStyle(color)
            content
        }
        .card()
    }
}

/// Hinweis-Leiste (z. B. Warnungen)
struct BannerView: View {
    let icon: String
    let text: String
    let color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(color)
            Text(text)
                .font(.subheadline)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(color.opacity(0.12))
        )
    }
}

/// Zeile einer Checkliste mit Haken
struct ChecklistRow: View {
    let done: Bool
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(done ? Theme.mint : Color.secondary)
            Text(text)
                .foregroundStyle(done ? Color.secondary : Color.primary)
        }
        .font(.subheadline)
    }
}

// MARK: - Ablauf

/// Vorbereitung → Ruhe → Sport → Messung → Fertig
struct StepIndicator: View {
    let current: Int
    let color: Color
    private static let steps = ["Start", "Ruhe", "Sport", "Messung", "Fertig"]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<Self.steps.count, id: \.self) { i in
                VStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .fill(i <= current ? color : Color.secondary.opacity(0.18))
                            .frame(width: 30, height: 30)
                        if i < current {
                            Image(systemName: "checkmark")
                                .font(.caption.bold())
                                .foregroundStyle(Color.black)
                        } else {
                            Text("\(i + 1)")
                                .font(.caption.bold())
                                .foregroundStyle(i == current ? Color.black : Color.secondary)
                        }
                    }
                    Text(Self.steps[i])
                        .font(.caption2)
                        .foregroundStyle(i == current ? Color.primary : Color.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

/// Große laufende Uhr (mm:ss)
struct BigClock: View {
    let since: Double?
    var caption: String = ""

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 2) {
                Text(durationString(context.date.ms - (since ?? context.date.ms)))
                    .font(.system(size: 52, weight: .bold, design: .rounded).monospacedDigit())
                if !caption.isEmpty {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

/// Ring für die 30-Minuten-Messung mit Uhr und nächster Bewertung in der Mitte
struct RecoveryRing: View {
    let run: Run

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = context.date.ms - (run.t0 ?? context.date.ms)
            let progress = min(1, max(0, elapsed / (Double(measureMinutes) * 60000)))
            ZStack {
                Circle()
                    .stroke(run.condition.color.opacity(0.15), lineWidth: 16)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(run.condition.color, style: StrokeStyle(lineWidth: 16, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 4) {
                    Text(durationString(elapsed))
                        .font(.system(size: 46, weight: .bold, design: .rounded).monospacedDigit())
                    Text("seit Zeitpunkt 0")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(nextText(now: context.date))
                        .font(.subheadline.bold())
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .padding(28)
            }
            .frame(width: 250, height: 250)
            .frame(maxWidth: .infinity)
        }
    }

    private func nextText(now: Date) -> String {
        guard let t0 = run.t0 else { return "" }
        guard let next = ratingSlots.first(where: { run.ratings[String($0)] == nil }) else {
            return "Alle Bewertungen erledigt"
        }
        let remaining = t0 + Double(next) * 60000 - now.ms
        return remaining > 0
            ? "Bewertung Min. \(next)\nin \(durationString(remaining))"
            : "Bewertung Min. \(next)\njetzt fällig!"
    }
}

/// Sieben Felder für 0, 5 … 30 Min. in der Farbe der Thermal Sensation
struct SlotChips: View {
    let run: Run

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 4) {
                ForEach(ratingSlots, id: \.self) { s in
                    SlotChip(minute: s,
                             rating: run.ratings[String(s)],
                             due: run.ratings[String(s)] == nil && context.date.ms - (run.t0 ?? 0) >= Double(s) * 60000)
                }
            }
        }
    }
}

struct SlotChip: View {
    let minute: Int
    let rating: Rating?
    let due: Bool

    var body: some View {
        VStack(spacing: 2) {
            Text("\(minute)′")
                .font(.caption2.bold())
            Text(rating == nil ? "·" : sensationText(rating))
                .font(.headline.monospacedDigit())
        }
        .foregroundStyle(rating?.sensation != nil ? Color.black : Color.primary)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(rating?.sensation != nil ? sensationColor(rating?.sensation) : Color.secondary.opacity(0.12))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(due ? Theme.coral : Color.clear, lineWidth: 2)
        )
    }
}

// MARK: - Gefühlswerte

/// Diagramm einer Skala: Gefühl über die Minuten nach Zeitpunkt 0, gestrichelt der Ruhewert
struct FeelingChart: View {
    let run: Run
    let kind: ScaleKind
    var height: CGFloat = 190

    private var restValues: [Int] {
        if let v = kind.value(of: run.ratings["rest"]) { return [v] }
        return []
    }

    var body: some View {
        Chart {
            ForEach(restValues, id: \.self) { v in
                RuleMark(y: .value("Ruhe", v))
                    .foregroundStyle(Color.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
            }
            ForEach(run.points(for: kind)) { p in
                LineMark(x: .value("Minute", p.minute), y: .value(kind.short, p.value))
                    .foregroundStyle(run.condition.color)
                    .interpolationMethod(.monotone)
                PointMark(x: .value("Minute", p.minute), y: .value(kind.short, p.value))
                    .foregroundStyle(scaleColor(kind, p.value))
                    .symbolSize(80)
            }
        }
        .chartXScale(domain: 0...measureMinutes)
        .chartYScale(domain: kind.minValue...kind.maxValue)
        .chartXAxis {
            AxisMarks(values: ratingSlots)
        }
        .chartYAxis {
            AxisMarks(values: Array(kind.minValue...kind.maxValue))
        }
        .chartXAxisLabel("Minuten nach Zeitpunkt 0")
        .chartYAxisLabel(kind.short)
        .frame(height: height)
    }
}

/// Karte mit Diagramm (Sensation oder Comfort) und Tabelle der Gefühlswerte
struct FeelingCard: View {
    let run: Run
    @State private var kind: ScaleKind = .sensation
    @State private var shareItems: ShareItems?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Gefühlsverlauf").font(.headline)
            Picker("Skala", selection: $kind) {
                ForEach(ScaleKind.allCases) { k in
                    Text(k.title).tag(k)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: kind) { _ in Haptics.select() }
            Text(kind.yTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
            if run.points(for: kind).isEmpty {
                Text("Noch keine Werte nach Zeitpunkt 0.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                FeelingChart(run: run, kind: kind)
                Button {
                    shareChart()
                } label: {
                    Label("Diagramm als Bild teilen", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)
            }
            Divider()
            ForEach(["rest"] + ratingSlots.map { String($0) }, id: \.self) { key in
                RatingRow(key: key, rating: run.ratings[key])
            }
            Text("Vertippt? Nicht nachträglich ändern, sondern unter „Notizen“ vermerken.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(sourceText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .card()
        .sheet(item: $shareItems) { items in
            ActivityView(items: items.urls)
        }
    }

    private func shareChart() {
        let selected = kind
        Task { @MainActor in
            let name = "\(selected.rawValue)_verlauf_\(run.condition.rawValue)_nr\(run.runNo).png"
            if let url = renderPNG(RunChartPoster(run: run, kind: selected), width: 900, filename: name) {
                shareItems = ShareItems(urls: [url])
            }
        }
    }
}

/// Diagramm eines Durchlaufs mit Überschrift und Quelle, für die Bilddatei
struct RunChartPoster: View {
    let run: Run
    let kind: ScaleKind

    private var subtitle: String {
        let temp = run.roomTempStart.isEmpty ? "–" : run.roomTempStart + " °C"
        return "\(run.displayDate) · Raumtemperatur \(temp)"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(kind.title): \(run.condition.label), Durchlauf \(run.runNo)")
                .font(.title2.bold())
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            FeelingChart(run: run, kind: kind, height: 360)
            Text("\(kind.yTitle). Gestrichelt: Wert in Ruhe vor dem Sport.")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(sourceText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

/// Zeichnet eine Ansicht als PNG-Datei (weißer Hintergrund, helle Darstellung) für das Teilen-Menü
@MainActor
func renderPNG<V: View>(_ view: V, width: CGFloat, filename: String) -> URL? {
    let content = view
        .padding(28)
        .frame(width: width)
        .background(Color.white)
        .environment(\.colorScheme, .light)
    let renderer = ImageRenderer(content: content)
    renderer.scale = 3
    guard let image = renderer.uiImage, let data = image.pngData() else { return nil }
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
    do {
        try data.write(to: url, options: .atomic)
        return url
    } catch {
        return nil
    }
}

struct RatingRow: View {
    let key: String
    let rating: Rating?

    private var delayText: String {
        guard let d = rating?.delayS, d > 0 else { return "" }
        return "+\(d) s"
    }

    private var sensationChip: String {
        guard let s = rating?.sensation else { return "–" }
        return signedText(s) + " " + ScaleKind.sensation.label(for: s)
    }

    private var comfortChip: String {
        guard let c = rating?.comfort else { return "–" }
        return ScaleKind.comfort.label(for: c)
    }

    private func chip(_ text: String, color: Color, filled: Bool) -> some View {
        Text(text)
            .font(.caption.bold())
            .foregroundStyle(filled ? Color.black : Color.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color))
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(key == "rest" ? "Ruhe" : "\(key) Min.")
                .frame(width: 56, alignment: .leading)
            if rating?.skipped == true {
                Text("nicht bewertet")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            } else {
                chip(sensationChip, color: sensationColor(rating?.sensation), filled: rating?.sensation != nil)
                chip(comfortChip, color: comfortColor(rating?.comfort), filled: rating?.comfort != nil)
                Spacer(minLength: 0)
            }
            VStack(alignment: .trailing, spacing: 0) {
                Text(rating.map { timeString($0.time) } ?? "")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                if !delayText.isEmpty {
                    Text(delayText)
                        .font(.caption2)
                        .foregroundStyle(Theme.amber)
                }
            }
        }
        .font(.subheadline)
    }
}
