SELECT
    t.transaction_id,
    t.client_business_key,
    t.trade_date,
    t.transaction_type,
    t.instrument_business_key,
    last_profile.version AS expired_profile_version,
    last_profile.effective_from,
    last_profile.effective_to
FROM fact.[Transaction] t
CROSS APPLY
(
    SELECT TOP (1)
        c.version,
        c.effective_from,
        c.effective_to
    FROM dim.Client c
    WHERE c.business_key = t.client_business_key
      AND c.effective_from <= t.trade_date
    ORDER BY c.effective_from DESC, c.version DESC
) last_profile
WHERE last_profile.effective_to IS NOT NULL
  AND t.trade_date >= last_profile.effective_to
  AND NOT EXISTS
  (
      SELECT 1
      FROM dim.Client newer
      WHERE newer.business_key = t.client_business_key
        AND newer.effective_from > last_profile.effective_from
        AND newer.effective_from <= t.trade_date
  )
ORDER BY t.trade_date, t.client_business_key;