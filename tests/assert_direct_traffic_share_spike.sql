-- CASE 2 — Tracking anomaly (Direct/(none) traffic share spike).
-- Renvoie des lignes sur la fenêtre d'anomalie par construction : opérationalise
-- le signal "problème de tagging/UTM = spike de part Direct".
-- Flags weeks where Direct's share of total sessions jumps 15+ points vs. the prior week.

with weekly_totals as (

    select
        week,
        sum(total_sessions) as sessions_all_channels
    from {{ ref('fct_acquisition_weekly') }}
    group by week

),

direct_channel_share as (

    select
        f.week,
        f.total_sessions as direct_sessions,
        t.sessions_all_channels,
        safe_divide(f.total_sessions, t.sessions_all_channels) as direct_share
    from {{ ref('fct_acquisition_weekly') }} f
    join weekly_totals t using (week)
    where f.channel = 'Direct'

),

with_lag as (

    select
        *,
        lag(direct_share) over (order by week) as prev_direct_share
    from direct_channel_share

)

select *
from with_lag
where prev_direct_share is not null
  and (direct_share - prev_direct_share) >= 0.15
