-- Star schema for the Airbnb Europe data warehouse.
-- Target: PostgreSQL. Run once on an empty database, then load the Gold CSVs
-- with COPY (see the bottom of this file).

DROP TABLE IF EXISTS fact_listings;
DROP TABLE IF EXISTS dim_city;
DROP TABLE IF EXISTS dim_room_type;
DROP TABLE IF EXISTS dim_date;

-- Dimensions

CREATE TABLE dim_city (
    city_key INTEGER PRIMARY KEY,
    city     TEXT NOT NULL
);

CREATE TABLE dim_room_type (
    room_type_key INTEGER PRIMARY KEY,
    room_type     TEXT NOT NULL,
    room_shared   BOOLEAN NOT NULL,
    room_private  BOOLEAN NOT NULL
);

CREATE TABLE dim_date (
    day_type_key INTEGER PRIMARY KEY,
    day_type     TEXT NOT NULL
);

-- Fact: one row per listing, three foreign keys, 17 measures

CREATE TABLE fact_listings (
    city_key                   INTEGER NOT NULL REFERENCES dim_city(city_key),
    room_type_key              INTEGER NOT NULL REFERENCES dim_room_type(room_type_key),
    day_type_key               INTEGER NOT NULL REFERENCES dim_date(day_type_key),
    "realSum"                  DOUBLE PRECISION NOT NULL,
    person_capacity            INTEGER,
    host_is_superhost          BOOLEAN,
    multi                      BOOLEAN,
    biz                        BOOLEAN,
    cleanliness_rating         DOUBLE PRECISION,
    guest_satisfaction_overall DOUBLE PRECISION,
    bedrooms                   INTEGER,
    dist                       DOUBLE PRECISION,
    metro_dist                 DOUBLE PRECISION,
    attr_index                 DOUBLE PRECISION,
    attr_index_norm            DOUBLE PRECISION,
    rest_index                 DOUBLE PRECISION,
    rest_index_norm            DOUBLE PRECISION,
    lng                        DOUBLE PRECISION,
    lat                        DOUBLE PRECISION,
    is_price_outlier           BOOLEAN
);

-- Load the Gold CSVs (from psql, or from psycopg2 with copy_expert)

-- COPY dim_city      FROM '/path/dim_city.csv'      WITH (FORMAT csv, HEADER true);
-- COPY dim_room_type FROM '/path/dim_room_type.csv' WITH (FORMAT csv, HEADER true);
-- COPY dim_date      FROM '/path/dim_date.csv'      WITH (FORMAT csv, HEADER true);
-- COPY fact_listings FROM '/path/fact_listings.csv' WITH (FORMAT csv, HEADER true);

-- Checks after loading

-- Row counts: dim_city 10, dim_room_type 3, dim_date 2, fact_listings 51,707
SELECT 'dim_city' AS table_name, count(*) AS row_count FROM dim_city
UNION ALL SELECT 'dim_room_type', count(*) FROM dim_room_type
UNION ALL SELECT 'dim_date', count(*) FROM dim_date
UNION ALL SELECT 'fact_listings', count(*) FROM fact_listings
ORDER BY 1;

-- Every fact row must find its dimension row (this should return 0)
SELECT count(*) AS orphan_fact_rows
FROM fact_listings f
LEFT JOIN dim_city c      ON c.city_key = f.city_key
LEFT JOIN dim_room_type r ON r.room_type_key = f.room_type_key
LEFT JOIN dim_date d      ON d.day_type_key = f.day_type_key
WHERE c.city_key IS NULL OR r.room_type_key IS NULL OR d.day_type_key IS NULL;

-- A first query across the star
SELECT c.city, count(*) AS listings, round(avg(f."realSum")::numeric, 2) AS avg_price
FROM fact_listings f
JOIN dim_city c USING (city_key)
GROUP BY c.city
ORDER BY listings DESC;
