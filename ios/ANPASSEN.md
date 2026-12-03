# App selbst ändern (Xcode)

So änderst du die iPhone-App und lädst sie wieder aufs Handy:

1. `ios/Messprotokoll.swiftpm` in Xcode öffnen (Doppelklick im Finder).
2. Links in der Dateiliste die Datei anklicken, im Code ändern, speichern (⌘S).
3. iPhone anschließen, als Ziel wählen, **▶** klicken. Die gespeicherten Durchläufe bleiben erhalten.
4. Zeigt Xcode rote Fehler, hilft ein Screenshot der Meldung.

Wichtig: Nach einer Änderung an Skalen, Zeitpunkten oder Spalten auch `app/index.html` und die Skripte in `analyse/` anpassen, sonst passen Web-App, iPhone-App und Auswertung nicht mehr zusammen. Bei Änderungen an den Skalen vorher mit dem Team abstimmen und nicht mitten in der Messreihe ändern, sonst sind die Durchläufe nicht vergleichbar.

## Wo steht was?

| Was | Datei | Stelle |
|---|---|---|
| Messdauer, Bewertungszeitpunkte (0, 5 … 30) | `Model.swift` | oben: `ratingSlots`, `measureMinutes` |
| Einschwingzeit (5 Min.), Sensor-Vorlauf (15 Min.) | `Model.swift` | oben: `settleMinutes`, `sensorLeadMinutes` |
| Ziel-Durchläufe pro Bedingung | `Model.swift` | oben: `targetRuns` |
| Sensorposition (Vorgabe) | `Model.swift` | oben: `defaultSensorPosition` |
| Fragen und Stufen der Skalen | `Model.swift` | `sensationScale`, `comfortScale`, `sensationQuestion`, `comfortQuestion` |
| Zieltemperaturen und Farben je Bedingung | `Model.swift` | `enum Condition` (`target`, `minTemp`, `maxTemp`, `color`) |
| Sicherheitsgrenzen 8–30 °C, Warnungen | `Model.swift` | `warnings(for:)` |
| Pflichtfelder | `Model.swift` | `startChecklist`, `endChecklist` |
| Luftfeuchtigkeit nur empfehlen statt verlangen | `Model.swift` | oben: `humidityRequired` auf `false` setzen (in der Web-App `HUMIDITY_REQUIRED` in `app/index.html`) |
| Große Anweisung „Jetzt: …“ im Ablauf | `RunView.swift` | `instruction(for:)` |
| Eingabe der Angaben Schritt für Schritt | `FieldWizardView.swift` | ganze Datei |
| Farben, Knöpfe, Karten, Überschriften | `Theme.swift`, `Components.swift` | `Theme.blue`, `Theme.mint`, `Theme.coral`, `PillButtonStyle`, `BigHeading`, `CardBackground` |
| Farben der Bewertungsstufen | `Model.swift` | `sensationColor`, `comfortColor` |
| Dunkel, Hell oder System | `MessprotokollApp.swift` | `scheme` (Standard: dunkel) |
| Haptik (welches Gefühl wann) | `Haptics.swift`, `Store.swift`, `Theme.swift` | `Haptics.tap/step/strong/select/success/warning`; die Aufrufe stehen in den Funktionen von `Store.swift` und in den Knopfstilen in `Theme.swift` |
| Eingabefelder (Kopfdaten) | `RunView.swift` | `detailsForm` |
| Texte und Knöpfe im Ablauf | `RunView.swift` | `phaseCard`, `primaryAction` |
| Bewertungs-Bildschirm | `RatingView.swift` | ganze Datei |
| Erinnerungen (Text, Nachfass nach 1 und 2 Min.) | `Store.swift` | `scheduleReminders` |
| CSV-Spalten | `Store.swift` | `runsCSV`, `ratingsCSV` |
| Excel-Datei mit Diagrammen | `XlsxExport.swift` | `xlSlots` (Zeitpunkte) und Blätter |
| Diagramme in der App | `Components.swift`, `AnalysisView.swift` | `FeelingChart`, `MeanChart` |
| Startseite, Einstellungen | `HomeView.swift` | |
| App-Name, Version, Bundle-ID | `Package.swift` | `displayVersion`, `bundleIdentifier` (nicht ändern, sonst entsteht eine zweite App) |

Ändert sich `ratingSlots`, müssen auch `xlSlots` in `XlsxExport.swift`, `SLOTS` und `XL_SLOTS` in `app/index.html` sowie `SLOT_ORDER` in `analyse/gefuehlswerte.py` und `analyse/excel_export.py` angepasst werden.

## Web-App

`app/index.html` ist eine einzelne Textdatei. Die Einstellungen stehen im Abschnitt `// ---------- Konstanten ----------` ganz oben im Skript (`SLOTS`, `CONDITIONS`, `SENSATION_SCALE`, `COMFORT_SCALE`, `DEFAULT_SENSOR_POSITION`). Die Datei lässt sich in jedem Texteditor ändern und direkt im Browser testen.
