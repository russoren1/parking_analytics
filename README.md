```text
██████╗  █████╗ ██████╗ ██╗  ██╗██╗███╗   ██╗ ██████╗
██╔══██╗██╔══██╗██╔══██╗██║ ██╔╝██║████╗  ██║██╔════╝
██████╔╝███████║██████╔╝█████╔╝ ██║██╔██╗ ██║██║  ███╗
██╔═══╝ ██╔══██║██╔══██╗██╔═██╗ ██║██║╚██╗██║██║   ██║
██║     ██║  ██║██║  ██║██║  ██╗██║██║ ╚████║╚██████╔╝
╚═╝     ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚═╝╚═╝  ╚═══╝ ╚═════╝

 █████╗ ███╗   ██╗ █████╗ ██╗     ██╗   ██╗████████╗██╗ ██████╗███████╗
██╔══██╗████╗  ██║██╔══██╗██║     ╚██╗ ██╔╝╚══██╔══╝██║██╔════╝██╔════╝
███████║██╔██╗ ██║███████║██║      ╚████╔╝    ██║   ██║██║     ███████╗
██╔══██║██║╚██╗██║██╔══██║██║       ╚██╔╝     ██║   ██║██║     ╚════██║
██║  ██║██║ ╚████║██║  ██║███████╗   ██║      ██║   ██║╚██████╗███████║
╚═╝  ╚═╝╚═╝  ╚═══╝╚═╝  ╚═╝╚══════╝   ╚═╝      ╚═╝   ╚═╝ ╚═════╝╚══════╝

russoren@students.zhaw.ch
schjan06@students.zhaw.ch
cabdiabd@students.zhaw.ch


```
**Module:** `Data Analytics - HS 2026`

# Parking Analytics

Data Analytics project at ZHAW: occupancy of parking garages in Swiss cities.

**Research question:** Which factors explain the occupancy of parking garages in Zurich, St. Gallen, Basel, Bern, Lucerne and Winterthur, and does the influence of these factors (especially the weather) differ between the cities and between types of parking garages (city centre vs. periphery)?

- **H1 · Time beats weather.** Hour and weekday explain occupancy far better than weather. Commuting routines and opening hours give a reason to expect recurring time patterns. The hourly weather block includes rain (at least 0.1 mm) and temperature.
- **H2 · Rain hits the centre harder.** On rainy days, centre garages fill up more than peripheral ones, and the association differs between cities. Shopping and leisure trips to the centre are flexible. Public transport is a possible explanation for city differences and is discussed qualitatively. A rainy day has at least 1 mm of station precipitation between 10:00 and 18:00, Monday to Saturday, after aligning the hourly MeteoSwiss intervals.

<!-- RESULTS:START -->

### Final results: 27 October 2026 to 26 December 2026

**554,564 of 635,349 raw measurements are usable (87.3%)**. They cover **97 garages** (63 centre, 34 periphery) and give 139,135 garage-hours. The collector ran in 5,856 of 5,856 time slots.

**H1 · Time beats weather: supported.** Increase in R² (75,946 garage-hours):

| Block | ΔR² alone | ΔR² after the other block |
|---|---:|---:|
| Time | 0.21200 | 0.21117 |
| Weather | 0.00125 | 0.00041 |

On the last 11 days (Monday to Saturday), which the models have not seen, time lowers the RMSE from 24.6 pp (garage average and controls) to 22.3 pp.

**H2 · Rain hits the centre harder: not supported.** Adjusted difference between rainy and dry days (5,074 garage-days, errors clustered by city and date):

| | Effect | 95% CI | p |
|---|---:|---:|---:|
| Centre | -1.94 pp | -3.33 to -0.56 | p = 0.006 |
| Periphery | -0.01 pp | -2.67 to +2.65 | p = 0.995 |
| Centre minus periphery | -1.93 pp | -4.84 to +0.97 | p = 0.192 |

Joint tests: rain × type p = 0.192, rain × city p = 0.713. The difference between centre and periphery is not significant in the main model. Without public and school holidays it is -3.75 pp (p = 0.006), which is also the wrong direction for H2. In total, 2 of 13 overlapping checks are below 0.05. Rainy days per city: Bern 10, Basel 10, Lucerne 9, St. Gallen 10, Winterthur 11, Zurich 12.

**Other results**

- **Cities and types (ANOVA):** centre garages are 18.0 pp fuller than periphery garages (p < 0.001). The city means do not differ clearly (p = 0.641).
- **Full garages (classification):** not better than the baseline.
- **Usage profiles (k-means):** k = 3: All-day demand (54 garages), Shopping & evening (27 garages), Commuter (weekday) (15 garages). Link with the garage type: p = 0.094 (chi-squared), but this depends on the number of clusters. The elbow is at 3 to 4 groups, and we take the smaller number. The groups overlap (silhouette 0.27). The names describe the shape of the profile, not the purpose of a trip.
- **Events:** 58 large events count (Bern 18, Basel 5, Lucerne 5, St. Gallen 6, Winterthur 3, Zurich 21). From Monday to Saturday, 71 of 318 city-days have a large event, 34 are school holidays and 13 are public holidays.

<!-- RESULTS:END -->

The rules behind the verdicts are in [docs/DECISIONS.md](docs/DECISIONS.md). Public holidays, school holidays and large events are control variables in all regressions. We do not interpret their coefficients, because there are only a few holidays in the window. Details are in [Notebook 07](07_Regression/07_regression.ipynb).

A possible explanation for the H2 result: some shopping trips to the centre are postponed or cancelled when it rains. The data contain no trip purposes, so we cannot test this.

### Do the factors work the same way everywhere?

The second half of the research question. We added this comparison on 29 December, after the results of H1 and H2 were known, and wrote the rule down before calculating (decision 31). H1 and H2 do not change.

| Factor | Between the cities | Between centre and periphery |
|---|---|---|
| Core hours (10:00 to 18:00) | differs: +16.9 pp (Zurich) to +23.8 pp (St. Gallen) | differs: +23.6 pp and +14.8 pp |
| Saturday | differs: -10.3 pp (St. Gallen) to +3.4 pp (Lucerne) | differs: +1.0 pp and -6.1 pp |
| 10 °C warmer | no difference shown (p = 0.566) | -3.5 pp and -0.3 pp, not stable |
| Rainy day | no difference shown (p = 0.713) | no difference shown (p = 0.192) |

Time adds far more R² than weather in every city and for both garage types. For temperature, centre and periphery differ in the main model (p = 0.028), but no longer when both types get their own effect for each week or when the holidays are left out. The gap between centre and periphery on rainy days does not differ clearly between the cities either (p = 0.347). Some cities have only one to four periphery garages, so a missing difference does not prove that there is none.

## Prediction for the next week

On Sunday evening we predict every garage for every hour of the next week, from 06:00 to 22:00. [Notebook 11](11_Forecast/11_forecast.ipynb) tests this on five weeks that the models had not seen. The table shows the mean error in percentage points:

| Method | Four normal weeks | Christmas week |
|---|---:|---:|
| Usual pattern (no model) | 9.0 pp | 19.4 pp |
| Linear regression | 8.5 pp | 17.9 pp |
| Decision tree | 9.0 pp | 19.7 pp |
| Random forest | 8.1 pp | 19.2 pp |

- **How full?** In normal weeks the random forest is better than the usual pattern of the garage, but the gain is small. Linear regression is about as good. The decision tree is not better than the usual pattern.
- **Will it be full?** In normal weeks the forest finds 71% of the full hours, and 83% of its warnings are right (usual pattern: 64% and 78%).
- **Christmas week:** no method is reliable. Only 39% of the warnings of the forest are right.
- **Another garage:** for 78% of the warnings in normal weeks there is a garage within 500 m with a prediction below 85%. It really had room in 88% of these cases. The nearest garage without a prediction had room in 68%.

In Notebook 08 the models were not better than the baseline. Here they also know the value of last week, and every method gets its own limit for a warning. In normal weeks the prediction is a bit too low on average (1.9 pp). The rules were written down before the calculation (decisions 22 to 30 in [docs/DECISIONS.md](docs/DECISIONS.md)).

The notebook also writes two maps for a normal week without holidays and events. They do not know the last week, so their mean error is about 9 pp, the same as for the usual pattern.

- `parking_forecast_map.html` (created by the notebook, not in the repository): open it in a browser with internet access. Move the slider and click on a garage.
- [`parking_forecast_3d.kmz`](11_Forecast/parking_forecast_3d.kmz) (in the repository): open it in Google Earth Pro. It starts in Winterthur. The height of a column is the expected occupancy, the colour is the risk that the garage is full.

## Data quality and missing events

Some gaps remain in our data:

- Two garages sent the same number of free spaces for weeks: Kreuzbleiche (St. Gallen) since our first measurement and Rebgasse (Basel) since 30 October. Each single measurement looks valid, so they passed the filters we fixed in November. We kept them and show the problem instead of removing them by hand afterwards. H1 and H2 have the same verdict without them, but the order of the cities changes. We therefore do not say which city is the fullest.
- Parkhaus Messe Zürich is not in the analysis. Only 43% of its measurements are usable, and we need at least 50%.
- Some hourly rain values are missing: 14 in Lucerne, 13 in St. Gallen and 2 in Winterthur. In St. Gallen, 22 temperature values are missing too. We did not fill these gaps.

The event list is not complete:

- Concerts and Christmas markets often publish no visitor numbers. An event without a number does not count in the models.
- For 35 of our 158 researched events, we found no proof that they took place. They keep the status `planned` and do not count.
- The Super10Kampf in Zurich (12,000 visitors) does not count, because we found no start time.
- We did not search for events in smaller halls, congresses, women's leagues or trade fairs in Basel.
- Two numbers are rough. The 80,000 visitors of the Zibelemärit in Bern are an expected number. For the Basel Autumn Fair, we divided about one million visitors by 16 days.

## How the project works

```
 VPS (data collection, runs 24/7)                    GitHub Codespaces (analysis)
 ┌───────────────────────────────────────┐          ┌──────────────────────────────┐
 │ systemd timers start the notebooks    │          │ folders 00 and 02 to 11      │
 │ in 01_Data_Collection with papermill: │          │ read the data with the       │
 │  01a parking data   every 15 minutes  │          │ read-only user "analyst"     │
 │  01b weather data   once a day        │  ─────►  │ (SQLAlchemy + pandas)        │
 │  01c holidays       once a day        │  port    │                              │
 │  01d events         once a day        │  5432    │                              │
 │            ▼                          │          └──────────────────────────────┘
 │ PostgreSQL 16 + pgAdmin (Docker)      │
 └───────────────────────────────────────┘
```

The server only collects data and stores it in PostgreSQL. The analyses run in GitHub Codespaces, like in the course, or on a local copy of the database (see Part 3).

## Folder Structure

Each step of the project has its own numbered folder. It contains the notebook and the files that belong to it: input tables, figures and maps.

| Folder | Content |
|---|---|
| [`00_Data_Check`](00_Data_Check) | Is the data collection running and plausible? |
| [`01_Data_Collection`](01_Data_Collection) | Four notebooks that run on the VPS (parking, weather, holidays, events), list of the event web pages, researched events |
| [`02_Data_Preparation`](02_Data_Preparation) | Cleaning, hourly occupancy, garage types. Tables with the garage coordinates and shopping cores |
| [`03_Data_Enrichment`](03_Data_Enrichment) | Joins with weather, holidays and events. Creates the table for all later notebooks |
| [`04_Exploratory_Data_Analysis`](04_Exploratory_Data_Analysis) | Descriptive statistics and daily profiles |
| [`05_Maps`](05_Maps) | City maps and interactive map |
| [`06_T_Tests_and_ANOVA`](06_T_Tests_and_ANOVA) | First check of H2, ANOVA between the cities |
| [`07_Regression`](07_Regression) | Correlation, tests of H1 and H2, differences between cities and garage types |
| [`08_Classification`](08_Classification) | Full or not full, compared with a baseline |
| [`09_Clustering`](09_Clustering) | Usage profiles with k-means, chi-squared test |
| [`10_SQL_Queries`](10_SQL_Queries) | Queries on PostgreSQL with joins and aggregations |
| [`11_Forecast`](11_Forecast) | Prediction for the next week, interactive map and 3D map |
| [`shared`](shared) | Used by all notebooks: analysis window, database connection, cleaning rules as SQL |
| [`docs`](docs) | Our decisions and their reasons |
| [`server`](server) | Setup of the VPS: Docker, database tables, timers |

The notebooks pass their results on as files:

```
PostgreSQL ─► 02 ─► parking_data_prepared.csv ─► 03 ─► parking_data_enriched.csv ─► 04, 06, 07, 08, 10, 11
PostgreSQL ─► 09 ─► garage_clusters.csv ─► 05
```

These three CSV files are not in the repository, because the notebooks create them.

## Data Sources

| Data | Source | Notes |
|---|---|---|
| Parking Zurich | RSS feed of the parking guidance system, Open Data City of Zurich; capacity from the geodata «Öffentlich zugängliche Parkhäuser» | Some garages send no data for weeks (status `unknown`) |
| Parking St. Gallen | Open Data API daten.stadt.sg.ch | Name the source; commercial use only with permission |
| Parking Basel | Open Data API data.bs.ch (dataset 100088) | Coordinates included |
| Parking Bern | XML interface of parking-bern.ch | Name the source www.bernparking.ch, do not sell the data. Garages are called P01, P02, ... |
| Parking Lucerne | JSON interface of the website pls-luzern.ch | Not officially documented, may change |
| Parking Winterthur | WFS service of the City of Winterthur (Open Data) | Coordinates included |
| Weather | MeteoSwiss Open Data, SwissMetNet stations (hourly values) | Source: MeteoSwiss. Stations: SMA, STG, BAS, BER, LUZ and KLO (Kloten, closest to Winterthur) |
| Holidays | OpenHolidays API (public and school holidays per canton) | School holidays per canton, not per municipality |
| Events | Structured event data (schema.org JSON-LD, iCal) on the web pages of the venues, plus researched events in `events_manual.csv` | Every researched event has a source URL. Three web sources are active in `event_sources.csv` |

## Part 1: Setting up the VPS (once)

Requirements: Debian with Docker and the Docker Compose plugin, git.

**1. Clone the repository to the server**

```bash
sudo git clone https://github.com/<YOUR-ACCOUNT>/parking_analytics.git /opt/parking_analytics
sudo chown -R $USER /opt/parking_analytics
cd /opt/parking_analytics/server
```

For a private repository, use a deploy key or a personal access token (read-only).

**2. Set the passwords**

```bash
cp .env.example .env
sed -i "s/^POSTGRES_PASSWORD=.*/POSTGRES_PASSWORD=$(openssl rand -hex 24)/" .env
sed -i "s/^ANALYST_PASSWORD=.*/ANALYST_PASSWORD=$(openssl rand -hex 24)/" .env
sed -i "s/^PGADMIN_PASSWORD=.*/PGADMIN_PASSWORD=$(openssl rand -hex 16)/" .env
nano .env        # set PGADMIN_EMAIL (your e-mail address for the pgAdmin login)
chmod 600 .env
```

**3. Start the database and pgAdmin, build the collector**

```bash
docker compose up -d db pgadmin
docker compose build collector
docker compose ps        # db should be "healthy"
```

The tables are created automatically when the database starts for the first time (`server/sql/`).

**4. Run each data collection notebook once**

```bash
docker compose run --rm -T collector 01a_collect_parking_data
docker compose run --rm -T collector 01b_collect_weather_data
docker compose run --rm -T collector 01c_collect_holiday_data
docker compose run --rm -T collector 01d_collect_event_data
```

The executed notebooks are saved in `01_Data_Collection/runs/`. Check the log table at the end of each notebook:
all six cities should be `ok` in 01a. In 01b, the line "Stations not found" should be empty.
In 01d, sources without events or with errors must be replaced in `event_sources.csv` (see "Events" below).

**5. Activate the timers**

```bash
sudo cp systemd/parking-notebook@.service systemd/collect-*.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now collect-parking.timer collect-weather.timer collect-holidays.timer collect-events.timer
systemctl list-timers 'collect-*'                                   # next runs
journalctl -u 'parking-notebook@01a_collect_parking_data' -n 30     # output of the last runs
```

If the repository is not in `/opt/parking_analytics`, change `WorkingDirectory` in `parking-notebook@.service`.

**6. Open port 5432 for the analysis in Codespaces**

Only the read-only user `analyst` can log in from outside (with password). The admin user `parking` is only allowed from inside the server.

```bash
sudo ufw allow 5432/tcp        # if ufw is used
```

**7. pgAdmin**

pgAdmin listens only on the server itself (`127.0.0.1:5050`). Access via SSH tunnel:

```bash
ssh -L 5050:localhost:5050 user@<VPS-IP>
# then open http://localhost:5050 and log in with PGADMIN_EMAIL / PGADMIN_PASSWORD
```

Or via Caddy (for the group, without own domain with a self-signed certificate, the browser shows a warning once):

```
https://<VPS-IP>:8443 {
    tls internal
    reverse_proxy 127.0.0.1:5050
}
```

The database is already registered in pgAdmin («Parking DB (admin)» and «Parking DB (read-only)»). The password is asked when connecting.

**8. Backup (daily)**

```bash
mkdir -p /opt/parking_analytics/server/backups
crontab -e
# add:
30 3 * * * cd /opt/parking_analytics/server && docker compose exec -T db pg_dump -U parking -Fc parking > backups/parking_$(date +\%F).dump
```

**Updating the server**

```bash
cd /opt/parking_analytics && git pull
```

The notebooks are read at each run, a rebuild is only needed if `server/requirements.txt` or the `Dockerfile` changes (`docker compose build collector`).

## Part 2: Working in GitHub Codespaces (every group member)

**1. Access to the repository:** the owner adds all group members as collaborators.

**2. Codespaces secrets:** GitHub → repository → Settings → Secrets and variables → Codespaces → New repository secret:

| Name | Value |
|---|---|
| `PG_HOST` | IP address of the VPS |
| `PG_PASSWORD` | `ANALYST_PASSWORD` from `server/.env` |

(Alternatively, each member creates the two secrets in the personal settings: GitHub → Settings → Codespaces → Secrets, with access to this repository.)

**3. Create a Codespace:** Code → Codespaces → Create codespace. The libraries are installed automatically (`requirements.txt`). Wait until the postCreateCommand has finished.

**4. Run the notebooks in this order: 02, 03, 04, 06, 07, 08, 09, 05, 10, 11.** Notebook 05 comes after 09, because its map shows the clusters. Notebook 00 only checks the data collection and can run at any time.

| Notebook | Content | Output |
|---|---|---|
| [`00_check_data_collection`](00_Data_Check/00_check_data_collection.ipynb) | Is the data collection running? Plausibility checks | – |
| [`02_data_preparation`](02_Data_Preparation/02_data_preparation.ipynb) | Audit the observation filters, calculate hourly occupancy and assign geographic garage types | `parking_data_prepared.csv` |
| [`03_data_enrichment`](03_Data_Enrichment/03_data_enrichment.ipynb) | Align hourly weather, derive daily rain and join holidays and large events, with a row count for each join | `parking_data_enriched.csv` |
| [`04_exploratory_data_analysis`](04_Exploratory_Data_Analysis/04_exploratory_data_analysis.ipynb) | Descriptive statistics, daily profiles and balanced profile for the presentation | `fig4_daily_profile.png` |
| [`06_t_tests_and_anova`](06_T_Tests_and_ANOVA/06_t_tests_and_anova.ipynb) | H2 first check, Levene test, ANOVA (also with HC3) with radius and distance sensitivity | – |
| [`07_regression`](07_Regression/07_regression.ipynb) | Correlation and VIF, H1 and H2 with calendar and event controls, clustered inference, tests on held-out days, sensitivity checks and a comparison of the factors between cities and garage types | `fig_correlation.png`, `fig_h1_delta_r2.png`, `fig_h2_rain_effects.png`, `fig_factors_by_group.png` |
| [`08_classification`](08_Classification/08_classification.ipynb) | Compare full-hour classification at 95% and 90% against a historical baseline on random and on the last days | `fig_classification.png` |
| [`09_kmeans_clustering`](09_Clustering/09_kmeans_clustering.ipynb) | Cluster normalised daily profiles, map their locations and test association with geographic type | `garage_clusters.csv`, `fig_cluster_profiles.png`, `fig_clusters_map.png` |
| [`05_map_parking_garages`](05_Maps/05_map_parking_garages.ipynb) | City maps of occupancy and interactive occupancy/cluster layers | `fig_map_occupancy.png`, [`parking_garages_map.html`](05_Maps/parking_garages_map.html) |
| [`10_sql_queries_postgres`](10_SQL_Queries/10_sql_queries_postgres.ipynb) | Query PostgreSQL from Python, with joins (weather, holidays, events), aggregations and a window function | SQL and result tables in the notebook |
| [`11_forecast`](11_Forecast/11_forecast.ipynb) | Prediction for the next week with a rolling test, nearest free garage, interactive map and 3D map | `fig_forecast_*.png`, `fig_location_zurich.png`, `parking_forecast_map.html`, `parking_forecast_3d.kmz` |

**5. Analysis window.** The window is defined only in [analysis_window.json](shared/analysis_window.json) and read by `config.py`. `config.py` is in the folder `shared`. All dates are local (Europe/Zurich), and the end date is exclusive. The environment variable `PARKING_END_DATE` overrides the end date, for example `PARKING_END_DATE=2026-11-28` for the autumn window. Run all notebooks again after a change, in the order above. The notebooks also save their key numbers in `shared/results_summary.json`. Git ignores this file.

**Public holidays.** The daily profiles, the map, the ANOVA and the clusters (Notebooks 04, 05, 06 and 09) leave out public holidays and show a comparison with them. The regressions, the classification and the prediction (07, 08 and 11) keep these days and use a control variable.

**6. Garage types.** Notebook 02 classifies a garage as `centre` within 1,000 m great-circle distance of the local shopping core. [shopping_centres.csv](02_Data_Preparation/shopping_centres.csv) records the six fixed address anchors and their sources. [garage_info.csv](02_Data_Preparation/garage_info.csv) records the reviewed garage coordinates, sources and types used in the clustering analysis.

**7. GIS and presentation figures.** Install `requirements.txt`, start Jupyter with the read-only `PG_*` settings above, and run Notebook 09 before Notebook 05. Both use the window from `config.py`. Notebook 09 creates the cluster assignments used by Notebook 05. The figures export at 200 dpi. `contextily` fetches basemap tiles and `pyproj` transforms WGS84 coordinates to Web Mercator. Set `CARTO_API_KEY` to use [CARTO Positron](https://carto.com/basemaps/apikey) for the static maps. With no key, the static maps use the grey swisstopo National Map. Rendering either basemap requires internet access. Matplotlib uses Inter when available, with DejaVu Sans as fallback. To use an Inter font from a separate directory, set `PARKING_FONT_DIR` to the folder with its TTF file.

[parking_garages_map.html](05_Maps/parking_garages_map.html) shows all 97 garages with their occupancy and usage profile. GitHub only shows the source code of an HTML file, so download it and open it in a browser. It needs internet access for the map background, but no key.

**Tips for working in the group**

- Commit and push often. Pull before you start working.
- To avoid merge conflicts, do not edit the same notebook at the same time. Copy a notebook for experiments (e.g. `07_regression_renato.ipynb`).
- Always keep the footer cell at the end of each notebook.

## Part 3: Working with a local copy of the database

You can also analyse a dump of the database without access to the server. You need PostgreSQL 16 with a database `parking`, an owner `parking` and a read-only user `analyst`. Dumps and passwords never belong in the repository.

```bash
pg_restore --no-owner --no-privileges -U parking -d parking <dump file>
psql -U parking -d parking -f server/sql/03_extend_events.sql
psql -U parking -d parking -c "GRANT SELECT ON ALL TABLES IN SCHEMA public TO analyst"
```

If the dump comes from the server, run `01d_collect_event_data` once with the owner to load the events from `events_manual.csv`. Then set `PG_HOST`, `PG_PORT`, `PG_DATABASE`, `PG_USER` and `PG_PASSWORD` for the read-only user and run the notebooks. The weather of a day is complete only after the collector run at about 08:10 on the next day.

## Data Model (PostgreSQL)

| Table / View | Content |
|---|---|
| `parking_garages` | one row per garage (city, id, name, coordinates, first/last seen) |
| `parking_observations` | one row per garage and run every 15 minutes (free spaces, capacity, status, time of the source) |
| `zurich_garage_capacity` | capacity and coordinates of the garages in Zurich (geodata) |
| `weather_stations` | station used per city |
| `weather_hourly` | hourly weather per station (temperature, precipitation, sunshine, humidity, wind) |
| `holidays` | public and school holidays per canton (and school type group) |
| `events` | events per city and venue with category, visitors per day, size class, coordinates, status and source |
| `collection_log` | success or error of each source in each run |
| `v_parking_occupancy` | view: occupancy (0-1), local time and data age per observation |

## Events

There is no common open source for events. `01d_collect_event_data` therefore combines two ways:

1. **Web sources** in `event_sources.csv`: structured event data (schema.org JSON-LD) or calendar files (iCal). Sources that deliver nothing usable are set to `active = 0` with the reason.
2. **Researched events** in `events_manual.csv` (local time, format `2026-11-08 16:30`). Every row has a source URL. Visitor numbers are per day. If no number is published, the field stays empty.

An event counts in the analysis only if it took place (`status = held`), has a documented visitor number of at least 5,000 per day and a known start time. Future events are `planned` and do not count. The rules are in [docs/DECISIONS.md](docs/DECISIONS.md) (6 to 11 and 21) and in Notebook 03.

The notebook adds the event columns to an existing database itself (`server/sql/03_extend_events.sql`) and can run repeatedly without creating duplicates.

Before scraping a website, check its terms of use and robots.txt. The notebook requests each page only once a day.
