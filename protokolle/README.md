# Messprotokolle

Hier liegen die CSV-Dateien, die die Messprotokoll-App (`app/` und `ios/`) nach jedem Versuch exportiert. Jeder Export enthält **alle** Durchläufe, die neueste Datei ist also immer die vollständige. Die Auswertungsskripte in `analyse/` lesen die neueste Datei.

Messgerät: CORE Sensor von greenTEG. Gefühlsskalen nach ISO 10551:2019, bereitgestellt von greenTEG.

## `protokoll_durchlaeufe_<datum>.csv`

Eine Zeile pro Durchlauf.

| Spalte | Bedeutung |
|---|---|
| `condition` | `kalt`, `angenehm` oder `warm` |
| `run_no`, `date`, `time` | Durchlauf-Nr., Datum, Uhrzeit (Pflicht) |
| `room_temp_start_c`, `room_temp_end_c` | Raumtemperatur in °C, tatsächlich gemessen (Pflicht) |
| `humidity_pct` | Luftfeuchtigkeit in % (Pflicht) |
| `sensor_position` | Sensorposition, immer links, etwas seitlich unterhalb der Brust (Pflicht) |
| `clothing` | Kleidung, immer gleich (Pflicht) |
| `training`, `location`, `sensor_file`, `notes` | optional |
| `sensor_on` | Zeitpunkt, an dem der Sensor angelegt wurde (die ersten ca. 5 Min. danach werden bei der Auswertung verworfen) |
| `rest_start`, `rest_end`, `sport_start`, `sport_end`, `t0` | Zeitstempel der Phasen, `t0` ist Zeitpunkt 0 |
| `sensation_rest`, `sensation_0` … `sensation_30` | Thermal Sensation, −4 bis +4 |
| `comfort_rest`, `comfort_0` … `comfort_30` | Thermal Comfort, 0 bis 4 |
| `status` | `done`, `aborted` oder `incomplete` |
| `abort_reason`, `outlier`, `outlier_reason` | Abbruchgrund, Ausreißer-Markierung (1/0) mit Begründung |

Zeiten im Format `YYYY-MM-DD hh:mm:ss` (Uhrzeit des Handys). Leere Felder bedeuten: nicht erreicht, nicht bewertet oder nicht ausgefüllt.

## `protokoll_gefuehlswerte_<datum>.csv`

Eine Zeile pro Bewertung (lang), gut für Korrelationen.

| Spalte | Bedeutung |
|---|---|
| `condition`, `run_no`, `date` | wie oben |
| `minute` | `rest`, `0`, `5`, `10`, `15`, `20`, `25` oder `30` (Minuten nach Zeitpunkt 0) |
| `sensation` | Thermal Sensation („Ich fühle mich …“): +4 sehr heiß, +3 heiß, +2 warm, +1 leicht warm, 0 neutral, −1 leicht kühl, −2 kühl, −3 kalt, −4 sehr kalt |
| `comfort` | Thermal Comfort („Ich finde es …“): 0 angenehm, 1 leicht unangenehm, 2 unangenehm, 3 sehr unangenehm, 4 extrem unangenehm |
| `rated_at`, `delay_s` | Uhrzeit der Bewertung und Verspätung gegenüber dem Soll-Zeitpunkt in Sekunden |
| `skipped` | 1, wenn der Zeitpunkt als „nicht bewertet“ übersprungen wurde |
| `status`, `outlier` | wie oben |

Sensation und Comfort werden immer getrennt ausgewertet.

## Alte Exporte

Exporte der früheren App-Version (Skala −3 bis +3, 20 Min., Spalte `feel`) sind mit den neuen nicht vergleichbar. Sie gehören nicht in diesen Ordner und werden von den Skripten abgelehnt.
