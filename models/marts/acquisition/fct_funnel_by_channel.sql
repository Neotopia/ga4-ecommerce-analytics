{{ config(materialized='table') }}

-- Grain: 1 row per channel. Ported from sql/03_conversion_funnel.sql Query 2
-- ("which channels bring users who convert best?"). Not covered by the new
-- dbt marts until this file — kept explicitly so no analytical content
-- from the old repo was silently dropped in the migration.

select
    channel,
    count(distinct case when event_name = 'session_start' then user_pseudo_id end) as sessions,
    count(distinct case when event_name = 'view_item' then user_pseudo_id end) as viewed_item,
    count(distinct case when event_name = 'add_to_cart' then user_pseudo_id end) as added_to_cart,
    count(distinct case when event_name = 'begin_checkout' then user_pseudo_id end) as started_checkout,
    count(distinct case when event_name = 'purchase' then user_pseudo_id end) as purchased,
    round(safe_divide(
        count(distinct case when event_name = 'purchase' then user_pseudo_id end),
        count(distinct case when event_name = 'session_start' then user_pseudo_id end)
    ) * 100, 2) as end_to_end_cvr_pct
from {{ ref('stg_ga4__events') }}
group by channel
order by sessions desc
