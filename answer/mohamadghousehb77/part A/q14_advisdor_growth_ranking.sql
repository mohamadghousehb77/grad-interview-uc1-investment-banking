WITH YearBounds AS
(
    SELECT
        MIN(snapshot_date) AS first_date,
        MAX(snapshot_date) AS last_date
    FROM fact.PortfolioSnapshot
    WHERE snapshot_date >= '2025-01-01'
      AND snapshot_date <  '2026-01-01'
),
AdvisorBook AS
(
    SELECT
        ca.advisor_id,
        SUM
        (
            CASE
                WHEN p.snapshot_date = b.first_date
                THEN p.total_market_value_usd
                ELSE 0
            END
        ) AS first_day_aum_usd,
        SUM
        (
            CASE
                WHEN p.snapshot_date = b.last_date
                THEN p.total_market_value_usd
                ELSE 0
            END
        ) AS last_day_aum_usd
    FROM fact.PortfolioSnapshot p
    CROSS JOIN YearBounds b
    CROSS APPLY dim.fn_ClientAdvisorAsOf
    (
        p.client_business_key,
        p.snapshot_date
    ) ca
    WHERE p.snapshot_date IN
    (
        b.first_date,
        b.last_date
    )
    GROUP BY ca.advisor_id
),
Growth AS
(
    SELECT
        *,
        (
            last_day_aum_usd /
            NULLIF(first_day_aum_usd, 0)
            - 1
        ) * 100 AS growth_pct
    FROM AdvisorBook
)
SELECT
    DENSE_RANK() OVER
    (
        ORDER BY growth_pct DESC
    ) AS advisor_rank,
    g.advisor_id,
    a.first_name,
    a.last_name,
    g.first_day_aum_usd,
    g.last_day_aum_usd,
    g.growth_pct
FROM Growth g
JOIN dim.Advisor a
    ON a.advisor_id = g.advisor_id
ORDER BY advisor_rank;