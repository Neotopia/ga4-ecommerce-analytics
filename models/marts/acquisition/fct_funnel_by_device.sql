{{ config(materialized='table') }}

-- Grain: 1 row per device category. Ported from sql/03_conversion_funnel.sql
-- Query 3 ("do mobile users convert at a lower rate?"). Same rationale as
-- fct_funnel_by_channel — preserving the original's device-level cut.

select
    device_category,
    count(distinct case when event_name = 'session_start' then user_pseudo_id end) as sessions,
    count(distinct case when event_name = 'add_to_cart' then user_pseudo_id end) as add_to_cart,
    count(distinct case when event_name = 'purchase' then user_pseudo_id end) as purchases,
    round(safe_divide(
        count(distinct case when event_name = 'purchase' then user_pseudo_id end),
        count(distinct case when event_name = 'session_start' then user_pseudo_id end)
    ) * 100, 2) as conversion_rate_pct
from {{ ref('stg_ga4__events') }}
group by device_category
order by sessions desc
