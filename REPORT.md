# Where and Why NYC Flights Run Late: 2013 Operations Analysis

**Prepared by:** Kerols · **Tools:** SQL (SQLite), Python (pandas, matplotlib)
**Data:** 336,776 flights departing JFK, LaGuardia and Newark in 2013, with hourly airport weather, aircraft and airline reference data (US Bureau of Transportation Statistics, via the `nycflights13` dataset)

---

## Executive summary

One in four flights leaving New York in 2013 arrived late (15+ minutes, the US Department of Transportation definition), and 2.5% were cancelled. Delays are **not random**. They cluster in predictable places:

1. **Time of day is the biggest lever.** Flights scheduled at 5 to 7 AM leave about 1 to 2 minutes late on average; flights at 7 PM leave **25 minutes late**. Flights after 3 PM are 43% of the schedule but **58% of all late arrivals**.
2. **Delays snowball.** The same aircraft leaves NYC 10.5 minutes late on its first trip of the day, 18 minutes late on its second and 24 minutes late on its third.
3. **Weather multiplies disruption.** Rain or snow at the departure airport nearly doubles the share of late departures (21% to 40%) and pushes cancellations from 1.9% to 7.2%, or 11% when combined with low visibility.
4. **Performance varies widely by airline.** Delta, American, US Airways and Virgin America get 81% of flights in on time; ExpressJet (68%) and AirTran (65%) trail badly. ExpressJet alone operates 93% of the flights on Newark's 10 least reliable routes.
5. **Summer and December are the problem seasons.** On-time rates drop to 66 to 68% in June, July and December, against 86% in September.
6. **Aircraft age does not matter.** Planes 20+ years old were on time *slightly more* often (78.2%) than planes under 5 years old (77.5%) and mid-aged ones (74%). Money spent on newer planes would not fix punctuality.

## Business question

> *If you ran operations for an airline or an airport in New York, where should you focus to cut delays?*

The analysis answers ten specific questions (see `sql/analysis_queries.sql`): overall performance, airline, airport, month, hour, weekday, weather, worst routes, aircraft age, and delay propagation.

## Findings in detail

### 1. Airlines: a 16-point gap between best and worst
![On-time by airline](charts/01_airline_on_time.png)

| Airline | Flights | On-time % | Avg arrival delay (min) | Cancelled % |
|---|---:|---:|---:|---:|
| Virgin America | 5,162 | 81.3 | 1.8 | 0.60 |
| US Airways | 20,536 | 81.2 | 2.1 | 3.23 |
| Delta | 48,110 | 81.0 | 1.6 | 0.73 |
| American | 32,729 | 80.6 | 0.4 | 1.94 |
| United | 58,665 | 77.5 | 3.6 | 1.17 |
| Endeavor Air | 18,460 | 74.4 | 7.4 | 5.66 |
| Southwest | 12,275 | 74.3 | 9.6 | 1.56 |
| JetBlue | 54,635 | 73.0 | 9.5 | 0.85 |
| Envoy Air | 26,397 | 72.1 | 10.8 | 4.67 |
| ExpressJet | 54,173 | 67.9 | 15.8 | 5.20 |
| AirTran | 3,260 | 65.4 | 20.1 | 2.24 |

The regional carriers (ExpressJet, Envoy, Endeavor) have both low on-time rates **and** the highest cancellation rates (around 5%). They fly short routes on behalf of major airlines, so their reliability affects the big brands' customers too.

### 2. Airports: Newark is the weakest
| Airport | Flights | On-time % | Avg departure delay (min) | Cancelled % |
|---|---:|---:|---:|---:|
| LaGuardia | 104,662 | 76.9 | 10.3 | 3.01 |
| JFK | 111,279 | 76.3 | 12.1 | 1.67 |
| Newark | 120,835 | 73.7 | 15.1 | 2.68 |

Part of Newark's gap is its airline mix: 36% of Newark flights are ExpressJet, against 1% at JFK. Nine of the 10 least reliable busy routes start at Newark (Richmond, Memphis, Washington National, Milwaukee and others, all around 60% on time).

### 3. Time of day: delays build through the day
![Delay by hour](charts/03_hour_delay.png)

Average departure delay climbs almost every hour from 5 AM to a peak of 25 minutes at 7 PM. On-time arrival falls from 89% for 5 AM flights to 63% for 9 PM flights.

### 4. Delay propagation: the same plane gets later
![Delay propagation](charts/05_delay_propagation.png)

Using a SQL window function to number each aircraft's departures within a day, the average delay grows from 10.5 minutes (1st departure) to 18.0 (2nd) to 24.3 (3rd). A late inbound plane makes the next flight late: the schedule has too little slack between turns. (Only 2,569 4th departures exist, so that bar is less reliable.)

### 5. Weather
![Weather](charts/04_weather.png)

| Conditions at departure (that hour) | Flights | Avg dep. delay (min) | Left 15+ min late | Cancelled |
|---|---:|---:|---:|---:|
| Clear / dry | 305,327 | 11.1 | 20.8% | 1.9% |
| Low visibility only (< 3 miles) | 6,891 | 23.1 | 30.0% | 6.1% |
| Precipitation | 16,755 | 31.0 | 39.7% | 7.2% |
| Precipitation + low visibility | 6,247 | 30.8 | 40.9% | 11.3% |

Bad-weather hours account for only 9% of flights but about 28% of cancellations. Weather can't be controlled, but it can be planned for.

### 6. Seasonality and day of week
![By month](charts/02_month_on_time.png)
![By weekday](charts/06_weekday.png)

June, July (summer thunderstorms and peak traffic) and December (winter storms and holiday traffic) are the worst months. September to November are the best. Thursday is the worst day (71.5% on time) and Saturday the best (82.5%), when fewer flights are scheduled.

### 7. A myth tested: older aircraft
| Aircraft age | Flights | On-time % |
|---|---:|---:|
| 0 to 4 yrs | 28,357 | 77.5 |
| 5 to 9 yrs | 76,456 | 74.2 |
| 10 to 14 yrs | 107,406 | 74.3 |
| 15 to 19 yrs | 29,130 | 77.1 |
| 20+ yrs | 37,515 | 78.2 |

No pattern. Aircraft age isn't a meaningful driver of delays in this data.

## Recommendations

1. **Add buffer time to afternoon and evening turns.** Since delays snowball, adding 10 to 15 minutes of turnaround slack to an aircraft's 2nd and 3rd rotations (especially after 3 PM) would stop early delays spreading. Track: average delay by nth departure.
2. **Schedule the most time-sensitive flights early.** Business routes and tight connections should be placed in the 6 to 10 AM window, when 83 to 88% of flights arrive on time.
3. **Hold regional partners to a service-level agreement (SLA).** Major airlines should set on-time and cancellation targets for ExpressJet, Envoy and Endeavor, starting with Newark's worst routes, where one carrier runs 93% of the flights.
4. **Build a weather playbook.** When precipitation is forecast, pre-emptively thin the evening schedule and rebook passengers early, rather than cancelling at the gate. Cancellations rise from about 2% to 7 to 11% in bad weather.
5. **Staff for the seasonal peaks.** Add reserve crews and spare aircraft in June, July and December.
6. **Don't spend on fleet renewal for punctuality.** The data shows no link between plane age and delays.

## Data quality notes (what I checked before trusting the numbers)
- 8,255 flights (2.5%) have no departure time. Treated as **cancelled**.
- 1,175 flights departed but have no arrival delay (likely diverted). Excluded from on-time rates.
- 7,602 flights go to airports missing from the airports table (e.g. San Juan, Puerto Rico). Kept, since route names still work by code.
- 50,094 flights have tail numbers missing from the planes table (mostly American and Envoy, which report fleet numbers differently). Excluded only from the aircraft-age analysis.
- 1,556 flights had no matching weather hour. Excluded only from the weather analysis.

## Limitations
- One year (2013) and one city. Patterns should be re-checked on recent data before acting.
- These are **correlations**, not proven causes. For example, Newark's lower performance is partly explained by its airline mix.
- Weather is matched to the departure airport only. Weather at the destination also matters.
