# GA4 Acquisition Analytics — dbt + BigQuery

[![BigQuery](https://img.shields.io/badge/BigQuery-4285F4?logo=googlebigquery&logoColor=white)](https://cloud.google.com/bigquery)
[![dbt](https://img.shields.io/badge/dbt-FF694B?logo=dbt&logoColor=white)](https://www.getdbt.com/)
[![GA4](https://img.shields.io/badge/GA4-E37400?logo=googleanalytics&logoColor=white)](https://developers.google.com/analytics/bigquery)

**Stack:** BigQuery · dbt · GA4

> Dataset: `bigquery-public-data.ga4_obfuscated_sample_ecommerce` — official Google sample, no setup required.

---

## Context

This project simulates an e-commerce company whose GA4 data is exported to BigQuery, with the following scenario:

The company has set up a monitoring dashboard (Looker Studio), built on BigQuery views and tables, which flagged two anomalies in the Nov 2020 - Jan 2021 window: an abnormal week-over-week acquisition drop on one channel, and a spike in the share of untracked ("Direct/(none)") traffic.

📊 [Monitoring dashboard](https://datastudio.google.com/u/0/reporting/c52cd936-0373-4b71-8708-1fe917199595)

The digital analyst in charge of the scope had to investigate the issue and find a way to be more proactive about detecting this kind of problem. Relying on someone manually checking a dashboard isn't reactive enough, so the analyst rebuilt the pipeline in dbt with singular tests that catch the same anomalies automatically, ahead of the root-cause analysis and recommendation.

---

## Stack

```mermaid
flowchart LR
    A["GA4 BigQuery Export<br/>(Google Merchandise Store)"] --> B[(BigQuery)]
    B --> C["dbt — staging"]
    C --> D["dbt — marts<br/>acquisition · funnel · retention"]
    D --> E["dbt tests<br/>anomaly detection"]
    D --> F["Looker Studio<br/>monitoring dashboard"]
    E -. anomaly flagged .-> G["Investigation<br/>root cause + recommendation"]
    F -. anomaly visible .-> G
```

---

## How to Run

1. Create a GCP project (the free [BigQuery Sandbox](https://console.cloud.google.com/bigquery) works, no billing required for this data volume)
2. `pip install dbt-bigquery`
3. Copy `profiles.yml.example` to `~/.dbt/profiles.yml` and set your `project`
4. From the repo root:
   ```
   dbt deps      # installs dbt_utils
   dbt run       # builds staging + marts
   dbt test      # generic tests
   ```

> The GA4 public dataset (`bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`) is queried directly in `stg_ga4__events.sql` — no import needed.

**Note on `dbt test`**: every test should pass **except** the two singular anomaly tests (`assert_acquisition_wow_drop`, `assert_direct_traffic_share_spike`). Those are expected to fail over the Nov 2020 - Jan 2021 window — that failure *is* the anomaly signal described above.

### Model lineage

```mermaid
flowchart TD
    stg[stg_ga4__events] --> sessions[fct_sessions]
    stg --> funnel[fct_funnel_stage]
    stg --> funnelchan[fct_funnel_by_channel]
    stg --> funneldev[fct_funnel_by_device]
    stg --> cohorts[fct_retention_cohorts]
    cohorts --> pivot[fct_retention_cohorts_pivot]
    sessions --> weekly[fct_acquisition_weekly]
    sessions --> ltv[fct_channel_ltv]
    weekly --> test1[["test: assert_acquisition_wow_drop"]]
    weekly --> test2[["test: assert_direct_traffic_share_spike"]]
```

---

## Data Visualization (Looker Studio)

📊 [Monitoring dashboard](https://datastudio.google.com/u/0/reporting/c52cd936-0373-4b71-8708-1fe917199595) — built on the 8 marts above.

> All marts are materialized as `table` (not `view`): staging already absorbs the raw event UNNEST once, and precomputed tables keep dashboard queries fast and cheap regardless of viewer traffic.

---

## Project Evolution

This project started as 5 standalone `.sql` files run directly in the BigQuery console. It was rebuilt as a dbt pipeline for testability and connecting scripts.

This is a personal project I keep iterating on to sharpen my analytics engineering skills alongside my digital analytics background.

---

## Author

**Lisa Momas** — Digital Analytics & Data  
[LinkedIn](https://www.linkedin.com/in/lisa-momas)
