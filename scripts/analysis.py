"""
analysis.py
Step 2 of the project: run every SQL query in sql/analysis_queries.sql,
save each result as a CSV in results/, and draw the charts in charts/.

Run from the project folder (after build_database.py):
    python scripts/analysis.py
"""
import re
import sqlite3
from pathlib import Path

import matplotlib
matplotlib.use("Agg")           # draw to files, no window needed
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
DB = ROOT / "data" / "flights.db"
RESULTS = ROOT / "results"
CHARTS = ROOT / "charts"

BLUE = "#257de0"      # main bar color
ORANGE = "#f47230"    # highlight color (draws the eye to the key bar)
GREY = "#9c9c9c"
TEXT = "#191919"


def run_queries():
    """Split the .sql file on '-- name:' markers and run each query."""
    sql = (ROOT / "sql" / "analysis_queries.sql").read_text()
    blocks = re.findall(r"-- name: (\w+)\n(.*?)(?=\n-- name:|\Z)", sql, re.S)
    con = sqlite3.connect(DB)
    out = {}
    for name, query in blocks:
        df = pd.read_sql(query, con)
        df.to_csv(RESULTS / f"{name}.csv", index=False)
        out[name] = df
        print(f"\n=== {name} ===\n{df.to_string(index=False)}")
    con.close()
    return out


def style(ax, title, subtitle=None):
    ax.spines[["top", "right", "left"]].set_visible(False)
    ax.tick_params(colors="#444444", length=0)
    ax.set_axisbelow(True)
    ax.set_title(title, loc="left", fontsize=13, fontweight="bold", color=TEXT, pad=22)
    if subtitle:
        ax.text(0, 1.02, subtitle, transform=ax.transAxes, fontsize=9.5, color="#666666")


def save(fig, name):
    fig.tight_layout()
    fig.savefig(CHARTS / f"{name}.png", dpi=150)
    plt.close(fig)


def chart_airlines(df, overall):
    df = df.sort_values("on_time_pct")
    colors = [ORANGE if v < overall else BLUE for v in df.on_time_pct]
    fig, ax = plt.subplots(figsize=(8, 5))
    ax.barh(df.airline, df.on_time_pct, color=colors, height=0.7)
    ax.axvline(overall, color=GREY, ls="--", lw=1)
    ax.text(overall + 0.5, -0.9, f"NYC average {overall:.1f}%", color="#555555", fontsize=9)
    for y, v in enumerate(df.on_time_pct):
        ax.text(v + 0.4, y, f"{v:.1f}%", va="center", fontsize=9, color=TEXT)
    ax.set_xlim(0, 100)
    ax.set_ylim(-1.3, len(df) - 0.5)
    ax.xaxis.grid(True, color="#e6e6e6")
    ax.set_xlabel("Arrivals on time (less than 15 min late), %")
    style(ax, "On-time arrival rate by airline", "Orange = below the NYC average. Airlines with 1,000+ flights, 2013.")
    save(fig, "01_airline_on_time")


def chart_month(df):
    names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    worst = set(df.nsmallest(3, "on_time_pct").month)
    colors = [ORANGE if m in worst else BLUE for m in df.month]
    fig, ax = plt.subplots(figsize=(8, 4.2))
    ax.bar(names, df.on_time_pct, color=colors, width=0.7)
    for x, v in enumerate(df.on_time_pct):
        ax.text(x, v + 0.6, f"{v:.0f}%", ha="center", fontsize=9, color=TEXT)
    ax.set_ylim(0, 100)
    ax.yaxis.grid(True, color="#e6e6e6")
    ax.set_ylabel("On-time arrivals, %")
    style(ax, "Summer and December are the worst months", "On-time arrival rate by month, NYC departures 2013. Orange = 3 worst months.")
    save(fig, "02_month_on_time")


def chart_hour(df):
    fig, ax = plt.subplots(figsize=(8, 4.2))
    ax.bar(df.sched_dep_hour, df.avg_dep_delay_min, color=BLUE, width=0.75)
    ax.set_xticks(df.sched_dep_hour)
    ax.set_xticklabels([f"{h}" for h in df.sched_dep_hour], fontsize=9)
    ax.yaxis.grid(True, color="#e6e6e6")
    ax.set_xlabel("Scheduled departure hour (local time, 24h clock)")
    ax.set_ylabel("Average departure delay, minutes")
    first, peak = df.iloc[0], df.loc[df.avg_dep_delay_min.idxmax()]
    ax.annotate(f"{peak.avg_dep_delay_min:.0f} min at {int(peak.sched_dep_hour)}:00",
                xy=(peak.sched_dep_hour, peak.avg_dep_delay_min),
                xytext=(peak.sched_dep_hour - 6.5, peak.avg_dep_delay_min - 1),
                fontsize=9, color=TEXT, arrowprops=dict(arrowstyle="-", color=GREY))
    ax.annotate(f"{first.avg_dep_delay_min:.0f} min at {int(first.sched_dep_hour)}:00",
                xy=(first.sched_dep_hour, first.avg_dep_delay_min + 0.5),
                xytext=(first.sched_dep_hour + 0.6, 8), fontsize=9, color=TEXT,
                arrowprops=dict(arrowstyle="-", color=GREY))
    style(ax, "Delays build up through the day", "Average departure delay by scheduled departure hour")
    save(fig, "03_hour_delay")


def chart_weather(df):
    labels = {
        "1. Clear / dry": "Clear / dry",
        "2. Precipitation": "Precipitation",
        "2b. Low visibility only": "Low visibility\n(< 3 miles)",
        "3. Precipitation + low visibility": "Precipitation +\nlow visibility",
    }
    x = [labels[c] for c in df.condition]
    fig, axes = plt.subplots(1, 2, figsize=(9, 4.2))
    for ax, col, title, fmt in [
        (axes[0], "pct_dep_delayed_15plus", "Flights leaving 15+ min late, %", "{:.0f}%"),
        (axes[1], "cancel_rate_pct", "Flights cancelled, %", "{:.1f}%"),
    ]:
        colors = [BLUE] + [ORANGE] * (len(df) - 1)
        ax.bar(x, df[col], color=colors, width=0.65)
        for i, v in enumerate(df[col]):
            ax.text(i, v * 1.02 + 0.1, fmt.format(v), ha="center", fontsize=9, color=TEXT)
        ax.yaxis.grid(True, color="#e6e6e6")
        ax.tick_params(axis="x", labelsize=8.5)
        style(ax, title)
    fig.suptitle("Bad weather at the departure airport doubles delays and multiplies cancellations",
                 x=0.02, ha="left", fontsize=11.5, color=TEXT)
    save(fig, "04_weather")


def chart_propagation(df):
    fig, ax = plt.subplots(figsize=(6.5, 4))
    labels = ["1st", "2nd", "3rd", "4th"][: len(df)]
    ax.bar(labels, df.avg_dep_delay_min, color=BLUE, width=0.6)
    for i, v in enumerate(df.avg_dep_delay_min):
        ax.text(i, v + 0.4, f"{v:.1f} min", ha="center", fontsize=9, color=TEXT)
    ax.yaxis.grid(True, color="#e6e6e6")
    ax.set_xlabel("Aircraft's departure of the day from NYC")
    ax.set_ylabel("Average departure delay, minutes")
    style(ax, "The same plane gets later with each trip", "Avg departure delay by the aircraft's 1st, 2nd, 3rd... NYC departure that day")
    save(fig, "05_delay_propagation")


def chart_weekday(df):
    order = [1, 2, 3, 4, 5, 6, 0]
    df = df.set_index("dow").loc[order].reset_index()
    worst = df.on_time_pct.min()
    colors = [ORANGE if v == worst else BLUE for v in df.on_time_pct]
    fig, ax = plt.subplots(figsize=(7, 4))
    ax.bar(df.weekday, df.on_time_pct, color=colors, width=0.65)
    for i, v in enumerate(df.on_time_pct):
        ax.text(i, v + 0.5, f"{v:.1f}%", ha="center", fontsize=9, color=TEXT)
    ax.set_ylim(0, 100)
    ax.yaxis.grid(True, color="#e6e6e6")
    ax.set_ylabel("On-time arrivals, %")
    style(ax, "Thursday is the worst day; Saturday the best", "On-time arrival rate by day of week")
    save(fig, "06_weekday")


def main():
    RESULTS.mkdir(exist_ok=True)
    CHARTS.mkdir(exist_ok=True)
    r = run_queries()
    overall = float(r["q1_overall_kpis"].on_time_pct[0])
    chart_airlines(r["q2_by_airline"], overall)
    chart_month(r["q4_by_month"])
    chart_hour(r["q5_by_hour"])
    chart_weather(r["q7_weather"])
    chart_propagation(r["q10_delay_propagation"])
    chart_weekday(r["q6_by_weekday"])
    print(f"\nCharts saved to {CHARTS}")


if __name__ == "__main__":
    main()
