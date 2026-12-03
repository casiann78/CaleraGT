# Messprotokoll-App

Eine einzelne HTML-Datei (`index.html`), mit der während eines Versuchs alle Protokolldaten eingetragen werden. Sie braucht keine Installation und keine Internetverbindung.

Messgerät: **CORE Sensor** von greenTEG. Die Gefühlsskalen folgen **ISO 10551:2019** (bereitgestellt von greenTEG).

## Was die App macht

- **Pflichtfelder** pro Durchlauf (mit * markiert): Bedingung, Durchlauf-Nr., Datum, Uhrzeit, Sensorposition (vorbelegt mit „links, etwas seitlich unterhalb der Brust“), Kleidung (immer gleich, wird vom letzten Durchlauf übernommen), Raumtemperatur Start und Ende, Luftfeuchtigkeit. Die Ruhemessung lässt sich erst starten, wenn alles außer der Raumtemperatur am Ende ausgefüllt ist, und der Durchlauf lässt sich erst abschließen, wenn auch diese eingetragen ist. Optional: Training, Ort, Name der Sensor-CSV, Notizen.
- **Klare Anweisung:** Oben im Durchlauf steht groß, was du jetzt tun sollst. Fehlen Pflichtangaben, steht dort genau, welche. Ein Tipp auf den Eintrag springt zum Feld. Der Knopf bleibt gesperrt und nennt den Grund.
- **Ablauf mit Uhrzeiten**: **Sensor anlegen** (ca. 15 Min. vor dem Versuch, die ersten ca. 5 Min. werden bei der Auswertung verworfen) → Ruhemessung → Sport → **Zeitpunkt 0 bestätigen** → 30 Min. Messung.
- **Gefühl getrennt erfassen**, bei Ruhe, 0, 5, 10, 15, 20, 25 und 30 Min., jeweils in zwei Schritten:
  1. **Thermal Sensation** („Ich fühle mich …“): +4 sehr heiß, +3 heiß, +2 warm, +1 leicht warm, 0 neutral, −1 leicht kühl, −2 kühl, −3 kalt, −4 sehr kalt
  2. **Thermal Comfort** („Ich finde es …“): angenehm, leicht unangenehm, unangenehm, sehr unangenehm, extrem unangenehm (in den Daten 0 bis 4)
- **Erinnerung nach Zeitpunkt 0**: bei 0, 5, 10, 15, 20, 25 und 30 Min. öffnet sich die Bewertung. Ton und Vibration wiederholen sich alle 5 s, bis bewertet wurde. Verspätungen werden in Sekunden mitgespeichert.
- **Warnungen**: Raumtemperatur außerhalb des Zielbereichs oder außerhalb der Sicherheitsgrenze 8–30 °C. Warm (ca. 30 °C) liegt an der Obergrenze, alles darüber wird als Sicherheitsverstoß markiert.
- **Abbrechen** (z. B. bei Schwindel) und **Ausreißer markieren** mit Begründung. Nichts wird stillschweigend gelöscht.
- **Fortschritt**: wie viele Durchläufe pro Bedingung fertig sind (Ziel: 3)
- **Export**:
  - `protokoll_durchlaeufe_<datum>.csv`: eine Zeile pro Durchlauf (inkl. `sensor_on`, Sensation und Comfort je Zeitpunkt)
  - `protokoll_gefuehlswerte_<datum>.csv`: eine Zeile pro Bewertung mit `sensation` und `comfort` (gut für Korrelationen)
  - `protokoll_sicherung_<datum>.json`: komplette Sicherung, lässt sich wieder laden
  - `gefuehlswerte_diagramme_<datum>.xlsx`: Excel-Datei mit Tabellen und echten, bearbeitbaren Diagrammen für Sensation und Comfort (für Excel und Numbers), sobald mindestens ein Durchlauf abgeschlossen ist

CSV-Format: Komma als Trennzeichen, Punkt als Dezimalzeichen, Zeiten als `YYYY-MM-DD hh:mm:ss` (Uhrzeit des Handys). Genaue Spalten siehe [`protokolle/README.md`](../protokolle/README.md).

## Benutzung

1. Auf dem Handy den Link zur App öffnen: https://claude.ai/artifact/8gHjqs699M9vtBFhQ2VKJZ
   (nur mit dem eigenen claude.ai-Konto sichtbar). Alternativ `index.html` direkt im Browser öffnen.
2. Vor dem ersten Versuch einmal **„🔔 Ton testen“** drücken und den Ton laut stellen.
3. Während der 30-Min.-Messung **App geöffnet und Bildschirm an lassen**. Die App versucht, den Bildschirm automatisch wach zu halten. Wenn das Handy gesperrt ist, können Browser die Erinnerung verzögern.
4. Nach jedem Versuch die CSV-Dateien exportieren und in `protokolle/` ins Repository legen.

## Wo die Daten gespeichert werden

- **Über den claude.ai-Link:** in der Datenbank des Artifacts (ein Eintrag pro Durchlauf unter `runs_v2/`). Die Daten sind auf allen Geräten verfügbar, auf denen man mit demselben Konto angemeldet ist, und Claude kann sie für die Auswertung direkt lesen. Zusätzlich gibt es eine Kopie im Browser.
- **Lokal geöffnete `index.html`:** nur im Browser auf diesem Gerät (localStorage). Wenn Browserdaten gelöscht werden, sind sie weg.

In beiden Fällen nach jedem Versuch die CSV-Dateien exportieren und ins Repository legen.

**Alte Testdaten:** Die Version mit der Skala −3 bis +3 hat ihre Daten unter anderen Namen gespeichert (`jufo-calera-protokoll-v1` bzw. `runs/`). Die neue App liest diese nicht ein und löscht sie auch nicht, damit sich die alte und die neue Skala nie vermischen. Alte JSON-Sicherungen lassen sich nicht laden.

## Wichtig

- Die Uhr des Handys und die Uhr des CORE Sensors können voneinander abweichen. Vor dem Versuch beide vergleichen und die Abweichung unter „Notizen“ eintragen, damit Zeitpunkt 0 und das Anlegen des Sensors später in den Sensordaten richtig gefunden werden.
- Vertippt? Nicht nachträglich ändern, sondern unter „Notizen“ vermerken.
