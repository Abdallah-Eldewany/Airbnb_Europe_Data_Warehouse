# Airbnb Europe: Data Warehouse Project

A data warehouse project on Airbnb prices in 10 European cities, built layer by layer:
raw data (Bronze), a clean analytical table (Silver), a star schema (Gold), a Postgres
database, and a Power BI dashboard on top.

![Airbnb Europe dashboard](https://github.com/user-attachments/assets/9e32259c-1c30-41c9-b5ca-d35cd92a5a8c)

## Dataset

**Airbnb Prices in European Cities** from Kaggle
(<https://www.kaggle.com/datasets/thedevastator/airbnb-prices-in-european-cities>).

- 20 CSV files: 10 cities x (weekdays / weekends)
- 51,707 listings, 20 columns per file
- One row per listing. `realSum` is the total price of the listing.

The notebook downloads the files with `kagglehub`, so no Kaggle token is needed.

## Layers

The warehouse follows the usual Bronze, Silver, Gold layering, with a reporting layer on
top of it.

| Layer | What it holds |
|---|---|
| **Bronze** | The 20 raw CSV files, saved exactly as downloaded. Never edited. |
| **Silver** | One table: the 20 files merged, `city` and `day_type` added from the file names, cleaned, price outliers flagged, saved as one CSV. |
| **Gold** | A star schema: 3 dimension tables and 1 fact table, saved as CSVs and loaded into Postgres. |
| **Dashboard** | A Power BI report built on the Gold tables. |

## Repository structure

```
Airbnb_Europe_Data_Warehouse/
├── README.md
├── Airbnb_Europe_Bronze_Silver_Gold_Pipeline.ipynb
├── Airbnb_Europe11.pbix
├── gold_tables.zip
└── star_schema.sql
```

`gold_tables.zip` holds the four Gold CSV files: `dim_city.csv`, `dim_room_type.csv`,
`dim_date.csv` and `fact_listings.csv` (about 9 MB uncompressed, about 4 MB zipped).

## Notebook

`Airbnb_Europe_Bronze_Silver_Gold_Pipeline.ipynb` runs top to bottom in
Google Colab with no setup. Every step has a short note on why it exists and an
insight under its output.

1. **Step 0** downloads the dataset and copies it into `data/`.
2. **Steps 1 to 2** copy the raw files into `bronze/` and check that all 20 files read
   with 20 columns, 51,707 rows in total.
3. **Steps 3 to 7** build Silver: read from `bronze/`, add `city` and `day_type` from the
   file names, merge into one table of 51,707 x 22, inspect it, drop the export index
   column, fix column types, flag price outliers per city with the 1.5 x IQR rule
   (2,706 listings flagged, about 5.2%), and save `silver/silver_listings.csv`.
4. **Steps 8 to 13** build Gold: `dim_city`, `dim_room_type`, `dim_date`,
   `fact_listings`, a check that every key joins, and the CSV export plus a zip.

Outliers are flagged, not removed, so they can be included or excluded per question.

## Data model

Star schema with one fact table and three dimensions. Every fact row points to exactly
one row in each dimension through its key.

| Table | Rows | Key | Columns |
|---|---|---|---|
| `dim_city` | 10 | `city_key` | `city` |
| `dim_room_type` | 3 | `room_type_key` | `room_type`, `room_shared`, `room_private` |
| `dim_date` | 2 | `day_type_key` | `day_type` |
| `fact_listings` | 51,707 | 3 foreign keys | `realSum`, `person_capacity`, `host_is_superhost`, `multi`, `biz`, `cleanliness_rating`, `guest_satisfaction_overall`, `bedrooms`, `dist`, `metro_dist`, `attr_index`, `attr_index_norm`, `rest_index`, `rest_index_norm`, `lng`, `lat`, `is_price_outlier` |

`dim_date` holds the day type only (weekday or weekend). The dataset contains no
calendar dates, so this is not a date dimension with months or years.

The same schema is created in a Neon Postgres database (free tier) by
`star_schema.sql`, and the four CSVs are loaded with `COPY`. Load checks: the row
counts above, zero fact rows with a key missing from a dimension, and a per-city
aggregate that matches the CSV output.

## Dashboard

`Airbnb_Europe11.pbix` connects to the Gold tables and contains:

- 4 KPI cards: total listings (51,707), average price (279.88), average guest satisfaction (92.63), superhost share (25.59%)
- Average price by city (bar chart)
- Scatter plot: average guest satisfaction (X) against average price (Y), one point per city
- Room type split (donut chart)
- Average price by room type
- Slicers for city and room type

The screenshot at the top of this page is the finished report.

## Tools

Python (pandas, kagglehub, zipfile) in Google Colab, PostgreSQL (Neon), Power BI Desktop.

## Notes

- The dataset is published on Kaggle; check its licence on the dataset page before
  reusing the data elsewhere.
- No credentials, connection strings or personal data are stored in this repository.
