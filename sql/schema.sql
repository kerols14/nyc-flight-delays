-- schema.sql
-- Relational design for the NYC flights database.
-- 5 tables. "flights" is the fact table (one row per flight);
-- the other four are lookup (dimension) tables it links to.

DROP TABLE IF EXISTS flights;
DROP TABLE IF EXISTS weather;
DROP TABLE IF EXISTS planes;
DROP TABLE IF EXISTS airports;
DROP TABLE IF EXISTS airlines;

CREATE TABLE airlines (
    carrier TEXT PRIMARY KEY,          -- 2-letter airline code, e.g. 'UA'
    name    TEXT NOT NULL
);

CREATE TABLE airports (
    faa   TEXT PRIMARY KEY,            -- 3-letter airport code, e.g. 'JFK'
    name  TEXT NOT NULL,
    lat   REAL,
    lon   REAL,
    alt   INTEGER,
    tz    INTEGER,
    dst   TEXT,
    tzone TEXT
);

CREATE TABLE planes (
    tailnum      TEXT PRIMARY KEY,     -- aircraft registration number
    year         INTEGER,              -- year built
    type         TEXT,
    manufacturer TEXT,
    model        TEXT,
    engines      INTEGER,
    seats        INTEGER,
    speed        INTEGER,
    engine       TEXT
);

CREATE TABLE weather (
    origin     TEXT NOT NULL REFERENCES airports(faa),
    time_hour  TEXT NOT NULL,          -- UTC hour, joins to flights.time_hour
    year INTEGER, month INTEGER, day INTEGER, hour INTEGER,
    temp REAL, dewp REAL, humid REAL,
    wind_dir REAL, wind_speed REAL, wind_gust REAL,
    precip REAL, pressure REAL, visib REAL,
    PRIMARY KEY (origin, time_hour)
);

CREATE TABLE flights (
    flight_id      INTEGER PRIMARY KEY,   -- surrogate key added during load
    year INTEGER, month INTEGER, day INTEGER,
    dep_time       INTEGER,   -- actual departure, HHMM local (NULL = cancelled)
    sched_dep_time INTEGER,   -- scheduled departure, HHMM local
    dep_delay      REAL,      -- minutes late leaving (negative = early)
    arr_time       INTEGER,
    sched_arr_time INTEGER,
    arr_delay      REAL,      -- minutes late arriving (negative = early)
    carrier        TEXT REFERENCES airlines(carrier),
    flight         INTEGER,
    tailnum        TEXT REFERENCES planes(tailnum),
    origin         TEXT REFERENCES airports(faa),
    dest           TEXT REFERENCES airports(faa),
    air_time       REAL,
    distance       REAL,
    hour           INTEGER,   -- scheduled departure hour (local)
    minute         INTEGER,
    time_hour      TEXT       -- scheduled departure hour in UTC
);

-- Indexes speed up the GROUP BY / JOIN columns we query most.
CREATE INDEX idx_flights_carrier ON flights(carrier);
CREATE INDEX idx_flights_origin_time ON flights(origin, time_hour);
CREATE INDEX idx_flights_dest ON flights(dest);
CREATE INDEX idx_flights_month ON flights(month);
