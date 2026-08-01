{{ config(materialized='table') }}

-- Grain: 1 row per cohort_week, W0-W4 pivoted to columns. This is the
-- exact output shape of the original sql/04_retention_cohorts.sql Query 1
-- (a heatmap-ready table for Looker Studio), built on top of the
-- normalized long-format fct_retention_cohorts so the pivot logic isn't
-- duplicated anywhere else.

select
    cohort_week,
    max(case when week_number = 0 then cohort_users end) as cohort_size,
    max(case when week_number = 0 then retention_rate_pct end) as w0_pct,
    max(case when week_number = 1 then retention_rate_pct end) as w1_pct,
    max(case when week_number = 2 then retention_rate_pct end) as w2_pct,
    max(case when week_number = 3 then retention_rate_pct end) as w3_pct,
    max(case when week_number = 4 then retention_rate_pct end) as w4_pct
from {{ ref('fct_retention_cohorts') }}
group by cohort_week
order by cohort_week
