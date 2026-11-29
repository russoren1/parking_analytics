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

### Autumn snapshot results

From 27 October to 27 November 2026, **292,204 of 332,145 raw measurements were usable (88.0%)**, covering **98 garages**. The balanced weekday/Saturday profile includes **97 garages**. The collector logged **3,072 of 3,072 scheduled slots (100%)**.

| H1 block | ΔR² added to garage effects | ΔR² added after the other block | Date-clustered p, alone / after |
|---|---:|---:|---:|
| Time | 0.24196 | 0.23731 | — / — |
| Weather | 0.00468 | 0.00002 | 0.0172 / 0.7707 |

H1 is supported by the ΔR² comparison across 40,413 garage-hours. The time block has 37 joint restrictions and the covariance clustered over 28 dates has rank 27, so the full-block Wald tests for time are unavailable.

| H2 outcome | Rain × type p, naive / clustered | Rain × city p, naive / clustered |
|---|---:|---:|
| Mean occupancy | 0.00098 / 0.00267 | 0.812 / 0.648 |
| Full-hour share at 95% | 0.0198 / 0.0547 | 0.980 / 0.958 |
| Full-hour share at 90% | 0.0159 / 0.0299 | 0.839 / 0.620 |

H2 is **not supported**. The point estimates go in the opposite direction. Estimated occupancy on rainy days is **1.36 pp lower in centre garages** (city-date-clustered 95% CI −2.75 to +0.04) and **2.57 pp higher in periphery garages** (95% CI +0.33 to +4.80). All six city intervals include zero. The direction of the type difference persists across 750, 1,000 and 1,250 m and both full-hour thresholds. The strength of evidence varies with those definitions. The model covers 2,683 garage-days from 98 garages and 6–7 rainy days per city. The analysis will be repeated with data through the final submission. See [Notebook 07](analysis/07_regression.ipynb).

One possible explanation for discussion is that rain shifts some hospital, university, park-and-ride and commuting trips at peripheral facilities toward cars, while some shopping trips to the centre are postponed or cancelled. The data contain no trip-purpose or mode-switch information to assess this conjecture.

## How the project works

```
 VPS (data collection, runs 24/7)                    GitHub Codespaces (analysis)
 ┌───────────────────────────────────────┐          ┌──────────────────────────────┐
 │ systemd timers start the notebooks    │          │ analysis/00 ... 10           │
 │ in data_collection/ with papermill:   │          │ read the data with the       │
 │  01a parking data   every 15 minutes  │          │ read-only user "analyst"     │
 │  01b weather data   once a day        │  ─────►  │ (SQLAlchemy + pandas)        │
 │  01c holidays       once a day        │  port    │                              │
 │  01d events         once a day        │  5432    │                              │
 │            ▼                          │          └──────────────────────────────┘
 │ PostgreSQL 16 + pgAdmin (Docker)      │
 └───────────────────────────────────────┘
```

The server only collects data and stores it in PostgreSQL. All analyses run in GitHub Codespaces, like in the course.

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
│   └── events_manual.csv              events entered manually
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
│   └── 10_sql_queries_postgres.ipynb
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
├── .gitignore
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
| Events | Structured event data (schema.org JSON-LD, iCal) on the web pages of the venues, plus `events_manual.csv` | The sources in `event_sources.csv` must be checked after the first run |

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
| `03_data_enrichment` | Align hourly weather, derive daily rain and join calendar and event coverage | `parking_data_enriched.csv` |
| `04_exploratory_data_analysis` | Descriptive statistics, daily profiles and balanced profile for the presentation | `fig4_daily_profile.png` |
| `05_map_parking_garages` | City maps of occupancy and interactive occupancy/cluster layers (run after 09) | `fig_map_occupancy.png`, `parking_garages_map.html` |
| `06_t_tests_and_anova` | H2 first check, descriptive Saturday rain counts and ANOVA with radius and distance sensitivity | – |
| `07_regression` | H1 and H2 with clustered inference and radius, distance and full-hour sensitivity | `fig_h1_delta_r2.png`, `fig_h2_rain_effects.png` |
| `08_classification` | Compare full-hour classification at 95% and 90% against a historical baseline on held-out dates | – |
| `09_kmeans_clustering` | Cluster normalised daily profiles, map their locations and test association with geographic type | `garage_clusters.csv`, `fig_cluster_profiles.png`, `fig_clusters_map.png` |
| [`10_sql_queries_postgres`](analysis/10_sql_queries_postgres.ipynb) | Query PostgreSQL from Python, with a schema audit, joins, aggregations and a window function | SQL and result tables in the notebook |

**5. Analysis window:** Work from the `analysis` directory. The shared SQL in `analysis/sql/usable_observations.sql` starts at midnight in Zurich on 27 October 2026. Its default exclusive end is 28 November 2026. Set the optional `PARKING_END_DATE` environment variable to extend the window, then rerun from Notebook 02. Notebook 04 reads the same cohort and the two query fragments in `analysis/slide_09_data_overview.sql`.

**6. Garage types.** Notebook 02 classifies a garage as `centre` within 1,000 m great-circle distance of the local shopping core. [shopping_centres.csv](analysis/shopping_centres.csv) records the six fixed address anchors and their sources. [garage_info.csv](analysis/garage_info.csv) records the reviewed garage coordinates, sources and types used in the clustering analysis.

**7. GIS and presentation figures.** Install `requirements.txt`, open Jupyter in `analysis` with the read-only `PG_*` settings above, and run Notebook 09 before Notebook 05. Both use the fixed 27 October to 27 November 2026 presentation window. Notebook 09 creates the cluster assignments used by Notebook 05. The three PNGs export at 200 dpi. `contextily` fetches basemap tiles and `pyproj` transforms WGS84 coordinates to Web Mercator. Set `CARTO_API_KEY` to use [CARTO Positron](https://carto.com/basemaps/apikey) for the static maps. With no key, the static maps use the grey swisstopo National Map. Rendering either basemap requires internet access. Matplotlib uses Inter when available, with DejaVu Sans as fallback. To use an Inter font from a separate directory, set `PARKING_FONT_DIR` to the folder with its TTF file.

Include the generated `analysis/parking_garages_map.html` in the Moodle ZIP. Git ignores this export. Open the HTML in a browser with internet access for Leaflet and the public swisstopo basemap. This makes the Moodle export usable without sharing a basemap key.

**Tips for working in the group**

- Commit and push often. Pull before you start working.
- To avoid merge conflicts, do not edit the same notebook at the same time. Copy a notebook for experiments (e.g. `07_regression_renato.ipynb`).
- Always keep the footer cell at the end of each notebook.

## Data Model (PostgreSQL)

| Table / View | Content |
|---|---|
| `parking_garages` | one row per garage (city, id, name, coordinates, first/last seen) |
| `parking_observations` | one row per garage and run every 15 minutes (free spaces, capacity, status, time of the source) |
| `zurich_garage_capacity` | capacity and coordinates of the garages in Zurich (geodata) |
| `weather_stations` | station used per city |
| `weather_hourly` | hourly weather per station (temperature, precipitation, sunshine, humidity, wind) |
| `holidays` | public and school holidays per canton (and school type group) |
| `events` | events per city and venue |
| `collection_log` | success or error of each source in each run |
| `v_parking_occupancy` | view: occupancy (0-1), local time and data age per observation |

## Events

There is no common open source for events. `01d_collect_event_data` reads the structured event data that many websites embed for search engines (schema.org JSON-LD) or calendar files (iCal). The entries in `event_sources.csv` are candidates and must be checked after the first run:

1. Look at the log at the end of `data_collection/runs/01d_collect_event_data_last_run.ipynb`.
2. For sources with an error or with 0 events, search the website of the venue for an events page or an iCal link and replace the URL, or set `active` to `0`.
3. Large events without a usable web page (e.g. football matches, fairs) can be entered in `events_manual.csv` (local time, format `2026-11-08 16:30`).

Before scraping a website, check its terms of use and robots.txt. The notebook requests each page only once a day.
