"""Umgerechnete CORE-Daten als Excel-Datei mit bearbeitbaren Diagrammen.

Aufruf: python analyse/core_excel.py data/processed/<name>_umgerechnet.csv
Schreibt abbildungen/<name>_diagramme.xlsx (Excel und Numbers).
"""
import sys
from pathlib import Path

import pandas as pd
from openpyxl import Workbook
from openpyxl.chart import Reference, ScatterChart, Series

src = Path(sys.argv[1])
df = pd.read_csv(src)
wb = Workbook()
ws = wb.active
ws.title = "Daten"
ws.append(["Zeit [s]", "Wärmefluss [W/m²]", "Hauttemperatur [°C]"])
for r in df.itertuples():
    ws.append([round(r.t_s, 1), round(r.heat_flux_wm2, 2), round(r.skin_temp_c, 2)])
n = len(df) + 1


def chart(col, title, ytitle, anchor):
    c = ScatterChart()
    c.title = title
    c.style = 2
    c.x_axis.title = "Zeit [s] (die ersten 300 s = Einschwingzeit)"
    c.y_axis.title = ytitle
    c.x_axis.delete = False
    c.y_axis.delete = False
    c.legend = None
    s = Series(Reference(ws, min_col=col, min_row=2, max_row=n),
               Reference(ws, min_col=1, min_row=2, max_row=n))
    s.marker.symbol = "none"
    c.series.append(s)
    c.width, c.height = 22, 10
    ws.add_chart(c, anchor)


chart(2, "Wärmefluss", "Wärmefluss [W/m²]", "E2")
chart(3, "Hauttemperatur", "Hauttemperatur [°C]", "E23")
out = Path("abbildungen") / (src.stem.replace("_umgerechnet", "") + "_diagramme.xlsx")
wb.save(out)
print(out)
