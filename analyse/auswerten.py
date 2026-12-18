"""CORE-CSV (Logging Mode) umrechnen.

Aufruf:
  python analyse/auswerten.py data/raw/<datei>.csv [--t0 HH:MM:SS]

Liest die Rohdatei (wird nie verändert), rechnet um und schreibt
  data/processed/<name>_umgerechnet.csv   und   abbildungen/<name>_verlauf.png

Umrechnung (siehe CLAUDE.md):
  Wärmefluss [W/m²]  = hf_a0 * 1.953125 / (S0 / 1000)
  Hauttemperatur [°C] = (temp_a0 - Tni_off) / 1000
  Kerntemperatur [°C] = cbt / 1000
Der Sensor wird schon vor dem Versuch getragen: Standard ist keine Einschwingzeit (--settle 0).
Mit --settle <Min.> lassen sich die ersten Minuten der Aufzeichnung trotzdem als Einschwingzeit markieren.
Mit --t0 (Uhrzeit laut Spalte "time") wird zusätzlich die Messphase 0-30 Min. markiert.
"""
import argparse
import re
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

SETTLE_MIN = 0  # Standard, mit --settle änderbar
MEASURE_MIN = 30


def read_core_csv(path):
    """Header (key=value) und Messdaten trennen."""
    lines = Path(path).read_text(encoding="utf-8").splitlines()
    header = {}
    start = None
    for i, line in enumerate(lines):
        if line.startswith("time ["):
            start = i
            break
        for part in line.split(","):
            if "=" in part:
                k, v = part.split("=", 1)
                header[k.strip()] = v.strip()
    if start is None:
        raise SystemExit("Keine Datenzeile mit 'time [' gefunden. Ist das eine CORE-CSV?")
    df = pd.read_csv(path, skiprows=start)
    df.columns = [re.sub(r"\s*\[.*?\]", "", c).strip() for c in df.columns]
    return header, df


def convert(header, df, settle_min=SETTLE_MIN):
    s0 = float(header["S0"])
    tni_off = float(header.get("Tni_off", 0))
    out = pd.DataFrame()
    out["time"] = pd.to_datetime(df["time"])
    out["t_s"] = (df["timestamp"] - df["timestamp"].iloc[0]) / 1e6
    out["heat_flux_wm2"] = df["hf_a0"] * 1.953125 / (s0 / 1000)
    out["skin_temp_c"] = (df["temp_a0"] - tni_off) / 1000
    out["core_temp_c"] = df["cbt"] / 1000
    out["settling"] = out["t_s"] < settle_min * 60  # True = verwerfen
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("csv")
    ap.add_argument("--settle", type=float, default=SETTLE_MIN, help="Einschwingzeit in Minuten (Standard 0)")
    ap.add_argument("--t0", help="Zeitpunkt 0 als HH:MM:SS (Spalte 'time')")
    a = ap.parse_args()

    header, df = read_core_csv(a.csv)
    out = convert(header, df, a.settle)
    name = Path(a.csv).stem

    if a.t0:
        t0 = pd.to_datetime(out["time"].dt.strftime("%Y-%m-%d ") + a.t0)
        t0 = t0.iloc[0]
        out["min_after_t0"] = (out["time"] - t0).dt.total_seconds() / 60
        out["measure_phase"] = out["min_after_t0"].between(0, MEASURE_MIN)

    Path("data/processed").mkdir(parents=True, exist_ok=True)
    Path("abbildungen").mkdir(exist_ok=True)
    out.to_csv(f"data/processed/{name}_umgerechnet.csv", index=False)

    fig, ax = plt.subplots(2, 1, figsize=(8, 6), sharex=True)
    x = out["t_s"] / 60
    ax[0].plot(x, out["heat_flux_wm2"], color="black")
    ax[0].set_ylabel("Wärmefluss [W/m²]")
    ax[1].plot(x, out["skin_temp_c"], color="black")
    ax[1].set_ylabel("Hauttemperatur [°C]")
    ax[1].set_xlabel("Minuten seit Start der Aufzeichnung")
    for a_ in ax:
        if a.settle > 0:
            a_.axvspan(0, a.settle, color="grey", alpha=0.2)
    ax[0].set_title("Grau: Einschwingzeit (wird verworfen)" if a.settle > 0 else "Wärmefluss und Hauttemperatur")
    fig.tight_layout()
    fig.savefig(f"abbildungen/{name}_verlauf.png", dpi=150)

    n = len(out)
    dt = out["t_s"].diff().median()
    print(f"S0={header['S0']}  Tni_off={header.get('Tni_off')}  Zeilen={n}  Abtastung={1/dt:.2f} Hz  Dauer={out['t_s'].iloc[-1]:.0f} s")
    print(out[["heat_flux_wm2", "skin_temp_c", "core_temp_c"]].describe().loc[["min", "max", "mean"]].round(2))
    print("cbt konstant:", out["core_temp_c"].nunique() == 1)


if __name__ == "__main__":
    main()
