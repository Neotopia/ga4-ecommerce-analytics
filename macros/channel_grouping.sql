{#
    Source unique du channel grouping GA4 : un schema test (accepted_values
    sur `channel`) dépend de cette liste de valeurs.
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

{#
    `default_channel_group` absent de ce sample 2020-2021 : macro réplique
    la définition GA4 du trafic paid (medium pattern OU campaign_col réel).

    Ne pas retirer le filtre sur les placeholders ("(organic)", "(direct)",
    "(not set)", "(data deleted)", "<Other>") dans campaign_col : sinon tout
    organic/direct/referral est classé marketing.
#}
{% macro ga4_is_marketing_traffic(medium_col, campaign_col) %}
    (
        regexp_contains(lower({{ medium_col }}), r'^(cpc|ppc|paid.*|retargeting|cpm)$')
        or (
            {{ campaign_col }} is not null
            and {{ campaign_col }} not like '(%'
            and {{ campaign_col }} != '<Other>'
        )
    )
{% endmacro %}

{#
    "(data deleted)" = rétention GA4 expirée, pas une erreur de collecte.
    Flag conservé (non filtré) en staging : marts agrégées gardent la session,
    marts source-level filtrent ce flag.
#}
{% macro ga4_is_traffic_data_deleted(medium_col, source_col) %}
    ({{ source_col }} = '(data deleted)' or {{ medium_col }} = '(data deleted)')
{% endmacro %}
