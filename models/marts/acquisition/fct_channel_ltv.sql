{{ config(materialized='table') }}

-- Grain: 1 row per acquisition channel. Reused from sql/05_business_playbook.sql
-- Q2. LTV proxy = total revenue / paying users, grouped by each user's
-- FIRST channel (first_visit event), not their last-touch channel.

with first_touch as (

    select
        user_pseudo_id,
        channel as first_channel
    from {{ ref('stg_ga4__events') }}
    where event_name = 'first_visit'
    qualify row_number() over (partition by user_pseudo_id order by event_timestamp) = 1

),

user_revenue as (

    select
        user_pseudo_id,
        sum(session_revenue) as total_revenue,
        sum(case when converted then 1 else 0 end) as total_purchases
    from {{ ref('fct_sessions') }}
    group by user_pseudo_id

)

select
    f.first_channel,
    count(distinct f.user_pseudo_id) as total_users,
    count(distinct case when r.total_purchases > 0 then f.user_pseudo_id end) as paying_users,
    round(safe_divide(
        count(distinct case when r.total_purchases > 0 then f.user_pseudo_id end),
        count(distinct f.user_pseudo_id)
    ) * 100, 1) as paying_rate_pct,
    round(safe_divide(
        sum(r.total_revenue),
        nullif(count(distinct case when r.total_purchases > 0 then f.user_pseudo_id end), 0)
    ), 2) as avg_ltv_proxy,
    round(sum(r.total_revenue), 2) as channel_total_revenue
from first_touch f
left join user_revenue r using (user_pseudo_id)
group by f.first_channel
order by channel_total_revenue desc
