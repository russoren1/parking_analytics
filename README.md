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

<!-- RESULTS:START (written by analysis/update_readme.py) -->

### Final results: 27 October 2026 to 26 December 2026

**554,564 of 635,349 raw measurements are usable (87.3%)**. They cover **97 garages** (63 centre, 34 periphery) and give 139,135 garage-hours. The collector ran in 5,856 of 5,856 time slots.

**H1 · Time beats weather: supported.** Increase in R² (75,946 garage-hours):

| Block | ΔR² alone | ΔR² after the other block |
|---|---:|---:|
| Time | 0.21200 | 0.21117 |
| Weather | 0.00125 | 0.00041 |

On the last 11 days, which the models have not seen, time lowers the RMSE from 24.6 pp (garage average and controls) to 22.3 pp.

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
- **Usage profiles (k-means):** k = 2: All-day demand (72 garages), Commuter (weekday) (24 garages). Link with the garage type: p = 0.085 (chi-squared), but this depends on the number of clusters and on whether public holidays are included. The names describe the shape of the profile, not the purpose of a trip.
- **Events:** 58 large events count (Bern 18, Basel 5, Lucerne 5, St. Gallen 6, Winterthur 3, Zurich 21). From Monday to Saturday, 71 of 318 city-days have a large event, 34 are school holidays and 13 are public holidays.

All numbers come from [results_summary.json](analysis/results_summary.json), which the notebooks write.

<!-- RESULTS:END -->

The verdicts follow rules that are written down in [docs/DECISIONS.md](docs/DECISIONS.md). Public holidays, school holidays and large events are control variables in all regressions. Their coefficients are not interpreted, because the window has very few holidays. Details are in [Notebook 07](analysis/07_regression.ipynb), limits of the data in [docs/OPEN_POINTS.md](docs/OPEN_POINTS.md).

A possible explanation for the H2 result: some shopping trips to the centre are postponed or cancelled when it rains. The data contain no trip purposes, so we cannot test this.

## How the project works

```
 VPS (data collection, runs 24/7)                    GitHub Codespaces (analysis)
 ┌───────────────────────────────────────┐          ┌──────────────────────────────┐
 │ systemd timers start the notebooks    │          │ analysis/00, 02 ... 10       │
 │ in data_collection/ with papermill:   │          │ read the data with the       │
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

```
parking_analytics/
│
├── .devcontainer/
│   └── devcontainer.json              Codespaces (Python 3.11, like the course)
├── .vscode/
│   └── settings.json
│
├── data_collection/                   runs on the VPS
│   ├── 01a_collect_parking_data.ipynb
│   ├── 01b_collect_weather_data.ipynb
│   ├── 01c_collect_holiday_data.ipynb
│   ├── 01d_collect_event_data.ipynb
│   ├── event_sources.csv              web pages of the event venues
│   └── events_manual.csv              researched events with source and visitor number
│
├── analysis/                          runs in GitHub Codespaces
│   ├── 00_check_data_collection.ipynb
│   ├── 02_data_preparation.ipynb
│   ├── 03_data_enrichment.ipynb
│   ├── 04_exploratory_data_analysis.ipynb
│   ├── 05_map_parking_garages.ipynb
│   ├── 06_t_tests_and_anova.ipynb
│   ├── 07_regression.ipynb
│   ├── 08_classification.ipynb
│   ├── 09_kmeans_clustering.ipynb
│   ├── 10_sql_queries_postgres.ipynb
│   ├── analysis_window.json           start and end of the analysis window
│   ├── config.py                      window, database connection, saving of results
│   ├── results_summary.json           all key numbers, written by the notebooks
│   ├── compare_results.py             compares two versions of the results
│   ├── check_regression.py            checks that the autumn results are still reproduced
│   ├── update_readme.py               writes the results section of this file
│   └── sql/                           shared cleaning rules as SQL
│
├── docs/
│   ├── DECISIONS.md                   decisions and their reasons
│   ├── FINAL_UPDATE.md                steps and texts for the final data
│   ├── OPEN_POINTS.md                 gaps in the data and open work
│   └── QUESTIONS.md                   short answers to likely questions
│
├── presentation/                      the PPTX and PDF stay outside of Git
│   ├── update_presentation.py         writes new numbers and figures into the deck
│   └── slide_bindings.json            which number of the results belongs where
│
├── server/                            setup of the VPS
│   ├── docker-compose.yml             PostgreSQL, pgAdmin, collector
│   ├── Dockerfile                     image of the collector (python:3.11)
│   ├── requirements.txt               libraries of the collector
│   ├── .env.example                   passwords (template)
│   ├── sql/                           tables, views, read-only user
│   ├── pgadmin/servers.json           pre-registered database in pgAdmin
│   ├── scripts/run_notebook.sh        runs one notebook with papermill
│   └── systemd/                       timers of the data collection
│
├── run_all.sh                         runs all analysis notebooks in the right order
├── update_data.sh                     repeats the analysis with a new database dump
├── .gitignore
├── AI_USAGE.md
├── README.md
└── requirements.txt                   libraries of the analysis (Codespaces)
```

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

The executed notebooks are saved in `data_collection/runs/`. Check the log table at the end of each notebook:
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

**4. Run the notebooks in this order:**

| Notebook | Content | Output |
|---|---|---|
| `00_check_data_collection` | Is the data collection running? Plausibility checks | – |
| `02_data_preparation` | Audit the observation filters, calculate hourly occupancy and assign geographic garage types | `parking_data_prepared.csv` |
| `03_data_enrichment` | Align hourly weather, derive daily rain and join holidays and large events, with a row count for each join | `parking_data_enriched.csv` |
| `04_exploratory_data_analysis` | Descriptive statistics, daily profiles and balanced profile for the presentation | `fig4_daily_profile.png` |
| `05_map_parking_garages` | City maps of occupancy and interactive occupancy/cluster layers (run after 09) | `fig_map_occupancy.png`, `parking_garages_map.html` |
| `06_t_tests_and_anova` | H2 first check, Levene test, ANOVA (also with HC3) with radius and distance sensitivity | – |
| `07_regression` | Correlation and VIF, H1 and H2 with calendar and event controls, clustered inference, tests on held-out days and sensitivity checks | `fig_correlation.png`, `fig_h1_delta_r2.png`, `fig_h2_rain_effects.png` |
| `08_classification` | Compare full-hour classification at 95% and 90% against a historical baseline on random and on the last days | `fig_classification.png` |
| `09_kmeans_clustering` | Cluster normalised daily profiles, map their locations and test association with geographic type | `garage_clusters.csv`, `fig_cluster_profiles.png`, `fig_clusters_map.png` |
| [`10_sql_queries_postgres`](analysis/10_sql_queries_postgres.ipynb) | Query PostgreSQL from Python, with joins (weather, holidays, events), aggregations and a window function | SQL and result tables in the notebook |

**5. Analysis window.** The window is defined only in [analysis_window.json](analysis/analysis_window.json) and read by `config.py`. All dates are local (Europe/Zurich), and the end date is exclusive. The environment variable `PARKING_END_DATE` overrides the end date, for example `PARKING_END_DATE=2026-11-28` for the autumn window. Run all notebooks again after a change:

```bash
./run_all.sh                 # Notebooks 02 to 10 in the right order
./run_all.sh --with-check    # also Notebook 00
```

The script stops at the first error. The notebooks save their key numbers in `results_summary.json`.

**Public holidays.** The daily profiles, the map, the ANOVA and the clusters (Notebooks 04, 05, 06 and 09) leave out public holidays and show a comparison with them. The regressions and the classification (07 and 08) keep these days and use a control variable.

**6. Garage types.** Notebook 02 classifies a garage as `centre` within 1,000 m great-circle distance of the local shopping core. [shopping_centres.csv](analysis/shopping_centres.csv) records the six fixed address anchors and their sources. [garage_info.csv](analysis/garage_info.csv) records the reviewed garage coordinates, sources and types used in the clustering analysis.

**7. GIS and presentation figures.** Install `requirements.txt`, open Jupyter in `analysis` with the read-only `PG_*` settings above, and run Notebook 09 before Notebook 05. Both use the window from `config.py`. Notebook 09 creates the cluster assignments used by Notebook 05. The figures export at 200 dpi. `contextily` fetches basemap tiles and `pyproj` transforms WGS84 coordinates to Web Mercator. Set `CARTO_API_KEY` to use [CARTO Positron](https://carto.com/basemaps/apikey) for the static maps. With no key, the static maps use the grey swisstopo National Map. Rendering either basemap requires internet access. Matplotlib uses Inter when available, with DejaVu Sans as fallback. To use an Inter font from a separate directory, set `PARKING_FONT_DIR` to the folder with its TTF file.

Include the generated `analysis/parking_garages_map.html` in the Moodle ZIP. Git ignores this export. Open the HTML in a browser with internet access for Leaflet and the public swisstopo basemap. This makes the Moodle export usable without sharing a basemap key.

**Tips for working in the group**

- Commit and push often. Pull before you start working.
- To avoid merge conflicts, do not edit the same notebook at the same time. Copy a notebook for experiments (e.g. `07_regression_renato.ipynb`).
- Always keep the footer cell at the end of each notebook.

## Part 3: Working with a local copy of the database

A dump of the database can be analysed locally without access to the server. This needs PostgreSQL 16 on the own computer with two users: an owner (`PG_ADMIN_USER`, `PG_ADMIN_PASSWORD`) and a read-only user (`PG_USER`, `PG_PASSWORD`). The settings are read from the environment or from `~/.local/share/parking-analytics/local.env`. This file and the dumps never belong in the repository.

```bash
./update_data.sh input/<dump file> 2026-12-27            # last day inclusive, marked as provisional
./update_data.sh input/<dump file> 2026-12-27 --final    # marked as final
```

The script restores the dump into a new database, sets the read rights, adds the event columns and the events, and checks that all time slots and weather hours exist up to the last day. If something is missing, it stops. Then it runs all notebooks and compares the old and new values of `results_summary.json`. [docs/FINAL_UPDATE.md](docs/FINAL_UPDATE.md) lists the steps after that. The weather of a day is complete only after the collector run at about 08:10 on the next day.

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

An event counts in the analysis only if it took place (`status = held`), has a documented visitor number of at least 5,000 per day and a known start time. Future events are `planned` and do not count. The rules are in [docs/DECISIONS.md](docs/DECISIONS.md) (6 to 11).

The notebook adds the event columns to an existing database itself (`server/sql/03_extend_events.sql`) and can run repeatedly without creating duplicates.

Before scraping a website, check its terms of use and robots.txt. The notebook requests each page only once a day.
