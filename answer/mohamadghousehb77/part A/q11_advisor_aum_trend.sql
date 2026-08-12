WITH AdvisorMonthlyAUM AS
(
    SELECT
        a.advisor_id,
        p.snapshot_date AS month_end,
        SUM(p.total_market_value_usd) AS aum_usd
    FROM fact.PortfolioSnapshot p
    CROSS APPLY dim.fn_ClientAdvisorAsOf
    (
        p.client_business_key,
        p.snapshot_date
    ) ca
    JOIN dim.Advisor a
        ON a.advisor_id = ca.advisor_id
    WHERE p.is_month_end = 1
    GROUP BY
        a.advisor_id,
        p.snapshot_date
),
WithPrevious AS
(
    SELECT
        *,
        LAG(aum_usd) OVER
        (
            PARTITION BY advisor_id
            ORDER BY month_end
        ) AS previous_month_aum
    FROM AdvisorMonthlyAUM
)
SELECT
    advisor_id,
    month_end,
    aum_usd,
    previous_month_aum,
    CASE
        WHEN previous_month_aum IS NULL
          OR previous_month_aum = 0
        THEN NULL
        ELSE
            ((aum_usd / previous_month_aum) - 1) * 100
    END AS mom_pct_change
FROM WithPrevious
ORDER BY advisor_id, month_end;