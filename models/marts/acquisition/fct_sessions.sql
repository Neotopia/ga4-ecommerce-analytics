{{ config(materialized='table') }}

-- Grain: 1 row per session (user_pseudo_id x session_id).
-- is_engaged agrégé par max() : sans ça, un flag qui diffère entre événements
-- d'une même session la scinde en plusieurs lignes et double-compte total_sessions.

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
