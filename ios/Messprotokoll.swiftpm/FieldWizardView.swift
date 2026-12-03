import SwiftUI

/// Die Angaben vor der Ruhemessung, eine Frage pro Bildschirm
enum WizardStep: Int, CaseIterable, Identifiable {
    case roomTempStart, humidity, sensorPosition, clothing, dateTime, runNo
    var id: Int { rawValue }

    /// Ist die Angabe zu diesem Schritt schon vollständig?
    func isComplete(_ r: Run) -> Bool {
        switch self {
        case .roomTempStart: return parseNumber(r.roomTempStart) != nil
        case .humidity: return !humidityRequired || parseNumber(r.humidity) != nil
        case .sensorPosition: return isFilled(r.sensorPosition)
        case .clothing: return isFilled(r.clothing)
        case .dateTime: return isFilled(r.date) && isFilled(r.time)
        case .runNo: return parseNumber(r.runNo) != nil
        }
    }

    /// Erster Schritt, bei dem noch etwas fehlt (sonst der erste)
    static func firstIncomplete(_ r: Run) -> Int {
        for step in WizardStep.allCases where !step.isComplete(r) {
            return step.rawValue
        }
        return 0
    }
}

struct FieldWizardView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let runId: String
    @State private var index: Int
    @State private var customPosition = false
    /// Richtung des letzten Schritts (für die Bewegung beim Wechsel)
    @State private var forward = true
    @FocusState private var focused: Bool

    init(runId: String, startIndex: Int) {
        self.runId = runId
        _index = State(initialValue: startIndex)
    }

    private var step: WizardStep {
        WizardStep.allCases[min(max(index, 0), WizardStep.allCases.count - 1)]
    }

    private var isLast: Bool { index >= WizardStep.allCases.count - 1 }

    private var run: Run? { store.run(runId) }

    private var canContinue: Bool {
        guard let r = run else { return false }
        return step.isComplete(r)
    }

    var body: some View {
        VStack(spacing: 0) {
            ProgressTop(step: index, total: WizardStep.allCases.count) { back() }
                .padding(.horizontal, 20)
                .padding(.top, 8)

            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    stepContent
                }
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 20)
                .id(index)
                .transition(stepTransition)
            }
            .scrollDismissesKeyboard(.interactively)

            VStack(spacing: 8) {
                if !canContinue {
                    Text(blockedText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Button {
                    next()
                } label: {
                    Text(isLast ? "Fertig" : "Weiter")
                }
                .buttonStyle(PillButtonStyle())
                .disabled(!canContinue)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .background(Theme.pageBackground)
    }

    // MARK: Inhalt der Schritte

    @ViewBuilder
    private var stepContent: some View {
        if let r = run {
            switch step {
            case .roomTempStart:
                BigHeading(title: "Wie warm ist es im Raum?",
                           subtitle: "Lies die Temperatur am Thermometer ab, dort wo du später sitzt. Ziel für \(r.condition.label): \(r.condition.target).")
                bigField("z. B. 21,5", text: binding(\.roomTempStart), unit: "°C", keyboard: .decimalPad)
                ForEach(warnings(for: r), id: \.self) { w in
                    BannerView(icon: w.danger ? "exclamationmark.octagon.fill" : "exclamationmark.triangle.fill",
                               text: w.text,
                               color: w.danger ? Theme.coral : Theme.amber)
                }

            case .humidity:
                BigHeading(title: "Wie hoch ist die Luftfeuchtigkeit?",
                           subtitle: humidityRequired
                           ? "Lies sie an einem Hygrometer ab, in Prozent. Viele einfache Zimmerthermometer zeigen Temperatur und Luftfeuchtigkeit zusammen an."
                           : "Lies sie an einem Hygrometer ab, in Prozent. Hast du keins, lass das Feld leer und schreib in die Notizen, dass du sie nicht messen konntest.")
                bigField("z. B. 45", text: binding(\.humidity), unit: "%", keyboard: .decimalPad)

            case .sensorPosition:
                BigHeading(title: "Wo sitzt der Sensor?",
                           subtitle: "Er sitzt bei jedem Durchlauf an derselben Stelle.")
                let isDefault = r.sensorPosition == defaultSensorPosition && !customPosition
                Button {
                    customPosition = false
                    store.update(runId) { $0.sensorPosition = defaultSensorPosition }
                } label: {
                    ChoiceCard(title: "Wie vorgegeben", subtitle: defaultSensorPosition, selected: isDefault)
                }
                .buttonStyle(PressableStyle())
                Button {
                    customPosition = true
                    if r.sensorPosition == defaultSensorPosition {
                        store.update(runId) { $0.sensorPosition = "" }
                    }
                } label: {
                    ChoiceCard(title: "Andere Stelle", subtitle: "Dann beschreibe sie unten genau.", selected: !isDefault)
                }
                .buttonStyle(PressableStyle())
                if !isDefault {
                    bigText("Stelle beschreiben", text: binding(\.sensorPosition))
                }

            case .clothing:
                BigHeading(title: "Was trägst du?",
                           subtitle: "Bei allen Durchläufen immer dieselbe Kleidung, zum Beispiel: T-Shirt, kurze Hose.")
                bigText("z. B. T-Shirt, kurze Hose", text: binding(\.clothing))

            case .dateTime:
                BigHeading(title: "Wann findet der Versuch statt?",
                           subtitle: "Datum und Uhrzeit stehen schon drin. Ändere sie nur, wenn sie nicht stimmen.")
                VStack(spacing: 0) {
                    DatePicker("Datum", selection: dateBinding, displayedComponents: .date)
                        .padding(18)
                    Divider()
                    DatePicker("Uhrzeit", selection: timeBinding, displayedComponents: .hourAndMinute)
                        .padding(18)
                }
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                        .stroke(Theme.border, lineWidth: 1)
                )

            case .runNo:
                BigHeading(title: "Der wievielte Durchlauf ist das?",
                           subtitle: "Pro Umgebung brauchst du mindestens \(targetRuns) Durchläufe. Die Nummer zählt für \(r.condition.label) einzeln.")
                bigField("1", text: binding(\.runNo), unit: "", keyboard: .numberPad)
            }
        }
    }

    private var blockedText: String {
        switch step {
        case .roomTempStart: return "Trag die Temperatur als Zahl ein, zum Beispiel 21,5."
        case .humidity: return "Trag die Luftfeuchtigkeit als Zahl ein, zum Beispiel 45."
        case .sensorPosition: return "Wähle eine Stelle oder beschreibe sie."
        case .clothing: return "Schreib kurz auf, was du trägst."
        case .dateTime: return "Datum und Uhrzeit dürfen nicht leer sein."
        case .runNo: return "Trag die Nummer als Zahl ein, zum Beispiel 1."
        }
    }

    // MARK: Navigation

    private var stepTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: forward ? .leading : .trailing).combined(with: .opacity)
        )
    }

    private func next() {
        if isLast {
            Haptics.success()
            dismiss()
        } else {
            Haptics.select()
            forward = true
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                index += 1
            }
        }
    }

    private func back() {
        if index == 0 {
            dismiss()
        } else {
            Haptics.step()
            forward = false
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                index -= 1
            }
        }
    }

    // MARK: Eingabefelder

    private func binding(_ keyPath: WritableKeyPath<Run, String>) -> Binding<String> {
        Binding(
            get: { store.run(runId)?[keyPath: keyPath] ?? "" },
            set: { newValue in store.update(runId) { $0[keyPath: keyPath] = newValue } }
        )
    }

    private var dateBinding: Binding<Date> {
        Binding(
            get: { Fmt.day.date(from: store.run(runId)?.date ?? "") ?? Date() },
            set: { newValue in store.update(runId) { $0.date = Fmt.day.string(from: newValue) } }
        )
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: { Fmt.clock.date(from: store.run(runId)?.time ?? "") ?? Date() },
            set: { newValue in store.update(runId) { $0.time = Fmt.clock.string(from: newValue) } }
        )
    }

    /// Große Zahleneingabe mit Einheit
    private func bigField(_ placeholder: String, text: Binding<String>, unit: String, keyboard: UIKeyboardType) -> some View {
        HStack {
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .focused($focused)
                .onAppear { focused = true }
            if !unit.isEmpty {
                Text(unit)
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }

    /// Große Texteingabe
    private func bigText(_ placeholder: String, text: Binding<String>) -> some View {
        TextField(placeholder, text: text, axis: .vertical)
            .font(.title3)
            .focused($focused)
            .onAppear { focused = true }
            .padding(18)
            .overlay(
                RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}
