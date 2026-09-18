{{
  config(
    materialized = 'table'
  )
}}

-- Grain: 1 row per GA4 event, scoped to sessions only (session_id not null).
-- Source: Google Merchandise Store GA4 export sample (Nov 2020 - Jan 2021).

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

        -- Flag conservé ici (non filtré) : GA4 remplace source/medium par "(data deleted)"
        -- après expiration de la rétention, voir macros/channel_grouping.sql.
        {{ ga4_is_traffic_data_deleted('traffic_source.medium', 'traffic_source.source') }} as is_traffic_data_deleted,

        -- Réplique default_channel_group de GA4 car absent de cet export sample 2020-2021.
        {{ ga4_is_marketing_traffic('traffic_source.medium', 'traffic_source.name') }} as is_marketing_traffic,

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
    is_traffic_data_deleted,
    is_marketing_traffic,
    device_category,
    os,
    country,
    city,
    purchase_revenue,
    coalesce(is_engaged_raw, 0) = 1 as is_engaged
from flattened
where session_id is not null
