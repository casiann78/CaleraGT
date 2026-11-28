"""
Excel-Datei mit echten (bearbeitbaren) Diagrammen der Gefühlswerte.

Liest den neuesten Export „protokoll_gefuehlswerte_<datum>.csv“ aus protokolle/
und schreibt data/processed/gefuehlswerte_diagramme.xlsx mit vier Blättern,
je Skala (Thermal Sensation, Thermal Comfort nach ISO 10551:2019) getrennt:

  Sensation Mittelwerte   Tabelle (Mittelwert, SD, n pro Bedingung) + Liniendiagramm
  Sensation Durchläufe    Tabelle (eine Spalte pro Durchlauf) + ein Liniendiagramm pro Bedingung
  Comfort Mittelwerte     wie oben, für Thermal Comfort
  Comfort Durchläufe      wie oben, für Thermal Comfort

Die Diagramme sind keine Bilder: In Excel oder Numbers lassen sie sich anklicken
und ändern (Farben, Titel, Achsen), und sie passen sich an, wenn Werte in der
Tabelle geändert werden.

Berücksichtigt werden wie in gefuehlswerte.py nur abgeschlossene Durchläufe
ohne Ausreißer-Markierung; ausgeschlossene werden in der Konsole aufgelistet.

Aufruf (im Hauptordner des Repositorys):
    python analyse/excel_export.py
    python analyse/excel_export.py protokolle/protokoll_gefuehlswerte_2026-12-01.csv
"""

import sys
from pathlib import Path

from openpyxl import Workbook
from openpyxl.chart import LineChart, Reference
from openpyxl.styles import Font

from gefuehlswerte import (CONDITIONS, MEASURE_MIN, PROCESSED_DIR, ROOT, SCALES, SOURCE,
                           find_newest_export, load_ratings, split_valid, summarize)

# Ruhe steht als letzte Zeile, damit die Diagramme nur die Zeilen 0–30 Min. verwenden
SLOT_ORDER = ["0", "5", "10", "15", "20", "25", "30", "rest"]
N_POINTS = len(SLOT_ORDER) - 1          # Zeitpunkte im Diagramm (ohne Ruhe)
LAST_CHART_ROW = N_POINTS + 1           # Zeile 1 = Überschriften, Zeilen 2 … 8 = 0 bis 30 Min.
X_TITLE = "Zeit nach dem Sport [min]"
REST_NOTE = f"Die Diagramme zeigen 0–{MEASURE_MIN} Min. nach dem Sport. Der Ruhewert steht nur in der Tabelle."


def slot_label(minute: str) -> str:
    return "Ruhe" if minute == "rest" else f"{minute} Min."


def make_chart(title: str, scale: dict) -> LineChart:
    chart = LineChart()
    chart.title = title
    chart.height = 9
    chart.width = 17
    chart.y_axis.title = scale["ylabel"]
    chart.x_axis.title = X_TITLE
    chart.y_axis.scaling.min = scale["ymin"]
    chart.y_axis.scaling.max = scale["ymax"]
    chart.y_axis.majorUnit = 1
    chart.x_axis.tickLblPos = "low"    # Beschriftung der x-Achse unten statt auf der Nulllinie
    chart.x_axis.delete = False        # Achsen anzeigen (sonst blendet openpyxl sie aus)
    chart.y_axis.delete = False
    chart.legend.position = "b"
    return chart


def style_series(series, color: str) -> None:
    """Linie und Punkte in der Farbe der Bedingung (ohne '#')."""
    rgb = color.lstrip("#").upper()
    series.graphicalProperties.line.solidFill = rgb
    series.graphicalProperties.line.width = 28000
    series.marker.symbol = "circle"
    series.marker.size = 7
    series.marker.graphicalProperties.solidFill = rgb
    series.marker.graphicalProperties.line.solidFill = rgb
    series.smooth = False


def set_widths(ws) -> None:
    """Spalten so breit, dass die Überschriften lesbar sind."""
    for cell in ws[1]:
        ws.column_dimensions[cell.column_letter].width = max(12, len(str(cell.value)) + 3)


def write_notes(ws, lines: list[str]) -> int:
    """Hinweise unter die Tabelle schreiben (eine Leerzeile Abstand); gibt die letzte belegte Zeile zurück."""
    row = N_POINTS + 4                                  # Tabelle endet in Zeile N_POINTS + 2 (Ruhe), danach eine Leerzeile
    for line in lines:
        ws.cell(row=row, column=1, value=line)
        row += 1
    return row - 1


def write_means_sheet(ws, summary, valid, scale: dict) -> None:
    labels = [cfg["label"] for cfg in CONDITIONS.values()]
    ws.append(["Zeitpunkt"] + labels + [f"{l} SD" for l in labels] + [f"{l} n" for l in labels])
    by_condition = {key: summary[summary["condition"] == key].set_index("minute") for key in CONDITIONS}
    for minute in SLOT_ORDER:
        row = [slot_label(minute)]
        for column in ("mean", "std", "n"):
            for key in CONDITIONS:
                value = by_condition[key][column].get(minute)
                if column == "n":
                    row.append(0 if value is None else int(value))
                else:
                    row.append(None if value is None or value != value else float(value))
        ws.append(row)
    for cell in ws[1]:
        cell.font = Font(bold=True)
    set_widths(ws)

    n_text = ", ".join(
        f"{cfg['label']} n = {valid[valid['condition'] == key]['run_label'].nunique()}"
        for key, cfg in CONDITIONS.items()
    )
    last = write_notes(ws, [f"Anzahl gültiger Durchläufe: {n_text}", REST_NOTE, SOURCE])

    chart = make_chart(f"{scale['label']}: Mittelwerte", scale)
    chart.add_data(Reference(ws, min_col=2, max_col=4, min_row=1, max_row=LAST_CHART_ROW), titles_from_data=True)
    chart.set_categories(Reference(ws, min_col=1, min_row=2, max_row=LAST_CHART_ROW))
    for series, cfg in zip(chart.series, CONDITIONS.values()):
        style_series(series, cfg["color"])
    ws.add_chart(chart, f"A{last + 2}")


def write_runs_sheet(ws, valid, column: str, scale: dict) -> None:
    rated = valid.dropna(subset=[column])
    columns = []  # (Bedingung, Durchlauf-Nr., Bezeichnung)
    for key, cfg in CONDITIONS.items():
        runs = rated[rated["condition"] == key]
        for run_no in sorted(runs["run_no"].unique()):
            columns.append((key, run_no, f"{cfg['label']} Nr. {run_no}"))

    ws.append(["Zeitpunkt"] + [label for _, _, label in columns])
    for minute in SLOT_ORDER:
        row = [slot_label(minute)]
        for key, run_no, _ in columns:
            match = rated[(rated["condition"] == key) & (rated["run_no"] == run_no) & (rated["minute"] == minute)]
            row.append(None if match.empty else float(match[column].iloc[0]))
        ws.append(row)
    for cell in ws[1]:
        cell.font = Font(bold=True)
    set_widths(ws)
    last = write_notes(ws, [REST_NOTE, SOURCE])

    anchor_row = last + 2
    for key, cfg in CONDITIONS.items():
        cols = [i + 2 for i, (k, _, _) in enumerate(columns) if k == key]
        if not cols:
            continue
        chart = make_chart(f"{scale['label']}: {cfg['label']}, einzelne Durchläufe (n = {len(cols)})", scale)
        chart.add_data(Reference(ws, min_col=cols[0], max_col=cols[-1], min_row=1, max_row=LAST_CHART_ROW),
                       titles_from_data=True)
        chart.set_categories(Reference(ws, min_col=1, min_row=2, max_row=LAST_CHART_ROW))
        for series in chart.series:
            style_series(series, cfg["color"])
        ws.add_chart(chart, f"A{anchor_row}")
        anchor_row += 20


def main() -> None:
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else find_newest_export()
    print(f"Lese {path}")
    valid = split_valid(load_ratings(path))
    if valid.dropna(subset=["sensation", "comfort"], how="all").empty:
        sys.exit("Keine gültigen Bewertungen vorhanden.")

    wb = Workbook()
    wb.remove(wb.active)
    for name, scale in SCALES.items():
        write_means_sheet(wb.create_sheet(f"{scale['short']} Mittelwerte"), summarize(valid, name), valid, scale)
        write_runs_sheet(wb.create_sheet(f"{scale['short']} Durchläufe"), valid, name, scale)

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)
    out = PROCESSED_DIR / "gefuehlswerte_diagramme.xlsx"
    wb.save(out)
    print(f"Excel-Datei mit Diagrammen gespeichert: {out.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
