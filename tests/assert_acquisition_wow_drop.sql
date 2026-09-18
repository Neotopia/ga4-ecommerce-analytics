-- CASE 1 — Abnormal acquisition drop.
-- Ce test renvoie des lignes sur la fenêtre Nov 2020 - Jan 2021 par construction
-- (signal d'anomalie attendu), pas un bug.
-- Seuil -30% : capture le drop cross-channel de fin déc. sans être franchi par un seul channel isolé.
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
