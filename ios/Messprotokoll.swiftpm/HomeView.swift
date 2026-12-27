import SwiftUI
import UniformTypeIdentifiers

// MARK: - Übersicht

struct HomeView: View {
    @EnvironmentObject var store: Store
    @State private var showSettings = false
    @State private var showAnalysis = false

    private var remindersNeedAttention: Bool {
        store.notificationStatusKnown && (store.notificationStatus != .authorized || !store.notificationHints.isEmpty)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                if let error = store.saveError {
                    BannerView(icon: "exclamationmark.triangle.fill", text: error, color: Theme.coral)
                }
                if remindersNeedAttention {
                    Button {
                        showSettings = true
                    } label: {
                        BannerView(icon: "bell.slash.fill",
                                   text: "Erinnerungen kommen eventuell nicht an. Tippen zum Prüfen.",
                                   color: Theme.amber)
                    }
                    .buttonStyle(PressableStyle())
                }
                if let active = store.runs.first(where: { $0.isActive }) {
                    ActiveRunCard(run: active)
                }
                ProgressOverview()
                NewRunButtons()
                ForEach(Condition.allCases) { c in
                    ConditionRunList(condition: c)
                }
            }
            .padding()
        }
        .background(Theme.pageBackground)
        .navigationTitle("Messprotokoll")
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    showAnalysis = true
                } label: {
                    Image(systemName: "chart.xyaxis.line")
                }
                .accessibilityLabel("Auswertung")
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Einstellungen")
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
                .environmentObject(store)
        }
        .sheet(isPresented: $showAnalysis) {
            AnalysisView()
                .environmentObject(store)
        }
    }
}

/// Karte für den Durchlauf, der gerade läuft: in der Farbe der Bedingung, mit schwarzer Schrift
struct ActiveRunCard: View {
    let run: Run

    var body: some View {
        NavigationLink(value: run.id) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Laufender Durchlauf")
                        .font(.caption.weight(.semibold))
                        .opacity(0.7)
                    Text("\(run.condition.label) · Nr. \(run.runNo)")
                        .font(.title2.bold())
                    Text(run.phaseTitle)
                        .font(.subheadline.weight(.medium))
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .font(.title3.bold())
            }
            .foregroundStyle(Color.black)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .fill(run.condition.color)
            )
        }
        .buttonStyle(PressableStyle())
    }
}

/// Drei Fortschrittsringe: wie viele Durchläufe pro Bedingung fertig sind
struct ProgressOverview: View {
    @EnvironmentObject var store: Store

    private var totalDone: Int {
        Condition.allCases.reduce(0) { $0 + min(store.completedCount($1), targetRuns) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Fortschritt").font(.title3.bold())
                Spacer()
                Text("\(totalDone) von \(targetRuns * Condition.allCases.count) Messungen")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HStack(spacing: 0) {
                ForEach(Condition.allCases) { c in
                    ProgressRing(condition: c, done: store.completedCount(c))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .card()
    }
}

struct ProgressRing: View {
    let condition: Condition
    let done: Int

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(condition.color.opacity(0.18), lineWidth: 10)
                Circle()
                    .trim(from: 0, to: min(1, Double(done) / Double(targetRuns)))
                    .stroke(condition.color, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeOut(duration: 0.6), value: done)
                if done >= targetRuns {
                    Image(systemName: "checkmark")
                        .font(.title3.bold())
                        .foregroundStyle(condition.color)
                } else {
                    Text("\(done)/\(targetRuns)")
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .monospacedDigit()
                }
            }
            .frame(width: 70, height: 70)
            Text(condition.label)
                .font(.subheadline.bold())
            Text(condition.target)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// Drei große Kacheln für einen neuen Durchlauf: satte Farbe, schwarze Schrift
struct NewRunButtons: View {
    @EnvironmentObject var store: Store

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Neuer Durchlauf").font(.title3.bold())
            HStack(spacing: 10) {
                ForEach(Condition.allCases) { c in
                    Button {
                        store.newRun(c)
                    } label: {
                        VStack(alignment: .leading, spacing: 22) {
                            Image(systemName: c.icon)
                                .font(.title2.weight(.semibold))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.label)
                                    .font(.headline)
                                Text(c.target)
                                    .font(.caption.weight(.medium))
                                    .opacity(0.7)
                            }
                        }
                        .foregroundStyle(Color.black)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(
                            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                                .fill(c.color)
                        )
                    }
                    .buttonStyle(PressableStyle())
                }
            }
        }
    }
}

/// Liste der Durchläufe einer Bedingung
struct ConditionRunList: View {
    @EnvironmentObject var store: Store
    let condition: Condition

    var body: some View {
        let list = store.runsFor(condition)
        if !list.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label(condition.label, systemImage: condition.icon)
                        .font(.headline)
                        .foregroundStyle(condition.color)
                    Spacer()
                    Text("\(store.completedCount(condition))/\(targetRuns) fertig")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(list) { r in
                    NavigationLink(value: r.id) {
                        RunRow(run: r)
                    }
                    .buttonStyle(PressableStyle())
                    if r.id != list.last?.id {
                        Divider()
                    }
                }
            }
            .card()
        }
    }
}

struct RunRow: View {
    let run: Run

    private var subtitle: String {
        var parts = [run.displayDate]
        if !run.roomTempStart.isEmpty { parts.append("\(run.roomTempStart) °C") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("Nr. \(run.runNo)").font(.headline)
                    StatusBadge(run: run)
                    if run.outlier {
                        Image(systemName: "flag.fill")
                            .font(.caption)
                            .foregroundStyle(Theme.coral)
                    }
                }
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            MiniFeelingStrip(run: run)
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}

/// Acht kleine Balken: Ruhe, 0, 5 … 30 Min. in der Farbe der Thermal Sensation
struct MiniFeelingStrip: View {
    let run: Run

    var body: some View {
        HStack(spacing: 2) {
            ForEach(["rest"] + ratingSlots.map { String($0) }, id: \.self) { key in
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .fill(sensationColor(run.ratings[key]?.sensation))
                    .frame(width: 7, height: 20)
            }
        }
        .accessibilityLabel("Gefühlswerte")
    }
}

struct StatusBadge: View {
    let run: Run

    var body: some View {
        switch run.phase {
        case .done:
            badge("fertig", Theme.mint)
        case .aborted:
            badge("abgebrochen", Theme.coral)
        case .setup:
            badge("Vorbereitung", Color.gray)
        default:
            badge("läuft", Theme.blue)
        }
    }

    private func badge(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption2.bold())
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
    }
}

// MARK: - Einstellungen

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance") private var appearance = "dark"
    @State private var shareItems: ShareItems?
    @State private var showImporter = false
    @State private var importMessage: String?
    @State private var noXlsx = false
    @State private var noProjectFiles = false

    var body: some View {
        NavigationStack {
            List {
                Section("Darstellung") {
                    Picker("Darstellung", selection: $appearance) {
                        Text("Dunkel").tag("dark")
                        Text("Hell").tag("light")
                        Text("System").tag("system")
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: appearance) { _ in Haptics.select() }
                }

                NotificationSection()

                Section {
                    Button {
                        shareItems = store.exportProjectFiles()
                        noProjectFiles = shareItems == nil
                    } label: {
                        Label("Fürs Projekt: Dateien teilen", systemImage: "tablecells")
                    }
                    if noProjectFiles {
                        Text("Noch nichts zu teilen: Es gibt keinen abgeschlossenen Durchlauf.")
                            .font(.footnote)
                            .foregroundStyle(Theme.amber)
                    }
                    Button {
                        shareItems = store.exportXlsxFile()
                        noXlsx = shareItems == nil
                    } label: {
                        Label("Excel-Datei mit Diagrammen teilen", systemImage: "chart.xyaxis.line")
                    }
                    if noXlsx {
                        Text("Noch keine Excel-Datei möglich: Es gibt keinen abgeschlossenen Durchlauf (abgebrochene und als Ausreißer markierte zählen nicht).")
                            .font(.footnote)
                            .foregroundStyle(Theme.amber)
                    }
                    Button {
                        shareItems = store.exportFiles()
                    } label: {
                        Label("Alle Dateien teilen (CSV, Sicherung, Excel)", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("Sicherung (JSON) laden", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Daten")
                } footer: {
                    Text("„Fürs Projekt“ teilt pro abgeschlossenem Durchlauf zwei Excel-Dateien (Sensation und Comfort) mit Tabelle und Diagramm, benannt z. B. „05.12. Angenehm #3 Sensation“. Die anderen Knöpfe sind für Sicherung und Auswertung am Rechner.")
                }

                Section("Sicherheit") {
                    Label("Nur mit Absprache der Eltern oder des Betreuers.", systemImage: "person.2")
                    Label("Raumtemperatur nicht über 30 °C. Unter 8 °C nur mit Absprache der Eltern oder des Betreuers.", systemImage: "thermometer")
                    Label("Keine Sauna, heiße Dusche oder kaltes Wasser direkt nach dem Sport.", systemImage: "drop")
                    Label("Bei Schwindel oder Frösteln sofort abbrechen.", systemImage: "exclamationmark.triangle")
                }
                .font(.subheadline)

                Section("Über") {
                    LabeledContent("Projekt", value: "Jugend forscht 2027")
                    LabeledContent("Sensor", value: "CORE (greenTEG)")
                    LabeledContent("Skalen", value: "ISO 10551:2019")
                    LabeledContent("Durchläufe gespeichert", value: "\(store.runs.count)")
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .sheet(item: $shareItems) { items in
                ActivityView(items: items.urls)
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [UTType.json]) { result in
                importMessage = store.importBackup(result)
            }
            .alert(importMessage ?? "", isPresented: Binding(get: { importMessage != nil },
                                                             set: { if !$0 { importMessage = nil } })) {
                Button("OK", role: .cancel) {}
            }
        }
    }
}

/// Zeigt, ob Erinnerungen ankommen können, und bietet eine Test-Erinnerung an
struct NotificationSection: View {
    @EnvironmentObject var store: Store
    @Environment(\.openURL) private var openURL
    @State private var testSent = false

    private var statusText: String {
        switch store.notificationStatus {
        case .authorized: return "erlaubt"
        case .denied: return "ausgeschaltet"
        case .notDetermined: return "noch nicht erlaubt"
        case .provisional: return "nur leise"
        case .ephemeral: return "eingeschränkt"
        @unknown default: return "unbekannt"
        }
    }

    private var isOK: Bool {
        store.notificationStatus == .authorized && store.notificationHints.isEmpty
    }

    var body: some View {
        Section {
            HStack {
                Label("Mitteilungen", systemImage: isOK ? "bell.fill" : "bell.slash.fill")
                Spacer()
                Text(statusText)
                    .bold()
                    .foregroundStyle(isOK ? Theme.mint : Theme.coral)
            }
            if store.notificationStatus == .denied {
                Text("Ohne Mitteilungen gibt es keine Erinnerung bei gesperrtem Handy.")
                    .font(.footnote)
                    .foregroundStyle(Theme.coral)
            }
            ForEach(store.notificationHints, id: \.self) { hint in
                Label(hint, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(Theme.amber)
            }
            if store.notificationStatus == .notDetermined {
                Button("Mitteilungen erlauben") { store.requestNotificationPermission() }
            }
            if !isOK && store.notificationStatus != .notDetermined {
                Button("Mitteilungs-Einstellungen öffnen") {
                    if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
                }
            }
            Button {
                store.sendTestNotification()
                testSent = true
            } label: {
                Label("Test-Erinnerung in 10 Sekunden", systemImage: "bell.badge")
            }
        } header: {
            Text("Erinnerungen")
        } footer: {
            Text(testSent
                 ? "Jetzt das iPhone sperren und 10 Sekunden warten. Es sollte eine Mitteilung mit Ton kommen."
                 : "Vor jedem Versuch: Stummschalter aus, Fokus/Nicht stören aus, Lautstärke hoch.")
        }
    }
}

/// Teilen-Menü von iOS (AirDrop, Dateien, Mail …)
struct ActivityView: UIViewControllerRepresentable {
    let items: [URL]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}
