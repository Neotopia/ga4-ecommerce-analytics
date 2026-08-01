{{
  config(
    materialized = 'table'
  )
}}

-- Grain: 1 row per GA4 event, scoped to sessions only (session_id not null).
-- Source: real, obfuscated production events from the Google Merchandise
-- Store (Nov 2020 - Jan 2021), Google's public GA4 BigQuery export sample.
--
-- Field extraction (UNNEST of event_params, ga_session_id, geo, device)
-- is reused directly from the old sql/01_explore_ga4_schema.sql and
-- sql/02_user_acquisition.sql — that logic didn't need to change, it just
-- needed to live in one place instead of five.

with source as (

    select *
    from `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
    where _table_suffix between '{{ var("start_date") }}' and '{{ var("end_date") }}'

),

flattened as (

    select
        user_pseudo_id,
        event_name,
        event_timestamp,
        parse_date('%Y%m%d', event_date) as event_date,

        (
            select value.int_value
            from unnest(event_params)
            where key = 'ga_session_id'
        ) as session_id,

        (
            select value.int_value
            from unnest(event_params)
            where key = 'session_engaged'
        ) as is_engaged_raw,

        (
            select value.string_value
            from unnest(event_params)
            where key = 'page_location'
        ) as page_location,

        traffic_source.source as traffic_source,
        traffic_source.medium as traffic_medium,
        traffic_source.name as traffic_campaign,

        {{ ga4_channel_grouping('traffic_source.medium', 'traffic_source.source') }} as channel,

        device.category as device_category,
        device.operating_system as os,
        geo.country as country,
        geo.city as city,

        ecommerce.purchase_revenue as purchase_revenue

    from source

)

select
    user_pseudo_id,
    session_id,
    event_name,
    event_timestamp,
    event_date,
    page_location,
    traffic_source,
    traffic_medium,
    traffic_campaign,
    channel,
    device_category,
    os,
    country,
    city,
    purchase_revenue,
    coalesce(is_engaged_raw, 0) = 1 as is_engaged
from flattened
where session_id is not null
