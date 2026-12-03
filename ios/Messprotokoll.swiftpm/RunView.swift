import SwiftUI

/// Rückfragen, bevor ein Schritt ausgeführt wird
enum ConfirmKind: String, Identifiable {
    case sportWithoutRest, t0, delete
    var id: String { rawValue }

    var title: String {
        switch self {
        case .sportWithoutRest: return "Ruhe-Gefühl fehlt"
        case .t0: return "Zeitpunkt 0 bestätigen?"
        case .delete: return "Durchlauf löschen?"
        }
    }

    var message: String {
        switch self {
        case .sportWithoutRest: return "Das Gefühl in Ruhe wurde noch nicht bewertet. Trotzdem mit Sport beginnen?"
        case .t0: return "Die 30-Minuten-Messung beginnt jetzt. Du wirst bei 0, 5, 10, 15, 20, 25 und 30 Minuten erinnert, auch bei gesperrtem Handy. Stummschalter und Fokus/Nicht stören ausschalten, damit du den Ton hörst."
        case .delete: return "Der Durchlauf wird endgültig entfernt. Fehlerhafte Messungen besser als Ausreißer markieren statt löschen."
        }
    }

    var button: String {
        switch self {
        case .sportWithoutRest: return "Sport starten"
        case .t0: return "Ja, Messung startet jetzt"
        case .delete: return "Endgültig löschen"
        }
    }
}

/// Der große Knopf unten: immer genau der nächste Schritt
struct PrimaryAction {
    let title: String
    let icon: String
    /// Gesperrt, solange Pflichtfelder fehlen
    var disabled: Bool = false
    /// Grund, warum der Knopf gesperrt ist
    var hint: String = ""
    let perform: () -> Void
}

enum RunTab: String, CaseIterable, Identifiable {
    case procedure = "Ablauf"
    case details = "Kopfdaten"
    case notes = "Notizen"
    var id: String { rawValue }
}

struct RunView: View {
    @EnvironmentObject var store: Store
    let runId: String
    @State private var tab: RunTab = .procedure
    @State private var confirm: ConfirmKind?
    @State private var showAbort = false
    @State private var abortReason = ""
    @State private var showWizard = false
    @State private var wizardStart = 0

    var body: some View {
        if let run = store.run(runId) {
            content(run)
        } else {
            Text("Durchlauf nicht gefunden.").foregroundStyle(.secondary)
        }
    }

    // MARK: Aufbau

    private func content(_ r: Run) -> some View {
        VStack(spacing: 0) {
            Picker("Ansicht", selection: $tab) {
                ForEach(RunTab.allCases) { t in
                    Text(t.rawValue).tag(t)
                }
            }
            .pickerStyle(.segmented)
            .onChange(of: tab) { _ in Haptics.select() }
            .padding(.horizontal)
            .padding(.vertical, 8)

            switch tab {
            case .procedure:
                procedure(r)
            case .details:
                detailsForm(r)
            case .notes:
                notesForm(r)
            }
        }
        .background(Theme.pageBackground)
        .fullScreenCover(isPresented: $showWizard) {
            FieldWizardView(runId: runId, startIndex: wizardStart)
                .environmentObject(store)
        }
        .navigationTitle("\(r.condition.label) · Nr. \(r.runNo)")
        .navigationBarTitleDisplayMode(.inline)
        .alert(confirm?.title ?? "",
               isPresented: Binding(get: { confirm != nil }, set: { if !$0 { confirm = nil } }),
               presenting: confirm) { kind in
            Button(kind.button, role: kind == .delete ? ButtonRole.destructive : nil) { perform(kind) }
            Button("Zurück", role: .cancel) {}
        } message: { kind in
            Text(kind.message)
        }
        .background(
            // Eigene Ansicht für den Abbruch-Dialog, damit sich die beiden Dialoge nicht stören
            Color.clear.alert("Versuch abbrechen", isPresented: $showAbort) {
                TextField("Grund, z. B. Schwindel, Frösteln", text: $abortReason)
                Button("Abbrechen und speichern", role: .destructive) {
                    store.abort(runId, reason: abortReason)
                }
                Button("Weiter messen", role: .cancel) {}
            } message: {
                Text("Der Durchlauf bleibt gespeichert und wird als abgebrochen markiert.")
            }
        )
    }

    // MARK: Reiter „Ablauf“

    /// Große Anweisung: was du jetzt tun sollst
    private func instructionHeader(_ r: Run) -> some View {
        let text = instruction(for: r)
        return BigHeading(title: text.title, subtitle: text.detail)
            .padding(.top, 4)
    }

    private func instruction(for r: Run) -> (title: String, detail: String) {
        switch r.phase {
        case .setup:
            return ("Jetzt: Sensor anlegen",
                    "Leg den Sensor an (\(r.sensorPosition.isEmpty ? defaultSensorPosition : r.sensorPosition)) und starte das Logging im CORE Research Tool. Tippe danach unten auf „Sensor angelegt“. Die Angaben zum Versuch kannst du währenddessen eintragen.")
        case .sensor:
            if r.startComplete {
                return ("Alles bereit: Ruhemessung starten",
                        "Setz dich ruhig hin. Tippe unten auf „Ruhemessung starten“.")
            }
            let missing = r.missingStart.joined(separator: ", ")
            return ("Es fehlt noch: \(missing)",
                    "Trag das ein, dann kannst du die Ruhemessung starten. Tippe auf „Jetzt eintragen“.")
        case .rest:
            return ("Jetzt: ruhig sitzen",
                    "Das ist die Ruhemessung: Sitz 10–15 Minuten ruhig mit dem Sensor. So wird dein Ausgangswert vor dem Sport aufgezeichnet. Bewerte am Ende kurz dein Gefühl.")
        case .afterRest:
            return ("Jetzt: Sport machen",
                    "Mach deinen Sport (z. B. 30 Minuten, immer gleiche Intensität). Tippe unten auf „Sport starten“.")
        case .sport:
            return ("Sport läuft",
                    "Wenn du fertig bist, tippe auf „Sport beendet“ und geh sofort in den Messbereich.")
        case .ready:
            return ("Jetzt: in den Messbereich",
                    "Geh sofort dorthin, wo du die \(measureMinutes) Minuten misst. Tippe dort auf „Zeitpunkt 0 bestätigen“.")
        case .recovery:
            if r.allSlotsRated {
                if r.endComplete {
                    return ("Alles erfasst", "Tippe unten auf „Durchlauf abschließen“.")
                }
                return ("Es fehlt noch: \(r.missingEnd.joined(separator: ", "))",
                        "Miss die Raumtemperatur am Ende und trag sie unten ein.")
            }
            return ("Jetzt: ruhig sitzen bleiben",
                    "Wenn die Erinnerung kommt, beantworte beide Fragen: erst Thermal Sensation, dann Thermal Comfort.")
        case .done:
            return ("Durchlauf fertig",
                    "Exportiere die Daten über das Zahnrad auf der Startseite. Die Sensor-CSV kommt unverändert in den Ordner data/raw.")
        case .aborted:
            return ("Abgebrochen", "Der Durchlauf bleibt gespeichert.")
        }
    }

    private func procedure(_ r: Run) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                if r.phase == .aborted {
                    BannerView(icon: "xmark.octagon.fill",
                               text: "Abgebrochen um \(timeString(r.abortedAt))" + (r.abortReason.isEmpty ? "" : ": " + r.abortReason) + ". Der Durchlauf bleibt gespeichert und wird beim Export als „aborted“ markiert.",
                               color: Theme.coral)
                } else {
                    instructionHeader(r)
                    StepIndicator(current: r.stepIndex, color: r.condition.color)
                        .card()
                    phaseCard(r)
                }

                let w = warnings(for: r)
                if !w.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(w, id: \.self) { warning in
                            BannerView(icon: warning.danger ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill",
                                       text: warning.text,
                                       color: warning.danger ? Theme.coral : Theme.amber)
                        }
                    }
                }

                if r.t0 != nil || r.ratings["rest"] != nil {
                    FeelingCard(run: r)
                }

                if r.isActive {
                    Button(role: .destructive) {
                        abortReason = ""
                        showAbort = true
                    } label: {
                        Label("Versuch abbrechen", systemImage: "xmark.octagon")
                    }
                    .padding(.top, 4)
                }
            }
            .padding()
            .animation(.spring(response: 0.4, dampingFraction: 0.85), value: r.phaseTitle)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom) {
            actionBar(r)
        }
    }

    @ViewBuilder
    private func phaseCard(_ r: Run) -> some View {
        let color = r.condition.color
        switch r.phase {
        case .setup:
            PhaseCard(icon: "waveform.path.ecg", title: "Sensor anlegen", color: color) {
                Text("Sensor anlegen: \(r.sensorPosition.isEmpty ? defaultSensorPosition : r.sensorPosition), ca. \(sensorLeadMinutes) Min. vor dem Versuch.")
                    .font(.subheadline)
                Text("Die ersten ca. \(settleMinutes) Min. nach dem Anlegen werden bei der Auswertung verworfen. Logging Mode im CORE Research Tool starten.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("Angaben eintragen") {
                    wizardStart = WizardStep.firstIncomplete(r)
                    showWizard = true
                }
                .buttonStyle(OutlinePillStyle())
            }

        case .sensor:
            PhaseCard(icon: "waveform.path.ecg", title: "Sensor angelegt", color: color) {
                BigClock(since: r.sensorOn, caption: "seit \(timeString(r.sensorOn))")
                SensorHints(since: r.sensorOn)
                Text("Pflichtfelder vor der Ruhemessung")
                    .font(.subheadline.bold())
                ForEach(r.startChecklist) { item in
                    ChecklistRow(done: item.ok, text: item.label)
                }
                if !r.startComplete {
                    Button("Jetzt eintragen") {
                        wizardStart = WizardStep.firstIncomplete(r)
                        showWizard = true
                    }
                    .buttonStyle(OutlinePillStyle())
                }
            }

        case .rest:
            PhaseCard(icon: "figure.mind.and.body", title: "Ruhemessung", color: color) {
                BigClock(since: r.restStart, caption: "seit \(timeString(r.restStart)) · Ziel 10–15 Min.")
                Text("Ruhig sitzen, nicht bewegen. Das liefert den Ausgangswert vor dem Sport, mit dem du die Werte danach vergleichst.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                restRatingRow(r)
            }

        case .afterRest:
            PhaseCard(icon: "figure.run", title: "Bereit für den Sport", color: color) {
                Text("Ruhemessung \(timeString(r.restStart))–\(timeString(r.restEnd))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                restRatingRow(r)
                Text("Jetzt Sport machen, z. B. 30 Minuten, immer mit gleicher Intensität.")
                    .font(.subheadline)
            }

        case .sport:
            PhaseCard(icon: "figure.run", title: "Sport", color: color) {
                BigClock(since: r.sportStart, caption: "seit \(timeString(r.sportStart))")
                Text("Danach sofort in den Messbereich. Bei Schwindel oder Frösteln sofort abbrechen.")
                    .font(.subheadline)
            }

        case .ready:
            PhaseCard(icon: "thermometer", title: "Ab in den Messbereich", color: color) {
                Text("Geh sofort in den Messbereich und bestätige dort Zeitpunkt 0.")
                    .font(.subheadline)
                Label("Erinnerung bei 0, 5, 10, 15, 20, 25 und 30 Min., auch bei gesperrtem Handy", systemImage: "bell.badge")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

        case .recovery:
            PhaseCard(icon: "timer", title: "Messung (\(measureMinutes) Min.)", color: color) {
                RecoveryRing(run: r)
                SlotChips(run: r)
                Text("Angezeigt ist die Thermal Sensation. Thermal Comfort wird bei jeder Bewertung mit abgefragt.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if r.allSlotsRated {
                    Text("Alle Werte erfasst. Jetzt die Raumtemperatur messen und eintragen.")
                        .font(.subheadline.bold())
                    LabeledContent("Raumtemperatur Ende *") {
                        HStack(spacing: 4) {
                            TextField("°C", text: text(\.roomTempEnd))
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                            Text("°C").foregroundStyle(.secondary)
                        }
                    }
                    ForEach(r.endChecklist) { item in
                        ChecklistRow(done: item.ok, text: item.label)
                    }
                } else {
                    Text("Erst bewerten, dann Kurve ansehen. Während des Versuchs nicht auf die Sensor-Kurve schauen.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    reminderStatus(r)
                }
            }

        case .done:
            PhaseCard(icon: "checkmark.seal.fill", title: "Abgeschlossen", color: Theme.mint) {
                Text("Zeitpunkt 0: \(dateTimeString(r.t0))")
                    .font(.subheadline)
                Text(r.sensorFile.isEmpty
                     ? "Sensor-CSV nach data/raw/ kopieren und den Dateinamen unter „Kopfdaten“ eintragen."
                     : "Sensor-Datei: \(r.sensorFile)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

        case .aborted:
            EmptyView()
        }
    }

    @ViewBuilder
    private func restRatingRow(_ r: Run) -> some View {
        if let v = r.ratings["rest"] {
            RatingRow(key: "rest", rating: v)
        } else {
            HStack {
                Text("Gefühl in Ruhe")
                Spacer()
                Button("Jetzt bewerten") {
                    store.ratingPrompt = RatingPrompt(runId: runId, slot: "rest")
                }
                .buttonStyle(.bordered)
            }
            .font(.subheadline)
        }
    }

    @ViewBuilder
    private func reminderStatus(_ r: Run) -> some View {
        if store.notificationsDenied {
            BannerView(icon: "bell.slash.fill",
                       text: "Mitteilungen sind ausgeschaltet. Ohne sie kommt keine Erinnerung bei gesperrtem Handy.",
                       color: Theme.coral)
        } else {
            Label("Geplante Erinnerungen: \(store.pendingReminderCount)", systemImage: "bell")
                .font(.footnote)
                .foregroundStyle(store.pendingReminderCount > 0 ? Color.secondary : Theme.amber)
        }
    }

    // MARK: Knopf für den nächsten Schritt

    @ViewBuilder
    private func actionBar(_ r: Run) -> some View {
        if let action = primaryAction(r) {
            VStack(spacing: 8) {
                if action.disabled && !action.hint.isEmpty {
                    Text(action.hint)
                        .font(.footnote)
                        .foregroundStyle(Theme.coral)
                        .multilineTextAlignment(.center)
                }
                Button {
                    action.perform()
                } label: {
                    Label(action.title, systemImage: action.icon)
                }
                .buttonStyle(PillButtonStyle())
                .disabled(action.disabled)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(.bar)
        }
    }

    private func primaryAction(_ r: Run) -> PrimaryAction? {
        switch r.phase {
        case .setup:
            return PrimaryAction(title: "Sensor angelegt", icon: "waveform.path.ecg") {
                store.startSensor(runId)
            }
        case .sensor:
            return PrimaryAction(title: "Ruhemessung starten", icon: "play.fill", disabled: !r.startComplete,
                                 hint: "Noch nicht möglich. Es fehlt: " + r.missingStart.joined(separator: ", ")) {
                store.startRest(runId)
            }
        case .rest:
            return PrimaryAction(title: "Ruhemessung beenden", icon: "stop.fill") {
                store.endRest(runId)
            }
        case .afterRest:
            return PrimaryAction(title: "Sport starten", icon: "figure.run") {
                if r.ratings["rest"] == nil { confirm = .sportWithoutRest } else { store.startSport(runId) }
            }
        case .sport:
            return PrimaryAction(title: "Sport beendet", icon: "stop.fill") {
                store.endSport(runId)
            }
        case .ready:
            return PrimaryAction(title: "Zeitpunkt 0 bestätigen", icon: "flag.fill") {
                confirm = .t0
            }
        case .recovery:
            guard r.allSlotsRated else { return nil }
            return PrimaryAction(title: "Durchlauf abschließen", icon: "checkmark.circle.fill", disabled: !r.endComplete,
                                 hint: "Noch nicht möglich. Es fehlt: " + r.missingEnd.joined(separator: ", ")) {
                store.finish(runId)
            }
        case .done, .aborted:
            return nil
        }
    }

    private func perform(_ kind: ConfirmKind) {
        switch kind {
        case .sportWithoutRest: store.startSport(runId)
        case .t0:
            store.requestNotificationPermission()
            store.confirmT0(runId)
        case .delete: store.delete(runId)
        }
    }

    // MARK: Reiter „Kopfdaten“

    private func detailsForm(_ r: Run) -> some View {
        Form {
            Section {
                Picker("Bedingung", selection: conditionBinding) {
                    ForEach(Condition.allCases) { c in
                        Label("\(c.label) (\(c.target))", systemImage: c.icon).tag(c)
                    }
                }
                LabeledContent("Durchlauf-Nr. *") {
                    TextField("1", text: text(\.runNo))
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                }
                DatePicker("Datum *", selection: dateBinding, displayedComponents: .date)
                DatePicker("Uhrzeit *", selection: timeBinding, displayedComponents: .hourAndMinute)
            } header: {
                Text("Durchlauf")
            } footer: {
                Text("* Pflichtfeld")
            }

            Section {
                numberField("Raumtemperatur Start *", unit: "°C", \.roomTempStart)
                if r.phase != .recovery {
                    numberField("Raumtemperatur Ende *", unit: "°C", \.roomTempEnd)
                }
                numberField("Luftfeuchtigkeit *", unit: "%", \.humidity)
                labeled("Ort / wie wurde die Temperatur erzeugt?", "z. B. Bad mit Heizlüfter", \.location)
            } header: {
                Text("Umgebung")
            } footer: {
                Text("Ziel: \(r.condition.target). Immer die tatsächlich gemessene Temperatur eintragen.")
            }

            Section {
                labeled("Sensorposition *", "links, etwas seitlich unterhalb der Brust", \.sensorPosition)
                labeled("Kleidung (immer gleich) *", "z. B. T-Shirt, kurze Hose", \.clothing)
                labeled("Training (Art, Dauer, Intensität)", "z. B. 30 Min. Joggen, mittel", \.training)
            } header: {
                Text("Person und Sensor")
            }

            Section {
                labeled("Name der Sensor-CSV", "z. B. core_2026-12-01.csv", \.sensorFile)
            } header: {
                Text("Sensordatei")
            } footer: {
                Text("Die Datei aus dem CORE Research Tool kommt unverändert nach data/raw/ im Repository.")
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Reiter „Notizen“

    private func notesForm(_ r: Run) -> some View {
        Form {
            Section {
                TextField("Besonderheiten, Störungen, Uhrzeit-Abweichung Handy/Sensor …", text: text(\.notes), axis: .vertical)
                    .lineLimit(4...12)
            } header: {
                Text("Notizen")
            } footer: {
                Text("Vertippt bei einer Bewertung? Hier vermerken, nicht nachträglich ändern.")
            }

            Section {
                Toggle("Als Ausreißer markieren", isOn: outlierBinding)
                if r.outlier {
                    labeled("Begründung", "Warum ist die Messung auffällig?", \.outlierReason)
                }
            } header: {
                Text("Auffälligkeiten")
            } footer: {
                Text("Fehlerhafte Messungen markieren und begründen, nicht löschen.")
            }

            Section {
                Button("Durchlauf löschen", role: .destructive) { confirm = .delete }
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    // MARK: Eingabefelder

    private func text(_ keyPath: WritableKeyPath<Run, String>) -> Binding<String> {
        Binding(
            get: { store.run(runId)?[keyPath: keyPath] ?? "" },
            set: { newValue in store.update(runId) { $0[keyPath: keyPath] = newValue } }
        )
    }

    private var outlierBinding: Binding<Bool> {
        Binding(
            get: { store.run(runId)?.outlier ?? false },
            set: { newValue in store.update(runId) { $0.outlier = newValue } }
        )
    }

    private var conditionBinding: Binding<Condition> {
        Binding(
            get: { store.run(runId)?.condition ?? .kalt },
            set: { newValue in store.update(runId) { $0.condition = newValue } }
        )
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: { Fmt.clock.date(from: store.run(runId)?.time ?? "") ?? Date() },
            set: { newValue in store.update(runId) { $0.time = Fmt.clock.string(from: newValue) } }
        )
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: { Fmt.day.date(from: store.run(runId)?.date ?? "") ?? Date() },
            set: { newValue in store.update(runId) { $0.date = Fmt.day.string(from: newValue) } }
        )
    }

    private func numberField(_ label: String, unit: String, _ keyPath: WritableKeyPath<Run, String>) -> some View {
        LabeledContent(label) {
            HStack(spacing: 4) {
                TextField("–", text: text(keyPath))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                Text(unit).foregroundStyle(.secondary)
            }
        }
    }

    private func labeled(_ label: String, _ placeholder: String, _ keyPath: WritableKeyPath<Run, String>) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            TextField(placeholder, text: text(keyPath), axis: .vertical)
        }
    }
}

/// Live-Hinweise nach dem Anlegen des Sensors: Einschwingzeit und Wartezeit bis zum Versuch
struct SensorHints: View {
    let since: Double?

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let elapsed = context.date.ms - (since ?? context.date.ms)
            VStack(alignment: .leading, spacing: 4) {
                Text(settleText(elapsed))
                Text(leadText(elapsed))
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func settleText(_ elapsed: Double) -> String {
        let limit = Double(settleMinutes) * 60000
        if elapsed < limit {
            return "Einschwingzeit: noch \(durationString(limit - elapsed)). Diese ersten \(settleMinutes) Min. werden bei der Auswertung verworfen."
        }
        return "Einschwingzeit vorbei. Die ersten \(settleMinutes) Min. werden bei der Auswertung verworfen."
    }

    private func leadText(_ elapsed: Double) -> String {
        let limit = Double(sensorLeadMinutes) * 60000
        if elapsed < limit {
            return "Versuch ca. \(sensorLeadMinutes) Min. nach dem Anlegen beginnen: noch \(durationString(limit - elapsed))."
        }
        return "Der Sensor ist seit \(sensorLeadMinutes) Min. angelegt, der Versuch kann beginnen."
    }
}
