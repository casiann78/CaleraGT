import SwiftUI

/// Vollbild-Abfrage in zwei Schritten:
/// 1. Thermal Sensation („Ich fühle mich …“), 2. Thermal Comfort („Ich finde es …“)
struct RatingView: View {
    @EnvironmentObject var store: Store
    let prompt: RatingPrompt
    /// Antwort aus Schritt 1; solange sie fehlt, ist Schritt 1 aktiv
    @State private var sensation: Int? = nil
    @State private var confirmSkip = false

    private var isRest: Bool { prompt.slot == "rest" }

    /// Die Skala des aktuellen Schritts
    private var step: ScaleKind {
        sensation == nil ? .sensation : .comfort
    }

    private var conditionColor: Color {
        store.run(prompt.runId)?.condition.color ?? Color.accentColor
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 18) {
                    header
                        .id("top")

                    if !isRest {
                        TimelineView(.periodic(from: .now, by: 1)) { context in
                            let late = lateText(now: context.date)
                            if !late.isEmpty {
                                BannerView(icon: "clock.badge.exclamationmark", text: late, color: Theme.coral)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        ForEach(step.options) { option in
                            Button {
                                choose(option.value)
                            } label: {
                                optionLabel(option)
                            }
                            .buttonStyle(PressableStyle(haptic: false))
                            .accessibilityLabel("\(option.label)")
                        }
                    }

                    actions

                    Text(sourceText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .onChange(of: sensation) { _ in
                proxy.scrollTo("top", anchor: .top)
            }
        }
        .background(Theme.pageBackground)
        .onAppear {
            Haptics.warning()
        }
        .confirmationDialog("Diesen Zeitpunkt als „nicht bewertet“ speichern? Das lässt sich nicht rückgängig machen.",
                            isPresented: $confirmSkip, titleVisibility: .visible) {
            Button("Als nicht bewertet speichern", role: .destructive) {
                store.storeRating(prompt, sensation: nil, comfort: nil, skipped: true)
            }
            Button("Zurück", role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Text(isRest ? "In Ruhe" : "Minute \(prompt.slot)")
                .font(.subheadline.bold())
                .foregroundStyle(Color.black)
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Capsule().fill(conditionColor))
            Text(sensation == nil ? "Frage 1 von 2 · Thermal Sensation" : "Frage 2 von 2 · Thermal Comfort")
                .font(.subheadline.bold())
                .foregroundStyle(Color.accentColor)
            Text("„\(step.question)“")
                .font(.title.bold())
                .multilineTextAlignment(.center)
            Text("Spontan antworten. Nicht vorher auf die Sensor-Kurve schauen.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    /// Zeile im dunklen Stil: farbiger Kreis mit Zahl, daneben der Text
    private func optionLabel(_ option: FeelingOption) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(scaleColor(step, option.value))
                    .frame(width: 48, height: 48)
                Text(step == .sensation ? signedText(option.value) : String(option.value))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.black)
            }
            Text(option.label)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.primary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner, style: .continuous)
                .stroke(Theme.border, lineWidth: 1)
        )
    }

    private var actions: some View {
        VStack(spacing: 10) {
            if sensation != nil {
                Button("← Zurück zu Frage 1") {
                    sensation = nil
                }
            }
            if isRest {
                Button("Später bewerten") {
                    store.ratingPrompt = nil
                }
            } else {
                Button("Nicht bewertet (überspringen)", role: .destructive) {
                    confirmSkip = true
                }
                .font(.subheadline)
            }
        }
        .padding(.top, 4)
    }

    /// Erster Tipp wählt die Sensation, zweiter Tipp den Comfort und speichert beides
    private func choose(_ value: Int) {
        if let s = sensation {
            store.storeRating(prompt, sensation: s, comfort: value, skipped: false)
        } else {
            Haptics.select()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                sensation = value
            }
        }
    }

    private func lateText(now: Date) -> String {
        guard let run = store.run(prompt.runId), let t0 = run.t0, let minute = Int(prompt.slot) else { return "" }
        let late = now.ms - (t0 + Double(minute) * 60000)
        return late > 15000 ? "Fällig seit \(durationString(late)). Bitte jetzt bewerten." : ""
    }
}
