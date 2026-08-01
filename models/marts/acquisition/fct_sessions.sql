{{ config(materialized='table') }}

-- Grain: 1 row per session (user_pseudo_id x session_id).
--
-- Note vs. the original sql/02_user_acquisition.sql: that query grouped by
-- (user_pseudo_id, session_id, session_date, channel, source, medium,
-- is_engaged) — meaning a session whose `is_engaged` flag differed across
-- its own events was silently split into two rows and double-counted in
-- total_sessions. Here we aggregate is_engaged with max() so a session is
-- engaged if *any* of its events were, and every session collapses to
-- exactly one row.

with events as (

    select * from {{ ref('stg_ga4__events') }}

),

sessions as (

    select
        user_pseudo_id,
        session_id,
        min(event_date) as session_date,
        any_value(channel) as channel,
        any_value(traffic_source) as traffic_source,
        any_value(traffic_medium) as traffic_medium,
        any_value(device_category) as device_category,
        any_value(country) as country,
        countif(event_name = 'purchase') > 0 as converted,
        round(sum(purchase_revenue), 2) as session_revenue,
        max(is_engaged) as is_engaged
    from events
    group by user_pseudo_id, session_id

)

select * from sessions
