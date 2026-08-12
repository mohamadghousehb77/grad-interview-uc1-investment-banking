-- Business question: How much commission did each advisor earn on transactions
-- that traded during August 2025, attributing each transaction to whichever
-- advisor was responsible for the client on that transaction's trade_date
-- (SCD2 point-in-time lookup against dim.ClientAdvisor), not the client's
-- current advisor?
USE InvestmentBankingDW;
GO

SELECT
    ca.advisor_id,
    adv.advisor_code,
    adv.first_name,
    adv.last_name,
    COUNT(*)              AS transaction_count,
    SUM(t.commission)     AS total_commission_aug_2025
FROM fact.[Transaction] t
CROSS APPLY dim.fn_ClientAdvisorAsOf(t.client_business_key, t.trade_date) ca
INNER JOIN dim.Advisor adv
    ON adv.advisor_id = ca.advisor_id
WHERE t.trade_date >= '2025-08-01'
  AND t.trade_date <  '2025-09-01'   -- half-open range covers all of August
GROUP BY ca.advisor_id, adv.advisor_code, adv.first_name, adv.last_name
ORDER BY total_commission_aug_2025 DESC;