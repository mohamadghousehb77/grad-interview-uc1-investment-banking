-- Business question: What is the total portfolio value, in USD, for every
-- client as of 31-Aug-2025?
USE InvestmentBankingDW;
GO

SELECT
    h.client_business_key,
    SUM(
        h.quantity * lp.[close]
        * CASE WHEN i.currency_code = 'USD' THEN 1 ELSE fx.rate END
    ) AS portfolio_value_usd_as_of_2025_08_31
FROM fact.Holding h
CROSS APPLY dim.fn_InstrumentAsOf(h.instrument_business_key, '2025-08-31') i
CROSS APPLY fact.fn_LatestPriceAsOf(h.instrument_business_key, '2025-08-31') lp
OUTER APPLY fact.fn_LatestFxRateAsOf(i.currency_code, 'USD', '2025-08-31') fx
WHERE h.as_of_date = '2025-08-31'
  AND h.quantity <> 0
GROUP BY h.client_business_key
ORDER BY h.client_business_key;