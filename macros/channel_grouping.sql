{#
    Single source of truth for GA4 default channel grouping.

    Reused verbatim from the old sql/02_user_acquisition.sql CASE WHEN —
    but that exact logic had drifted in sql/05_business_playbook.sql
    (Email/Social silently fell into "Other" there). Centralizing it here
    means every model that needs a channel computes it once, the same
    way, and a schema test (accepted_values on `channel`) is enough to
    catch any future drift.
#}

{% macro ga4_channel_grouping(medium_col, source_col) %}
    case
        when {{ medium_col }} = 'organic' then 'Organic Search'
        when {{ medium_col }} = 'cpc' then 'Paid Search'
        when {{ medium_col }} in ('referral', 'affiliate') then 'Referral'
        when {{ medium_col }} = 'email' then 'Email'
        when {{ medium_col }} = 'social' then 'Social'
        when {{ source_col }} = '(direct)' or {{ medium_col }} = '(none)' then 'Direct'
        else 'Other'
    end
{% endmacro %}

{% macro ga4_channel_values() %}
    {{ return(['Organic Search', 'Paid Search', 'Referral', 'Email', 'Social', 'Direct', 'Other']) }}
{% endmacro %}
