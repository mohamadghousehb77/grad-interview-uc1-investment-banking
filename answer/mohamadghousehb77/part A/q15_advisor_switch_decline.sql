WITH AdvisorHistory AS
(
    SELECT
        ca.client_business_key,
        ca.effective_from AS switch_date,
        LAG(ca.advisor_id) OVER
        (
            PARTITION BY ca.client_business_key
            ORDER BY ca.effective_from, ca.version
        ) AS old_advisor_id,
        ca.advisor_id AS new_advisor_id
    FROM dim.ClientAdvisor ca
),
AdvisorSwitches AS
(
    SELECT
        *
    FROM AdvisorHistory
    WHERE old_advisor_id IS NOT NULL
      AND new_advisor_id <> old_advisor_id
),
Baseline AS
(
    SELECT
        s.*,
        p.total_market_value_usd AS baseline_aum_usd
    FROM AdvisorSwitches s
    OUTER APPLY
    (
        SELECT TOP (1)
            ps.total_market_value_usd
        FROM fact.PortfolioSnapshot ps
        WHERE ps.client_business_key = s.client_business_key
          AND ps.snapshot_date <= s.switch_date
        ORDER BY ps.snapshot_date DESC, ps.snapshot_id DESC
    ) p
),
Following90Days AS
(
    SELECT
        b.client_business_key,
        b.switch_date,
        b.old_advisor_id,
        b.new_advisor_id,
        b.baseline_aum_usd,
        MIN(ps.total_market_value_usd) AS lowest_aum_90d
    FROM Baseline b
    JOIN fact.PortfolioSnapshot ps
        ON ps.client_business_key = b.client_business_key
       AND ps.snapshot_date > b.switch_date
       AND ps.snapshot_date <= DATEADD(DAY, 90, b.switch_date)
    GROUP BY
        b.client_business_key,
        b.switch_date,
        b.old_advisor_id,
        b.new_advisor_id,
        b.baseline_aum_usd
)
SELECT
    f.client_business_key,
    f.switch_date,
    f.old_advisor_id,
    old_a.first_name + ' ' + old_a.last_name AS old_advisor,
    f.new_advisor_id,
    new_a.first_name + ' ' + new_a.last_name AS new_advisor,
    f.baseline_aum_usd,
    f.lowest_aum_90d,
    (
        (f.lowest_aum_90d / NULLIF(f.baseline_aum_usd, 0)) - 1
    ) * 100 AS decline_pct
FROM Following90Days f
JOIN dim.Advisor old_a
    ON old_a.advisor_id = f.old_advisor_id
JOIN dim.Advisor new_a
    ON new_a.advisor_id = f.new_advisor_id
WHERE f.baseline_aum_usd > 0
  AND f.lowest_aum_90d < f.baseline_aum_usd * 0.80
ORDER BY decline_pct ASC;