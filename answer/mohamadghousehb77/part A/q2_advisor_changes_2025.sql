WITH AdvisorHistory AS
(
    SELECT
        ca.client_business_key,
        ca.effective_from,
        ca.advisor_id,
        LAG(ca.advisor_id) OVER
        (
            PARTITION BY ca.client_business_key
            ORDER BY ca.effective_from, ca.version
        ) AS previous_advisor_id
    FROM dim.ClientAdvisor ca
),
Changes2025 AS
(
    SELECT
        client_business_key,
        effective_from,
        previous_advisor_id,
        advisor_id
    FROM AdvisorHistory
    WHERE effective_from >= '2025-01-01'
      AND effective_from <  '2026-01-01'
      AND previous_advisor_id IS NOT NULL
      AND advisor_id <> previous_advisor_id
)
SELECT
    client_business_key,
    COUNT(*) AS advisor_change_count
FROM Changes2025
GROUP BY client_business_key
HAVING COUNT(*) > 2
ORDER BY advisor_change_count DESC, client_business_key;