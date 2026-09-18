{{ config(materialized='table') }}

-- Grain: 1 row per device category.
-- Noms de colonnes alignés avec fct_funnel_by_channel : configs Looker Studio partagées.

select
    device_category,
    count(distinct case when event_name = 'session_start' then user_pseudo_id end) as sessions,
    count(distinct case when event_name = 'view_item' then user_pseudo_id end) as viewed_item,
    count(distinct case when event_name = 'add_to_cart' then user_pseudo_id end) as added_to_cart,
    count(distinct case when event_name = 'begin_checkout' then user_pseudo_id end) as started_checkout,
    count(distinct case when event_name = 'purchase' then user_pseudo_id end) as purchased,
    round(safe_divide(
        count(distinct case when event_name = 'purchase' then user_pseudo_id end),
        count(distinct case when event_name = 'session_start' then user_pseudo_id end)
    ) * 100, 2) as conversion_rate_pct
from {{ ref('stg_ga4__events') }}
group by device_category
order by sessions desc
