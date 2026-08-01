-- CASE 1 — Abnormal acquisition drop.
--
-- This test is EXPECTED to return rows when run over the Nov 2020 - Jan
-- 2021 window: that's not a bug, it's the anomaly signal. A failing test
-- here is the moment the README's "Case 1" investigation starts from — it's
-- what the dashboard's "Acquisition by channel" panel would have flagged
-- visually.
--
-- Threshold calibrated against real data (2025-08-01 dbt run on
-- lisa-ga4-analytics): every channel drops ~32-36% the week of Dec 21,
-- 2020, none crosses the original -40% threshold. -30% catches that real,
-- broad, cross-channel drop — which is the point: it should read as
-- seasonality (post-Black Friday), not a channel-specific problem, once
-- investigated. Revisit this number as more of the dataset gets explored.
--
-- Flags any (channel, week) where sessions dropped 30%+ vs. the prior week.

select
    week,
    channel,
    total_sessions,
    prev_week_sessions,
    sessions_growth_wow_pct
from {{ ref('fct_acquisition_weekly') }}
where prev_week_sessions is not null
  and sessions_growth_wow_pct <= -30
