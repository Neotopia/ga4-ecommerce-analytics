-- CASE 2 — Tracking anomaly (Direct/(none) traffic share spike).
--
-- Also expected to surface rows during the anomaly window — this is the
-- test that operationalizes "a tagging/UTM issue would show up as a jump
-- in the Direct channel's share of total traffic."
--
-- Flags weeks where Direct's share of total sessions jumps 15+ points
-- vs. the prior week.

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
