# CLAUDE.md – Jugend forscht 2027: Wärmefluss und Wärmeempfinden

Diese Datei erklärt Claude Code, worum es in diesem Repository geht und wie hier gearbeitet wird.

## Projekt

Jugend-forscht-Projekt (Bremen, 2027). Wir untersuchen mit einem **CORE Sensor** von greenTEG (gebraucht, Leihgabe):

> Stimmt das gefühlte Warm/Kalt nach dem Sport mit dem gemessenen Wärmefluss überein?

Gemessen wird nach dem Sport in drei Umgebungen:

| Bedingung | Ziel-Temperatur |
|---|---|
| Kalt | ca. 2 °C (draußen) |
| Angenehm | ca. 20–21 °C |
| Warm | ca. 30 °C (selbst erzeugt) |

Immer die **tatsächlich gemessene** Temperatur eintragen. Pro Umgebung mindestens 3 Durchläufe, also mindestens 9 Messungen.

## Gerät und Auslesen

- Sensor: **CORE** von greenTEG (gebraucht, Leihgabe). Es wird nicht mehr mit dem CALERA Research gemessen.
- Ausgelesen wird mit dem **CORE Research Tool** im **Logging Mode** als CSV.
- Wichtige Spalten der CSV:
  - `hf_a0`: Wärmefluss, Rohwert
  - `temp_a0` [mC]: Hauttemperatur in Milligrad Celsius
  - `cbt` [mC]: geschätzte Kerntemperatur in Milligrad Celsius
- Sensorposition: **immer links, etwas seitlich unterhalb der Brust**.

## Ablauf eines Versuchs

1. **Der Sensor wird schon getragen** (Gurt/Pad, auch beim Sport) und zeichnet im Logging Mode durchgehend auf. Es gibt keinen eigenen Schritt „Sensor anlegen“ und keine Einschwingzeit, die verworfen wird.
2. Ruhemessung vor dem Sport (10–15 Min.)
3. Sport (z. B. 30 Min., immer gleiche Intensität)
4. Sofort danach in den Messbereich, das ist **Zeitpunkt 0**
5. **30 Min.** in der Umgebung messen
6. Gefühl alle 5 Min. erfassen, also bei Ruhe, 0, 5, 10, 15, 20, 25 und 30 Min. Dabei **beide Skalen getrennt** abfragen (siehe unten).
   - Nur alle 5 Min. bewerten (nicht jede Minute), damit der Versuch nicht stört. Timer stellen.
   - Immer dieselben zwei Fragen („Ich fühle mich …", „Ich finde es …").
   - Erst bewerten, dann Kurve ansehen. Während des Versuchs nicht auf die Sensor-Kurve schauen.

### Gefühlsskalen (ISO 10551:2019, bereitgestellt von greenTEG)

**Thermal Sensation** („Ich fühle mich …"), 9 Stufen:

| Wert | Bedeutung |
|---|---|
| +4 | sehr heiß |
| +3 | heiß |
| +2 | warm |
| +1 | leicht warm |
| 0 | neutral |
| −1 | leicht kühl |
| −2 | kühl |
| −3 | kalt |
| −4 | sehr kalt |

**Thermal Comfort** („Ich finde es …"), 5 Stufen. Kodierung in den Daten: höher = unangenehmer.

| Wert | Bedeutung |
|---|---|
| 0 | angenehm |
| 1 | leicht unangenehm |
| 2 | unangenehm |
| 3 | sehr unangenehm |
| 4 | extrem unangenehm |

Die frühere Skala von −3 bis +3 entfällt. Daten aus der alten App-Version (Skala −3 bis +3) sind nicht mit den neuen vergleichbar und werden nicht mit ihnen zusammengeführt. Sensation und Comfort werden immer **getrennt** erfasst und ausgewertet.

### Pflichtfelder pro Versuch

Datum, Uhrzeit, Durchlauf-Nr., Sensorposition (immer links, etwas seitlich unterhalb der Brust), Kleidung (immer gleich), Raumtemperatur Start und Ende, Luftfeuchtigkeit.

Optional: Training (Art, Dauer, Intensität), Ort bzw. wie die Temperatur erzeugt wurde, Name der Sensor-CSV, Notizen, Ausreißer-Markierung mit Begründung.

## Warme Umgebung im Herbst/Winter

Warm wird selbst erzeugt: kleines Bad oder Zimmer mit Heizkörper/Heizlüfter (ca. 30 °C) oder geparktes Auto im Freien mit Heizung. Immer die **tatsächlich gemessene** Temperatur notieren. Wichtig ist, dass die drei Stufen deutlich verschieden sind (z. B. 2 °C, 20 °C, 30 °C). Keine Sauna, heiße Dusche oder Dampf. Warm liegt mit ca. 30 °C genau an der Sicherheitsgrenze: nie darüber gehen.

## Repository-Struktur

```
app/            Messprotokoll-App (index.html) zum Eintragen während der Versuche
ios/            dieselbe App als iPhone-App (Messprotokoll.swiftpm, mit Xcode öffnen), Erinnerung auch bei gesperrtem Handy
data/
  raw/          Original-CSV-Dateien vom Sensor (NIE verändern)
  processed/    bereinigte und umgerechnete Daten
protokolle/     ausgefüllte Messprotokolle (CSV-Export der App: Gefühlswerte, Umgebung)
analyse/        Skripte und Notebooks
abbildungen/    erzeugte Diagramme
doku/           Projektbericht, Poster, Notizen
```

## Datenformat und Umrechnung

Die Sensor-CSV enthält Rohwerte. Diese müssen umgerechnet werden:

- **Wärmefluss [W/m²]** = `hf_a0 * 1.953125 / (S0 / 1000)`
  (`S0` = Sensitivität aus dem Header der Datei, in nV/(W/m²))
- **Hauttemperatur [°C]** = `(temp_a0 - Tni_off) / 1000`
  (`Tni_off` steht im Header)
- **Kerntemperatur [°C]** (geschätzt) = `cbt / 1000`, da `cbt` in Milligrad Celsius angegeben ist
- Der Sensor wird vor dem Versuch angelegt und läuft durch. Eine feste Einschwingzeit wird nicht mehr verworfen (Skript: `--settle <Min.>`, Standard 0). Wurde der Sensor doch erst kurz vorher angelegt, im Zweifel mehr Minuten verwerfen und das notieren.
- **Noch zu klären, sobald die erste CORE-CSV vorliegt:** Abtastrate, Format des Zeitstempels, genaue Header-Felder (`S0`, `Tni_off`) und ob die Uhr des Sensors mit der des Handys übereinstimmt. Bis dahin keine Annahmen aus der alten CALERA-Datei übernehmen.

Rohdaten niemals überschreiben, alle Ergebnisse in `data/processed/` oder `abbildungen/` ablegen.

## Regeln für Claude

- **Rohdaten niemals überschreiben.** Alle Ergebnisse in `data/processed/` oder `abbildungen/` ablegen.
- Jede Umrechnung in einem Skript festhalten, damit sie nachvollziehbar und wiederholbar ist.
- Sprache: Code-Kommentare und Doku auf Deutsch, Variablennamen auf Englisch.
- Python bevorzugen (pandas, numpy, matplotlib, scipy, openpyxl; siehe requirements.txt). Keine neuen Pakete ohne Rückfrage.
- Diagramme: Achsen mit Einheiten beschriften, pro Diagramm eine Aussage, gleiche Farben für gleiche Bedingungen (Kalt = blau, Angenehm = grün, Warm = rot). Bei Gefühlsskalen die Quelle angeben (ISO 10551:2019, bereitgestellt von greenTEG).
- Statistik einfach halten: Mittelwerte, Standardabweichung, Korrelation (Pearson/Spearman). Immer die Anzahl der Durchläufe (n) angeben. Sensation und Comfort getrennt auswerten, nie zusammenfassen.
- Nichts beschönigen. Ausreißer und fehlerhafte Messungen markieren und begründen, nicht stillschweigend löschen.
- Bei Unklarheiten zum Versuchsaufbau nachfragen, statt Annahmen zu treffen.

## Typische Aufgaben

- CORE-CSV einlesen, Wärmefluss, Hauttemperatur und Kerntemperatur berechnen
- Zeitpunkt 0 markieren und die Messphase (0–30 Min.) ausschneiden
- Kurven der drei Bedingungen vergleichen
- **Thermal Sensation und Thermal Comfort getrennt** mit dem Wärmefluss korrelieren, auch mit der Änderung des Wärmeflusses
- Optional: Gefühlswerte zusätzlich mit Hauttemperatur und geschätzter Kerntemperatur (`cbt`) vergleichen
- Diagramme für Bericht und Poster erzeugen

## Befehle

```bash
# app/index.html im Browser öffnen: Protokoll während des Versuchs (siehe app/README.md)
python analyse/gefuehlswerte.py                    # Gefühlswerte (Sensation und Comfort): Diagramme + Tabellen (neuester Export in protokolle/)
python analyse/excel_export.py                     # Excel-Datei mit bearbeitbaren Diagrammen (für Excel/Numbers)
python analyse/auswerten.py data/raw/<datei>.csv   # Rohdaten umrechnen (noch nicht angelegt, braucht eine echte CORE-CSV)
python analyse/vergleich.py                         # Gefühl mit Wärmefluss korrelieren (noch nicht angelegt)
```

(Skripte werden im Projektverlauf angelegt. Diese Zeilen bei Änderungen anpassen.)

## Quellen

- Gefühlsskalen (Thermal Sensation, Thermal Comfort): ISO 10551:2019, bereitgestellt von greenTEG.
- Sensor und Auslesen: CORE von greenTEG, CORE Research Tool (Logging Mode).

## Sicherheit

Versuche nur mit Absprache der Eltern oder des Betreuers. Raumtemperatur nicht über 30 °C. Kalt mit ca. 2 °C liegt unter der früheren Grenze von 8 °C und nur mit ausdrücklicher Absprache der Eltern oder des Betreuers: danach trockene, warme Kleidung bereithalten, bei Frösteln oder Schwindel sofort abbrechen. Die App warnt unter 8 °C und sperrt unter 0 °C. Keine Sauna oder kaltes Wasser direkt nach dem Sport. Bei Schwindel oder Frösteln sofort abbrechen.
