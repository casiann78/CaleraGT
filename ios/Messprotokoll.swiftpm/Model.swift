import SwiftUI

// MARK: - Konstanten (gleich wie in der Web-App app/index.html)

/// Bewertungszeitpunkte in Minuten nach Zeitpunkt 0
let ratingSlots = [0, 5, 10, 15, 20, 25, 30]
/// Messdauer nach Zeitpunkt 0 in Minuten
let measureMinutes = 30
/// Mindestanzahl Durchläufe pro Bedingung
let targetRuns = 3
/// Luftfeuchtigkeit ist Pflichtfeld. Auf false setzen, dann wird sie nur empfohlen und blockiert nichts.
let humidityRequired = true
/// Sensorposition: immer gleich
let defaultSensorPosition = "links, etwas seitlich unterhalb der Brust"
/// Version der Sicherungsdatei (Version 1 war die alte Skala −3 … +3)
let dataVersion = 2
let sourceText = "Skalen nach ISO 10551:2019, bereitgestellt von greenTEG"
let sensationQuestion = "Ich fühle mich …"
let comfortQuestion = "Ich finde es …"

struct FeelingOption: Identifiable {
    let value: Int
    let label: String
    var id: Int { value }
}

/// Thermal Sensation (ISO 10551:2019), 9 Stufen
let sensationScale: [FeelingOption] = [
    FeelingOption(value: 4, label: "sehr heiß"),
    FeelingOption(value: 3, label: "heiß"),
    FeelingOption(value: 2, label: "warm"),
    FeelingOption(value: 1, label: "leicht warm"),
    FeelingOption(value: 0, label: "neutral"),
    FeelingOption(value: -1, label: "leicht kühl"),
    FeelingOption(value: -2, label: "kühl"),
    FeelingOption(value: -3, label: "kalt"),
    FeelingOption(value: -4, label: "sehr kalt"),
]

/// Thermal Comfort (ISO 10551:2019), 5 Stufen. Kodierung: höher = unangenehmer
let comfortScale: [FeelingOption] = [
    FeelingOption(value: 0, label: "angenehm"),
    FeelingOption(value: 1, label: "leicht unangenehm"),
    FeelingOption(value: 2, label: "unangenehm"),
    FeelingOption(value: 3, label: "sehr unangenehm"),
    FeelingOption(value: 4, label: "extrem unangenehm"),
]

/// Die beiden Gefühlsskalen. Sie werden immer getrennt erfasst und ausgewertet.
enum ScaleKind: String, CaseIterable, Identifiable {
    case sensation, comfort

    var id: String { rawValue }

    /// Kurzname für Reiter und Excel-Blätter
    var short: String {
        switch self {
        case .sensation: return "Sensation"
        case .comfort: return "Comfort"
        }
    }

    var title: String {
        switch self {
        case .sensation: return "Thermal Sensation"
        case .comfort: return "Thermal Comfort"
        }
    }

    var question: String {
        switch self {
        case .sensation: return sensationQuestion
        case .comfort: return comfortQuestion
        }
    }

    var options: [FeelingOption] {
        switch self {
        case .sensation: return sensationScale
        case .comfort: return comfortScale
        }
    }

    var minValue: Int {
        switch self {
        case .sensation: return -4
        case .comfort: return 0
        }
    }

    var maxValue: Int { 4 }

    /// Beschriftung der y-Achse
    var yTitle: String {
        switch self {
        case .sensation: return "Thermal Sensation (−4 sehr kalt … +4 sehr heiß)"
        case .comfort: return "Thermal Comfort (0 angenehm … 4 extrem unangenehm)"
        }
    }

    /// Wert dieser Skala aus einer Bewertung
    func value(of r: Rating?) -> Int? {
        switch self {
        case .sensation: return r?.sensation
        case .comfort: return r?.comfort
        }
    }

    /// Text zu einem Wert, z. B. 2 → „warm“
    func label(for v: Int?) -> String {
        guard let v = v else { return "–" }
        for option in options where option.value == v {
            return option.label
        }
        return "–"
    }
}

// MARK: - Bedingungen

enum Condition: String, Codable, CaseIterable, Identifiable {
    case kalt, angenehm, warm

    var id: String { rawValue }

    var label: String {
        switch self {
        case .kalt: return "Kalt"
        case .angenehm: return "Angenehm"
        case .warm: return "Warm"
        }
    }

    var target: String {
        switch self {
        case .kalt: return "ca. 2 °C"
        case .angenehm: return "ca. 20–21 °C"
        case .warm: return "ca. 30 °C"
        }
    }

    var minTemp: Double {
        switch self {
        case .kalt: return 1
        case .angenehm: return 20
        case .warm: return 30
        }
    }

    var maxTemp: Double {
        switch self {
        case .kalt: return 3
        case .angenehm: return 21
        case .warm: return 30
        }
    }

    /// Gleiche Farben wie in allen Diagrammen: Kalt = blau, Angenehm = grün, Warm = rot
    var color: Color {
        switch self {
        case .kalt: return Theme.blue
        case .angenehm: return Theme.mint
        case .warm: return Theme.coral
        }
    }
}

enum Phase {
    case setup, rest, afterRest, sport, ready, recovery, done, aborted
}

// MARK: - Datenmodell
// Zeiten werden wie in der Web-App als Millisekunden seit 1970 gespeichert,
// damit JSON-Sicherungen zwischen Web-App und iOS-App austauschbar sind.

struct Rating: Codable, Equatable {
    /// Thermal Sensation, −4 … +4
    var sensation: Int?
    /// Thermal Comfort, 0 (angenehm) … 4 (extrem unangenehm)
    var comfort: Int?
    var time: Double
    var skipped: Bool?
    var delayS: Int?

    enum CodingKeys: String, CodingKey {
        case sensation, comfort, time, skipped
        case delayS = "delay_s"
    }
}

/// Eine Zeile der Pflichtfeld-Liste
struct ChecklistItem: Identifiable {
    let label: String
    let ok: Bool
    /// false = nur empfohlen, blockiert nichts
    var required: Bool = true
    var id: String { label }
}

struct Run: Codable, Identifiable, Equatable {
    var id: String
    var condition: Condition
    var runNo: String
    var date: String
    /// Uhrzeit des Versuchs, „HH:mm“
    var time: String = ""
    var roomTempStart: String = ""
    var roomTempEnd: String = ""
    var humidity: String = ""
    var sensorPosition: String = ""
    var training: String = ""
    var clothing: String = ""
    var location: String = ""
    var sensorFile: String = ""
    var notes: String = ""
    var outlier: Bool = false
    var outlierReason: String = ""
    /// Zeitpunkt, an dem der Sensor angelegt wurde (die ersten ca. 5 Min. werden bei der Auswertung verworfen)
    var sensorOn: Double? = nil
    var restStart: Double? = nil
    var restEnd: Double? = nil
    var sportStart: Double? = nil
    var sportEnd: Double? = nil
    var t0: Double? = nil
    /// Schlüssel: "rest", "0", "5", "10", "15", "20", "25", "30"
    var ratings: [String: Rating] = [:]
    var finished: Bool = false
    var aborted: Bool = false
    var abortReason: String = ""
    var abortedAt: Double? = nil
    var createdAt: Double

    enum CodingKeys: String, CodingKey {
        case id, condition, runNo, date, time, roomTempStart, roomTempEnd, humidity, sensorPosition,
             training, clothing, location, sensorFile, notes, outlier, outlierReason, sensorOn,
             restStart, restEnd, sportStart, sportEnd, t0, ratings, finished, aborted, abortReason,
             abortedAt, createdAt
    }

    var phase: Phase {
        if aborted { return .aborted }
        if finished { return .done }
        if t0 != nil { return .recovery }
        if sportStart != nil && sportEnd == nil { return .sport }
        if sportEnd != nil { return .ready }
        if restStart != nil && restEnd == nil { return .rest }
        if restEnd != nil { return .afterRest }
        return .setup
    }

    var isActive: Bool {
        [Phase.setup, .rest, .afterRest, .sport, .ready, .recovery].contains(phase)
    }

    var status: String {
        if aborted { return "aborted" }
        if finished { return "done" }
        return "incomplete"
    }

    var allSlotsRated: Bool {
        ratingSlots.allSatisfy { ratings[String($0)] != nil }
    }
}

extension Run {
    /// Tolerantes Einlesen: die Web-App speichert manche Felder als Zahl oder Text.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        condition = try c.decode(Condition.self, forKey: .condition)
        runNo = Run.flexString(c, .runNo)
        date = Run.flexString(c, .date)
        time = Run.flexString(c, .time)
        roomTempStart = Run.flexString(c, .roomTempStart)
        roomTempEnd = Run.flexString(c, .roomTempEnd)
        humidity = Run.flexString(c, .humidity)
        sensorPosition = Run.flexString(c, .sensorPosition)
        training = Run.flexString(c, .training)
        clothing = Run.flexString(c, .clothing)
        location = Run.flexString(c, .location)
        sensorFile = Run.flexString(c, .sensorFile)
        notes = Run.flexString(c, .notes)
        outlier = (try? c.decodeIfPresent(Bool.self, forKey: .outlier)) ?? false
        outlierReason = Run.flexString(c, .outlierReason)
        sensorOn = try? c.decodeIfPresent(Double.self, forKey: .sensorOn)
        restStart = try? c.decodeIfPresent(Double.self, forKey: .restStart)
        restEnd = try? c.decodeIfPresent(Double.self, forKey: .restEnd)
        sportStart = try? c.decodeIfPresent(Double.self, forKey: .sportStart)
        sportEnd = try? c.decodeIfPresent(Double.self, forKey: .sportEnd)
        t0 = try? c.decodeIfPresent(Double.self, forKey: .t0)
        ratings = (try? c.decodeIfPresent([String: Rating].self, forKey: .ratings)) ?? [:]
        finished = (try? c.decodeIfPresent(Bool.self, forKey: .finished)) ?? false
        aborted = (try? c.decodeIfPresent(Bool.self, forKey: .aborted)) ?? false
        abortReason = Run.flexString(c, .abortReason)
        abortedAt = try? c.decodeIfPresent(Double.self, forKey: .abortedAt)
        createdAt = (try? c.decodeIfPresent(Double.self, forKey: .createdAt)) ?? Date().ms
    }

    private static func flexString(_ c: KeyedDecodingContainer<CodingKeys>, _ key: CodingKeys) -> String {
        if let s = try? c.decodeIfPresent(String.self, forKey: key) { return s }
        if let i = try? c.decodeIfPresent(Int.self, forKey: key) { return String(i) }
        if let d = try? c.decodeIfPresent(Double.self, forKey: key) { return String(d) }
        return ""
    }
}

/// Format der JSON-Sicherung (gleich wie in der Web-App)
struct Backup: Codable {
    var version: Int
    var runs: [Run]

    enum CodingKeys: String, CodingKey {
        case version, runs
    }

    init(runs: [Run]) {
        self.version = dataVersion
        self.runs = runs
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        // Dateien ohne Versionsangabe stammen von der alten App (Version 1)
        version = (try? c.decodeIfPresent(Int.self, forKey: .version)) ?? 1
        runs = try c.decode([Run].self, forKey: .runs)
    }
}

// MARK: - Pflichtfelder

func isFilled(_ s: String) -> Bool {
    !s.trimmingCharacters(in: .whitespaces).isEmpty
}

extension Run {
    /// Pflichtfelder vor der Ruhemessung
    var startChecklist: [ChecklistItem] {
        [
            ChecklistItem(label: "Durchlauf-Nr.", ok: parseNumber(runNo) != nil),
            ChecklistItem(label: "Datum", ok: isFilled(date)),
            ChecklistItem(label: "Uhrzeit", ok: isFilled(time)),
            ChecklistItem(label: "Sensorposition", ok: isFilled(sensorPosition)),
            ChecklistItem(label: "Kleidung", ok: isFilled(clothing)),
            ChecklistItem(label: "Raumtemperatur Start", ok: parseNumber(roomTempStart) != nil),
            ChecklistItem(label: humidityRequired ? "Luftfeuchtigkeit" : "Luftfeuchtigkeit (empfohlen)",
                          ok: parseNumber(humidity) != nil, required: humidityRequired),
        ]
    }

    /// Pflichtfeld zum Abschließen
    var endChecklist: [ChecklistItem] {
        [ChecklistItem(label: "Raumtemperatur Ende", ok: parseNumber(roomTempEnd) != nil)]
    }

    var startComplete: Bool { startChecklist.allSatisfy { $0.ok || !$0.required } }
    var endComplete: Bool { endChecklist.allSatisfy { $0.ok || !$0.required } }

    /// Was vor der Ruhemessung noch fehlt (nur Pflichtfelder)
    var missingStart: [String] { startChecklist.filter { !$0.ok && $0.required }.map { $0.label } }
    /// Was zum Abschließen noch fehlt
    var missingEnd: [String] { endChecklist.filter { !$0.ok && $0.required }.map { $0.label } }
}

// MARK: - Hilfsfunktionen

extension Date {
    var ms: Double { timeIntervalSince1970 * 1000 }
    init(ms: Double) { self.init(timeIntervalSince1970: ms / 1000) }
}

enum Fmt {
    static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = format
        return f
    }
    static let time = make("HH:mm:ss")
    static let clock = make("HH:mm")
    static let dateTime = make("yyyy-MM-dd HH:mm:ss")
    static let day = make("yyyy-MM-dd")
}

/// „2026-12-05“ → „05.12.“ (Datum ohne Jahr, für Dateinamen)
func shortDayLabel(_ iso: String) -> String {
    let parts = iso.split(separator: "-")
    guard parts.count == 3 else { return iso }
    return "\(parts[2]).\(parts[1])."
}

func timeString(_ ms: Double?) -> String {
    guard let ms = ms else { return "" }
    return Fmt.time.string(from: Date(ms: ms))
}

func dateTimeString(_ ms: Double?) -> String {
    guard let ms = ms else { return "" }
    return Fmt.dateTime.string(from: Date(ms: ms))
}

func durationString(_ ms: Double) -> String {
    let s = max(0, Int(ms / 1000))
    return String(format: "%02d:%02d", s / 60, s % 60)
}

func signedText(_ v: Int?) -> String {
    guard let v = v else { return "–" }
    return v > 0 ? "+\(v)" : "\(v)"
}

/// Zahl aus Texteingabe lesen, Komma oder Punkt als Dezimalzeichen.
/// Einheiten wie „°C“ oder „%“ und Leerzeichen werden ignoriert („21,5 °C“ → 21.5).
func parseNumber(_ s: String) -> Double? {
    let cleaned = s
        .replacingOccurrences(of: ",", with: ".")
        .replacingOccurrences(of: "°C", with: "")
        .replacingOccurrences(of: "°", with: "")
        .replacingOccurrences(of: "%", with: "")
        .trimmingCharacters(in: .whitespaces)
    return Double(cleaned)
}

/// Thermal Sensation einer Bewertung als Text („+2“, „×“ bei übersprungen, „–“ wenn nicht vorhanden)
func sensationText(_ r: Rating?) -> String {
    guard let r = r else { return "–" }
    if r.skipped == true { return "×" }
    return signedText(r.sensation)
}

struct Warning: Hashable {
    let text: String
    let danger: Bool
}

func warnings(for r: Run) -> [Warning] {
    var out: [Warning] = []
    for (value, name) in [(r.roomTempStart, "Start"), (r.roomTempEnd, "Ende")] {
        guard let t = parseNumber(value) else { continue }
        if t < 0 || t > 30 {
            out.append(Warning(text: "Raumtemperatur \(name) \(value) °C: Sicherheitsgrenze (0–30 °C) überschritten! Versuch so nicht durchführen.", danger: true))
        } else if t < 8 {
            out.append(Warning(text: "Raumtemperatur \(name) \(value) °C ist sehr kalt: nur mit Absprache der Eltern oder des Betreuers. Danach trockene, warme Kleidung bereithalten. Bei Frösteln oder Schwindel sofort abbrechen.", danger: false))
        } else if t < r.condition.minTemp - 1 || t > r.condition.maxTemp + 1 {
            out.append(Warning(text: "Raumtemperatur \(name) \(value) °C liegt außerhalb des Zielbereichs \(r.condition.target). Trotzdem den tatsächlichen Wert notieren.", danger: false))
        }
    }
    if let h = parseNumber(r.humidity), h < 0 || h > 100 {
        out.append(Warning(text: "Luftfeuchtigkeit muss zwischen 0 und 100 % liegen.", danger: false))
    }
    if r.condition == .warm {
        out.append(Warning(text: "Warm selbst erzeugen (Heizung/Heizlüfter oder Auto mit Heizung) auf ca. 30 °C, aber nie darüber. Keine Sauna, heiße Dusche oder Dampf. Tatsächlich gemessene Temperatur notieren.", danger: false))
    }
    return out
}

// MARK: - Darstellung

extension Condition {
    /// SF-Symbol für die Bedingung
    var icon: String {
        switch self {
        case .kalt: return "snowflake"
        case .angenehm: return "leaf.fill"
        case .warm: return "flame.fill"
        }
    }
}

struct FeelingPoint: Identifiable {
    let minute: Int
    let value: Int
    var id: Int { minute }
}

extension Run {
    var phaseTitle: String {
        switch phase {
        case .setup: return "Vorbereitung"
        case .rest: return "Ruhemessung läuft"
        case .afterRest: return "Bereit für den Sport"
        case .sport: return "Sport läuft"
        case .ready: return "Ab in den Messbereich"
        case .recovery: return "Messung läuft"
        case .done: return "Abgeschlossen"
        case .aborted: return "Abgebrochen"
        }
    }

    /// Schritt in der Anzeige: 0 Sensor, 1 Ruhe, 2 Sport, 3 Messung, 4 Fertig (5 = alles erledigt)
    var stepIndex: Int {
        switch phase {
        case .setup: return 0
        case .rest: return 1
        case .afterRest, .sport: return 2
        case .ready, .recovery: return 3
        case .done: return 5
        case .aborted: return 0
        }
    }

    /// Bewertete Zeitpunkte nach Zeitpunkt 0 für eine Skala (ohne Ruhe, ohne übersprungene)
    func points(for kind: ScaleKind) -> [FeelingPoint] {
        ratingSlots.compactMap { s -> FeelingPoint? in
            guard let v = kind.value(of: ratings[String(s)]) else { return nil }
            return FeelingPoint(minute: s, value: v)
        }
    }

    var displayDate: String {
        guard let d = Fmt.day.date(from: date) else { return date }
        return Fmt.german.string(from: d)
    }
}

extension Fmt {
    static let german: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.dateFormat = "EE, d. MMM yyyy"
        return f
    }()
}

/// Farbe für Thermal Sensation: −4 violett-blau … 0 grau … +4 rot. Auf den Farben steht schwarze Schrift.
func sensationColor(_ v: Int?) -> Color {
    guard let v = v else { return Color.secondary.opacity(0.25) }
    switch v {
    case ...(-4): return Color(red: 0.45, green: 0.40, blue: 1.00)
    case -3: return Theme.blue
    case -2: return Color(red: 0.10, green: 0.72, blue: 1.00)
    case -1: return Color(red: 0.35, green: 0.88, blue: 0.90)
    case 0: return Color(red: 0.56, green: 0.56, blue: 0.60)
    case 1: return Theme.amber
    case 2: return Color(red: 1.00, green: 0.60, blue: 0.20)
    case 3: return Theme.coral
    default: return Color(red: 1.00, green: 0.20, blue: 0.40)
    }
}

/// Farbe für Thermal Comfort: 0 grün … 4 rot
func comfortColor(_ v: Int?) -> Color {
    guard let v = v else { return Color.secondary.opacity(0.25) }
    switch v {
    case ...0: return Theme.mint
    case 1: return Color(red: 0.70, green: 0.90, blue: 0.30)
    case 2: return Theme.amber
    case 3: return Color(red: 1.00, green: 0.55, blue: 0.20)
    default: return Color(red: 1.00, green: 0.20, blue: 0.40)
    }
}

func scaleColor(_ kind: ScaleKind, _ v: Int?) -> Color {
    switch kind {
    case .sensation: return sensationColor(v)
    case .comfort: return comfortColor(v)
    }
}
