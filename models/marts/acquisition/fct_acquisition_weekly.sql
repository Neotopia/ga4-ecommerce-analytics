{{ config(materialized='table') }}

-- Grain: 1 row per (week x channel). Reused from sql/05_business_playbook.sql
-- Q1, now channel-consistent thanks to the shared macro. This is the table
-- the "Acquisition by channel" dashboard panel reads from, and the table
-- the WoW anomaly test (tests/assert_acquisition_wow_drop.sql) runs on.

with sessions as (

    select * from {{ ref('fct_sessions') }}

),

weekly as (

    select
        date_trunc(session_date, week(monday)) as week,
        channel,
        count(*) as total_sessions,
        count(distinct user_pseudo_id) as unique_users,
        countif(converted) as conversions,
        round(safe_divide(countif(converted), count(*)) * 100, 2) as conversion_rate_pct,
        round(sum(session_revenue), 2) as total_revenue,
        round(safe_divide(sum(session_revenue), nullif(countif(converted), 0)), 2) as avg_order_value
    from sessions
    group by week, channel

)

select
    week,
    channel,
    total_sessions,
    unique_users,
    conversions,
    conversion_rate_pct,
    total_revenue,
    avg_order_value,

    lag(total_sessions) over (partition by channel order by week) as prev_week_sessions,
    round(safe_divide(
        total_sessions - lag(total_sessions) over (partition by channel order by week),
        lag(total_sessions) over (partition by channel order by week)
    ) * 100, 1) as sessions_growth_wow_pct,

    lag(total_revenue) over (partition by channel order by week) as prev_week_revenue,
    round(safe_divide(
        total_revenue - lag(total_revenue) over (partition by channel order by week),
        lag(total_revenue) over (partition by channel order by week)
    ) * 100, 1) as revenue_growth_wow_pct

from weekly
order by channel, week
