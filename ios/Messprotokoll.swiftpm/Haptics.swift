import SwiftUI

/// Haptisches Feedback: kurze, leise Rückmeldungen beim Antippen, Auswählen und Abschließen.
/// Alle Aufrufe gehören auf den Hauptthread (also aus Knöpfen und Ansichten).
enum Haptics {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let soft = UIImpactFeedbackGenerator(style: .soft)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)
    private static let selection = UISelectionFeedbackGenerator()
    private static let notification = UINotificationFeedbackGenerator()

    /// Leichtes Tippen: Knopf gedrückt
    static func tap() {
        light.impactOccurred()
    }

    /// Weiches Klopfen: ein Schritt weiter (z. B. Ruhemessung gestartet)
    static func step() {
        soft.impactOccurred()
    }

    /// Kräftiger Schlag: großer Moment (Zeitpunkt 0 bestätigt)
    static func strong() {
        heavy.impactOccurred()
    }

    /// Feiner Klick: Auswahl geändert
    static func select() {
        selection.selectionChanged()
    }

    /// Doppeltes Klopfen: gespeichert, abgeschlossen
    static func success() {
        notification.notificationOccurred(.success)
    }

    /// Mahnung: Bewertung fällig, abgebrochen, gelöscht
    static func warning() {
        notification.notificationOccurred(.warning)
    }
}
