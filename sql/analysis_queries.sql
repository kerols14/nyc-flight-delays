-- analysis_queries.sql
-- Each query answers one business question. The "-- name:" line is used by
-- scripts/analysis.py to run the queries and save results to results/.
-- Definitions used throughout (they match the US Dept. of Transportation):
--   * Cancelled flight  = no actual departure time (dep_time IS NULL)
--   * On-time arrival   = arrived less than 15 minutes after schedule
--   * Delayed arrival   = arrived 15 or more minutes late

-- name: q0_data_quality
-- Q0. How complete and consistent is the data before we trust it?
SELECT 'Total flights'                          AS check_name, COUNT(*) AS value FROM flights
UNION ALL
SELECT 'Cancelled (no departure time)',          COUNT(*) FROM flights WHERE dep_time IS NULL
UNION ALL
SELECT 'Departed but missing arrival delay',     COUNT(*) FROM flights WHERE dep_time IS NOT NULL AND arr_delay IS NULL
UNION ALL
SELECT 'Flights to airports missing from airports table',
       COUNT(*) FROM flights f LEFT JOIN airports a ON f.dest = a.faa WHERE a.faa IS NULL
UNION ALL
SELECT 'Flights with a tail number missing from planes table',
       COUNT(*) FROM flights f LEFT JOIN planes p ON f.tailnum = p.tailnum
       WHERE f.tailnum IS NOT NULL AND p.tailnum IS NULL
UNION ALL
SELECT 'Flights with no matching weather reading',
       COUNT(*) FROM flights f LEFT JOIN weather w
         ON f.origin = w.origin AND f.time_hour = w.time_hour
       WHERE w.origin IS NULL;

-- name: q1_overall_kpis
-- Q1. What does on-time performance look like overall?
SELECT
    COUNT(*)                                                         AS total_flights,
    ROUND(100.0 * SUM(dep_time IS NULL) / COUNT(*), 2)               AS cancel_rate_pct,
    ROUND(100.0 * SUM(arr_delay < 15) / COUNT(arr_delay), 1)         AS on_time_pct,
    ROUND(AVG(arr_delay), 1)                                         AS avg_arr_delay_min,
    ROUND(100.0 * SUM(arr_delay >= 60) / COUNT(arr_delay), 1)        AS pct_delayed_60plus
FROM flights;

-- name: q2_by_airline
-- Q2. Which airlines perform best and worst? (airlines with 1,000+ flights)
SELECT
    a.name                                                           AS airline,
    f.carrier,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(f.arr_delay < 15) / COUNT(f.arr_delay), 1)     AS on_time_pct,
    ROUND(AVG(f.arr_delay), 1)                                       AS avg_arr_delay_min,
    ROUND(100.0 * SUM(f.dep_time IS NULL) / COUNT(*), 2)             AS cancel_rate_pct
FROM flights f
JOIN airlines a ON a.carrier = f.carrier
GROUP BY f.carrier
HAVING COUNT(*) >= 1000
ORDER BY on_time_pct DESC;

-- name: q3_by_origin
-- Q3. How do the three NYC airports compare?
SELECT
    f.origin,
    ap.name                                                          AS airport,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(f.arr_delay < 15) / COUNT(f.arr_delay), 1)     AS on_time_pct,
    ROUND(AVG(f.dep_delay), 1)                                       AS avg_dep_delay_min,
    ROUND(100.0 * SUM(f.dep_time IS NULL) / COUNT(*), 2)             AS cancel_rate_pct
FROM flights f
JOIN airports ap ON ap.faa = f.origin
GROUP BY f.origin
ORDER BY on_time_pct DESC;

-- name: q4_by_month
-- Q4. Is there a seasonal pattern?
SELECT
    month,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(arr_delay < 15) / COUNT(arr_delay), 1)         AS on_time_pct,
    ROUND(AVG(dep_delay), 1)                                         AS avg_dep_delay_min,
    ROUND(100.0 * SUM(dep_time IS NULL) / COUNT(*), 2)               AS cancel_rate_pct
FROM flights
GROUP BY month
ORDER BY month;

-- name: q5_by_hour
-- Q5. Does the time of day matter? (scheduled departure hour)
SELECT
    hour                                                             AS sched_dep_hour,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(arr_delay < 15) / COUNT(arr_delay), 1)         AS on_time_pct,
    ROUND(AVG(dep_delay), 1)                                         AS avg_dep_delay_min
FROM flights
WHERE hour BETWEEN 5 AND 23
GROUP BY hour
ORDER BY hour;

-- name: q6_by_weekday
-- Q6. Which days of the week are worst?
WITH dated AS (
    SELECT *,
           CAST(strftime('%w', printf('%04d-%02d-%02d', year, month, day)) AS INTEGER) AS dow
    FROM flights
)
SELECT
    dow,
    CASE dow WHEN 0 THEN 'Sun' WHEN 1 THEN 'Mon' WHEN 2 THEN 'Tue' WHEN 3 THEN 'Wed'
             WHEN 4 THEN 'Thu' WHEN 5 THEN 'Fri' ELSE 'Sat' END       AS weekday,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(arr_delay < 15) / COUNT(arr_delay), 1)         AS on_time_pct,
    ROUND(AVG(dep_delay), 1)                                         AS avg_dep_delay_min
FROM dated
GROUP BY dow
ORDER BY dow;

-- name: q7_weather
-- Q7. How much does weather at the departure airport explain delays?
WITH joined AS (
    SELECT f.dep_delay, f.dep_time,
           CASE
               WHEN w.visib IS NULL THEN NULL
               WHEN w.precip > 0 AND w.visib < 3 THEN '3. Precipitation + low visibility'
               WHEN w.precip > 0                THEN '2. Precipitation'
               WHEN w.visib < 3                 THEN '2b. Low visibility only'
               ELSE                                  '1. Clear / dry'
           END AS condition
    FROM flights f
    JOIN weather w ON w.origin = f.origin AND w.time_hour = f.time_hour
)
SELECT
    condition,
    COUNT(*)                                                         AS flights,
    ROUND(AVG(dep_delay), 1)                                         AS avg_dep_delay_min,
    ROUND(100.0 * SUM(dep_delay >= 15) / COUNT(dep_delay), 1)        AS pct_dep_delayed_15plus,
    ROUND(100.0 * SUM(dep_time IS NULL) / COUNT(*), 2)               AS cancel_rate_pct
FROM joined
WHERE condition IS NOT NULL
GROUP BY condition
ORDER BY condition;

-- name: q8_worst_routes
-- Q8. Which busy routes (365+ flights a year) are least reliable?
SELECT
    f.origin || ' → ' || f.dest                                      AS route,
    ap.name                                                          AS destination,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(f.arr_delay < 15) / COUNT(f.arr_delay), 1)     AS on_time_pct,
    ROUND(AVG(f.arr_delay), 1)                                       AS avg_arr_delay_min
FROM flights f
LEFT JOIN airports ap ON ap.faa = f.dest
GROUP BY f.origin, f.dest
HAVING COUNT(*) >= 365
ORDER BY on_time_pct ASC
LIMIT 10;

-- name: q9_plane_age
-- Q9. Do older aircraft cause more delays? (a common assumption worth testing)
WITH aged AS (
    SELECT f.arr_delay,
           2013 - p.year AS age
    FROM flights f
    JOIN planes p ON p.tailnum = f.tailnum
    WHERE p.year IS NOT NULL
)
SELECT
    CASE WHEN age < 5  THEN '1. 0-4 yrs'
         WHEN age < 10 THEN '2. 5-9 yrs'
         WHEN age < 15 THEN '3. 10-14 yrs'
         WHEN age < 20 THEN '4. 15-19 yrs'
         ELSE               '5. 20+ yrs' END                         AS age_group,
    COUNT(*)                                                         AS flights,
    ROUND(100.0 * SUM(arr_delay < 15) / COUNT(arr_delay), 1)         AS on_time_pct,
    ROUND(AVG(arr_delay), 1)                                         AS avg_arr_delay_min
FROM aged
GROUP BY age_group
ORDER BY age_group;

-- name: q10_delay_propagation
-- Q10. Do delays "snowball" through the day? Average departure delay for the
-- same aircraft's 1st, 2nd, 3rd... departure from NYC on a given day.
-- (Window function: ROW_NUMBER numbers each plane's flights within a day.)
WITH ordered AS (
    SELECT tailnum, dep_delay,
           ROW_NUMBER() OVER (
               PARTITION BY tailnum, year, month, day
               ORDER BY sched_dep_time
           ) AS nth_departure
    FROM flights
    WHERE tailnum IS NOT NULL AND dep_delay IS NOT NULL
)
SELECT
    nth_departure,
    COUNT(*)                                                         AS flights,
    ROUND(AVG(dep_delay), 1)                                         AS avg_dep_delay_min
FROM ordered
WHERE nth_departure <= 4
GROUP BY nth_departure
ORDER BY nth_departure;

-- name: q11_afternoon_share
-- Q11. How much of the delay problem is concentrated in the afternoon/evening?
SELECT
    ROUND(100.0 * SUM(hour >= 15) / COUNT(*), 1)                             AS pct_of_flights_after_3pm,
    ROUND(100.0 * SUM(CASE WHEN hour >= 15 AND arr_delay >= 15 THEN 1 ELSE 0 END)
          / SUM(arr_delay >= 15), 1)                                         AS pct_of_delayed_flights_after_3pm
FROM flights;
