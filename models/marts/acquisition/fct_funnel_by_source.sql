{{ config(materialized='table') }}

-- Grain: 1 row per (channel, traffic_source, traffic_medium, traffic_campaign).
-- Combinaisons < 20 sessions exclues : filtre la traîne de referrers isolés.
--
-- Lignes is_traffic_data_deleted exclues ici : pas de channel attribuable à ce grain.
-- Comptées ailleurs (fct_funnel_by_channel, fct_funnel_stage) en "Other".

select
    channel,
    traffic_source,
    traffic_medium,
    traffic_campaign,
    is_marketing_traffic,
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
where not is_traffic_data_deleted
group by channel, traffic_source, traffic_medium, traffic_campaign, is_marketing_traffic
having sessions >= 20
order by sessions desc
