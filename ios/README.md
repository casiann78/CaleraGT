# Messprotokoll als iPhone-App

Dieselbe Messprotokoll-App wie `app/index.html`, aber als echte iPhone-App. Der wichtigste Unterschied: Die Erinnerungen bei 5, 10, 15, 20, 25 und 30 Min. kommen als **Mitteilung, auch wenn das Handy gesperrt ist**. Wird nicht bewertet, kommt nach 1 und 2 Minuten noch einmal eine Erinnerung.

Messgerät: **CORE Sensor** von greenTEG. Gefühlsskalen: **Thermal Sensation** und **Thermal Comfort** nach **ISO 10551:2019** (bereitgestellt von greenTEG), getrennt erfasst. Messdauer: 30 Min. nach Zeitpunkt 0.

Die App braucht keinen App Store. Sie wird mit Xcode direkt vom Mac auf das eigene iPhone installiert.

## Was du brauchst

- Mac mit **Xcode** (kostenlos im Mac App Store, Version 15 oder neuer)
- iPhone mit iOS 16 oder neuer und USB-Kabel
- eine Apple-ID (die normale reicht, kein bezahltes Entwicklerkonto nötig)

## Installieren (einmalig)

1. Repository auf den Mac holen (oder als ZIP von GitHub laden und entpacken).
2. Im Finder den Ordner `ios/Messprotokoll.swiftpm` doppelklicken. Xcode öffnet das Projekt.
3. Xcode › Einstellungen › Accounts: mit der Apple-ID anmelden.
4. Links im Projekt auf „Messprotokoll“ klicken, dann den Reiter **Signing & Capabilities** öffnen und bei **Team** die eigene Apple-ID („Personal Team“) wählen.
   - Meldet Xcode, dass die Bundle-ID vergeben ist: in `Package.swift` bei `bundleIdentifier` z. B. `de.deinname.messprotokoll` eintragen.
5. iPhone per Kabel anschließen, entsperren und „Diesem Computer vertrauen“ bestätigen.
6. Auf dem iPhone **Entwicklermodus** einschalten: Einstellungen › Datenschutz & Sicherheit › Entwicklermodus (danach Neustart).
7. In Xcode oben das iPhone als Ziel auswählen und auf ▶ (Run) klicken.
8. Beim ersten Start auf dem iPhone: Einstellungen › Allgemein › VPN und Geräteverwaltung › Entwickler-App › „Vertrauen“.
9. App öffnen und **Mitteilungen erlauben**.

Mit einer kostenlosen Apple-ID läuft die App **7 Tage**. Danach einfach Schritt 7 wiederholen (iPhone anschließen, ▶ klicken). Die Daten bleiben dabei erhalten. Mit einem bezahlten Entwicklerkonto (99 $/Jahr) hält sie 1 Jahr.

## Aufbau der App

- **Übersicht:** Fortschritt pro Bedingung (Ziel 3 Durchläufe), Knöpfe für einen neuen Durchlauf, Liste aller Durchläufe mit farbigen Werten der Thermal Sensation.
- **Durchlauf:** Reiter „Ablauf“ (Schrittanzeige Start → Ruhe → Sport → Messung → Fertig, Uhr, Messring über 30 Min., Gefühlsverlauf als Diagramm für Sensation oder Comfort), „Kopfdaten“ (Pflichtfelder mit *) und „Notizen“. Unten steht immer der Knopf für den nächsten Schritt. Die Ruhemessung lässt sich erst starten, wenn die Pflichtfelder ausgefüllt sind, der Durchlauf erst abschließen, wenn auch die Raumtemperatur am Ende eingetragen ist.
- **Klarer Ablauf:** Oben im Ablauf steht immer groß, was du jetzt tun sollst („Jetzt: ruhig sitzen“). Fehlen Angaben, steht dort genau, welche. „Jetzt eintragen“ führt dich Schritt für Schritt durch die fehlenden Angaben (eine Frage pro Bildschirm mit Fortschrittsleiste). Der Knopf unten bleibt grau, bis alles da ist, und sagt, was noch fehlt.
- **Darstellung:** Die App ist standardmäßig komplett schwarz mit wenigen satten Farben (Kalt blau, Angenehm grün, Warm rot). Unter Zahnrad › Darstellung lässt sich auf „Hell“ oder „System“ umschalten.
- **Haptik:** Die App gibt kurze Rückmeldungen am iPhone: leichtes Tippen bei Knöpfen, feiner Klick bei Auswahl, weiches Klopfen bei Schritten, ein kräftiger Schlag bei Zeitpunkt 0, Erfolgs-Signal beim Speichern und Abschließen, Mahnung bei fälliger Bewertung. Das funktioniert nur auf einem echten iPhone und wenn unter Einstellungen › Töne & Haptik die Systemhaptik an ist.
- **Sensor:** Er wird schon getragen und zeichnet durchgehend auf. Die App hat deshalb keinen Schritt „Sensor anlegen“ und keine Einschwingzeit mehr.
- **Bewertung** in zwei Schritten bei Ruhe, 0, 5, 10, 15, 20, 25 und 30 Min.: erst Thermal Sensation („Ich fühle mich …“, −4 bis +4), dann Thermal Comfort („Ich finde es …“, angenehm bis extrem unangenehm).
- **Einstellungen** (Zahnrad): Status der Mitteilungen, Test-Erinnerung, Export und Import, Sicherheitsregeln.
- **Auswertung** (Diagramm-Symbol oben links): Gefühlsverlauf aller abgeschlossenen Durchläufe als Mittelwert ± Standardabweichung pro Bedingung, wahlweise für Thermal Sensation oder Thermal Comfort, Tabelle mit n. Mit „Diagramm als Bild teilen“ als PNG-Datei speichern (z. B. in „Dateien“ oder per AirDrop an den Mac). Auch das Diagramm eines einzelnen Durchlaufs lässt sich so teilen.

## Vor jedem Versuch

- In den Einstellungen „Test-Erinnerung in 10 Sekunden“ drücken und das iPhone sperren. Kommt die Mitteilung mit Ton, ist alles bereit.
- **Stummschalter aus** und **Fokus / Nicht stören aus**, sonst ist die Erinnerung lautlos (sie vibriert dann nur).
- Lautstärke hoch.
- Uhrzeit von iPhone und CORE Sensor vergleichen und die Abweichung unter „Notizen“ eintragen.

## Daten

- Gespeichert wird in der App auf dem iPhone (`protokoll_v2.json`). Die Datei der alten Version (`protokoll.json`, Skala −3 bis +3) wird nicht mehr gelesen, aber auch nicht gelöscht, damit sich die Skalen nie vermischen. Alte JSON-Sicherungen lassen sich nicht laden.
- **Fürs Projekt:** Zahnrad oben rechts › „Fürs Projekt: Dateien teilen“. Das gibt pro abgeschlossenem Durchlauf zwei Excel-Dateien (Thermal Sensation und Thermal Comfort), jeweils mit Tabelle (Ruhe, 0 bis 30 Min.), Angaben zum Versuch und bearbeitbarem Diagramm. Die Dateinamen haben das Datum ohne Jahr, die Bedingung und die Nummer: `05.12. Angenehm #3 Sensation.xlsx`. Bei 2 Durchläufen sind es 4 Dateien. Abgebrochene Durchläufe sind nicht dabei.
- Export: Zahnrad oben rechts › „Excel-Datei mit Diagrammen teilen“ (nur die xlsx-Datei) oder „Alle Dateien teilen“, dann z. B. per AirDrop an den Mac und in `protokolle/` ablegen.
- Für Diagramme in **Numbers oder Excel** enthält „Alle Dateien teilen“ zusätzlich je Skala `diagramm_mittelwerte_<skala>_<datum>.csv` (Mittelwert, SD und n pro Bedingung und Zeitpunkt) und `diagramm_einzelne_durchlaeufe_<skala>_<datum>.csv` (eine Spalte pro Durchlauf), mit `<skala>` = `sensation` oder `comfort`. Alle im deutschen Format (Semikolon, Dezimalkomma). Datei öffnen, die Spalten „Zeitpunkt“, „Kalt“, „Angenehm“, „Warm“ markieren und ein Liniendiagramm einfügen.
- Der Export enthält außerdem `gefuehlswerte_diagramme_<datum>.xlsx`: eine Excel-Datei mit vier Blättern (Sensation und Comfort, je Mittelwerte und Durchläufe) und **echten, bearbeitbaren Diagrammen**. Sie lässt sich in Excel und Numbers öffnen. Sie entsteht erst, wenn mindestens ein Durchlauf abgeschlossen ist.
- Spalten der CSV-Dateien: siehe [`protokolle/README.md`](../protokolle/README.md).
- Die JSON-Sicherung hat dasselbe Format wie in der Web-App. Daten aus der Web-App lassen sich mit „Sicherung (JSON) laden“ übernehmen.

## Hinweis

Die Umstellung auf Sensation/Comfort und 30 Minuten wurde ohne Mac geschrieben und konnte deshalb noch nicht kompiliert werden. Zeigt Xcode beim Bauen einen Fehler, die Meldung an Claude weitergeben.

Die Bundle-ID in `Package.swift` (`de.jufo.calera.messprotokoll`) bleibt absichtlich unverändert. Würde man sie ändern, installiert Xcode die App als zweite, neue App neben der alten, statt sie zu aktualisieren.
