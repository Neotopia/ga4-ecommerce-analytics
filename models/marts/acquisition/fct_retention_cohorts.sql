{{ config(materialized='table') }}

-- Grain: 1 row per (cohort_week x week_number since acquisition).
-- Reused from sql/04_retention_cohorts.sql Query 1 — including its design
-- choice of defining the cohort week from `session_start` (not
-- `first_visit`) and counting *any* event type as a return visit. Kept
-- as-is rather than "improved" to first_visit, since changing the
-- acquisition-event definition silently would change every number
-- downstream without a stated reason.

with first_visit as (

    select
        user_pseudo_id,
        date_trunc(min(event_date), week(monday)) as cohort_week
    from {{ ref('stg_ga4__events') }}
    where event_name = 'session_start'
    group by user_pseudo_id

),

user_activity as (

    select distinct
        user_pseudo_id,
        date_trunc(event_date, week(monday)) as activity_week
    from {{ ref('stg_ga4__events') }}

),

cohort_activity as (

    select
        f.cohort_week,
        date_diff(a.activity_week, f.cohort_week, week) as week_number,
        count(distinct a.user_pseudo_id) as active_users
    from first_visit f
    join user_activity a using (user_pseudo_id)
    where a.activity_week >= f.cohort_week
    group by f.cohort_week, week_number

),

cohort_size as (

    select
        cohort_week,
        count(distinct user_pseudo_id) as cohort_users
    from first_visit
    group by cohort_week

)

select
    c.cohort_week,
    c.week_number,
    c.active_users,
    s.cohort_users,
    round(safe_divide(c.active_users, s.cohort_users) * 100, 1) as retention_rate_pct
from cohort_activity c
join cohort_size s using (cohort_week)
where s.cohort_users >= {{ var('min_cohort_size') }}
order by c.cohort_week, c.week_number
