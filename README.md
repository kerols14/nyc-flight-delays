# NYC Flight Delay Analysis (SQL + Python)

An end-to-end data analysis project: I loaded **336,776 real flights** into a relational SQLite database, answered 10 business questions with SQL, visualized the results in Python, and wrote a findings report with recommendations for an airline/airport operations team.

**Read the report:** [REPORT.md](REPORT.md)

![Delays build through the day](charts/03_hour_delay.png)

## The problem
One in four flights out of New York arrives late. Operations managers need to know **where to focus**: is it certain airlines, airports, times, seasons, weather, or old aircraft?

## Key findings
- Flights after 3 PM are 43% of the schedule but **58% of late arrivals**. Average delay climbs from 1 minute at 5 AM to 25 minutes at 7 PM.
- **Delays snowball:** the same plane leaves 10.5 min late on its 1st trip of the day, 18 min on its 2nd, 24 min on its 3rd.
- **Weather** nearly doubles late departures (21% to 40%) and raises cancellations from 1.9% to as much as 11%.
- **Airlines** range from 81% on time (Delta, American, US Airways, Virgin) to 65 to 68% (AirTran, ExpressJet). ExpressJet runs 93% of the flights on Newark's 10 least reliable routes.
- **Aircraft age has no effect** on delays: a common assumption the data does not support.

## Data
[`nycflights13`](https://pypi.org/project/nycflights13/): every domestic flight departing JFK, LGA and EWR in 2013, originally from the US Bureau of Transportation Statistics, plus hourly weather (NOAA), aircraft and airline reference tables. The raw CSVs are in `data/raw/`.

### Database design
Star-style schema: one **fact table** (`flights`) linked to four **dimension tables**.

```
airlines (carrier PK) ─┐
airports (faa PK) ─────┼──< flights (flight_id PK) >── planes (tailnum PK)
weather (origin, time_hour PK) ─┘   joined on origin + time_hour
```

| Table | Rows | What one row is |
|---|---:|---|
| flights | 336,776 | one scheduled flight |
| weather | 26,115 | one hour of weather at one NYC airport |
| planes | 3,322 | one aircraft |
| airports | 1,458 | one airport |
| airlines | 16 | one airline |

## Method
1. **Load:** `scripts/build_database.py` creates the schema (`sql/schema.sql`, with primary keys, foreign keys and indexes) and loads the CSVs with pandas.
2. **Check data quality:** query Q0 counts cancelled flights, missing values and broken links between tables before any analysis (see the report's data quality notes).
3. **Analyze with SQL:** `sql/analysis_queries.sql` holds 12 commented queries using `JOIN`, `GROUP BY`/`HAVING`, `CASE`, CTEs (`WITH`) and a window function (`ROW_NUMBER() OVER (PARTITION BY ...)`).
4. **Visualize:** `scripts/analysis.py` runs each query, saves the results to `results/*.csv`, and draws the charts in `charts/`.
5. **Report:** findings, recommendations, data quality notes and limitations in `REPORT.md`.

## How to run it
Requires Python 3.9+.
```bash
pip install -r requirements.txt
python scripts/build_database.py   # builds data/flights.db (about 10 seconds)
python scripts/analysis.py         # runs the SQL, writes results/ and charts/
```
To explore the database yourself, open `data/flights.db` in [DB Browser for SQLite](https://sqlitebrowser.org/) (free) and paste any query from `sql/analysis_queries.sql`.

## Project structure
```
nyc-flight-delays/
├── README.md                  this file
├── REPORT.md                  business report: findings + recommendations
├── report.html                the same report as a styled web page
├── requirements.txt
├── data/raw/                  source CSVs (flights is zipped)
├── sql/
│   ├── schema.sql             table design
│   └── analysis_queries.sql   the 12 analysis queries
├── scripts/
│   ├── build_database.py      CSV to SQLite
│   └── analysis.py            SQL to CSV results + charts
├── results/                   query outputs as CSV
└── charts/                    PNG charts used in the report
```

## Skills demonstrated
Relational database design · SQL (joins, aggregation, CTEs, window functions) · data quality checks · Python (pandas, matplotlib) · data visualization · turning analysis into business recommendations

**Topics:** SQL · Python · pandas · data analysis
