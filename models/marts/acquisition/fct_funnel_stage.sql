{{ config(materialized='table') }}

-- Grain: 1 row per funnel stage, with the share of all users who stalled
-- there. Reused from sql/05_business_playbook.sql Q3 (churn signal).

with user_funnel as (

    select
        user_pseudo_id,
        countif(event_name = 'session_start') as sessions,
        countif(event_name = 'view_item') as item_views,
        countif(event_name = 'add_to_cart') as cart_adds,
        countif(event_name = 'begin_checkout') as checkouts_started,
        countif(event_name = 'purchase') as purchases,
        max(event_date) as last_seen_date
    from {{ ref('stg_ga4__events') }}
    group by user_pseudo_id

)

select
    case
        when purchases > 0 then '5 - Converted'
        when checkouts_started > 0 then '4 - Dropped at checkout'
        when cart_adds > 0 then '3 - Dropped after cart'
        when item_views > 0 then '2 - Dropped after browse'
        else '1 - Bounced'
    end as funnel_stage,
    count(*) as user_count,
    round(count(*) / sum(count(*)) over () * 100, 1) as share_pct,
    round(avg(date_diff(date('{{ var("as_of_date") }}'), last_seen_date, day)), 0) as avg_days_since_last_visit
from user_funnel
group by funnel_stage
order by funnel_stage
