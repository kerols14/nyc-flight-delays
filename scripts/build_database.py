"""
build_database.py
Step 1 of the project: load the raw CSV files into a SQLite database.

Run from the project folder:
    python scripts/build_database.py
Creates: data/flights.db
"""
import sqlite3
from pathlib import Path

import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"
DB = ROOT / "data" / "flights.db"


def main():
    if DB.exists():
        DB.unlink()
    con = sqlite3.connect(DB)
    con.executescript((ROOT / "sql" / "schema.sql").read_text())

    # "NA" in these files means missing; pandas turns it into NULL.
    tables = {
        "airlines": pd.read_csv(RAW / "airlines.csv"),
        "airports": pd.read_csv(RAW / "airports.csv"),
        "planes": pd.read_csv(RAW / "planes.csv"),
        "weather": pd.read_csv(RAW / "weather.csv"),
        "flights": pd.read_csv(RAW / "flights.csv.zip"),
    }

    # Data-quality step: make sure there is only one weather reading per
    # airport per hour, so the (origin, time_hour) primary key holds.
    # (In this release of the data there are none, but the check stays in
    # case the source file changes.)
    w = tables["weather"]
    before = len(w)
    tables["weather"] = w.drop_duplicates(subset=["origin", "time_hour"])
    print(f"weather: dropped {before - len(tables['weather'])} duplicate rows")

    # Add a surrogate key so each flight has a unique id.
    f = tables["flights"]
    f.insert(0, "flight_id", range(1, len(f) + 1))

    for name in ["airlines", "airports", "planes", "weather", "flights"]:
        tables[name].to_sql(name, con, if_exists="append", index=False)
        print(f"{name:9s} {len(tables[name]):>8,} rows loaded")

    con.commit()
    con.close()
    print(f"Database written to {DB}")


if __name__ == "__main__":
    main()
