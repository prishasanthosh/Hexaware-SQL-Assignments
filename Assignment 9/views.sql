-- ============================================================================
-- Set 3 – Telecom Low-Balance Follow-up
-- File: views.sql
-- Author: Prisha Santhosh
-- Covers: Task 1 (vw_PrepaidSubscribers & vw_RechargeSummary)
-- ============================================================================

-- 1a. vw_PrepaidSubscribers
-- Hides POSTPAID subscribers and sensitive PII/KYC columns
-- (email, aadhaar_last4, kyc_address are intentionally omitted).
CREATE OR ALTER VIEW dbo.vw_PrepaidSubscribers
AS
SELECT
    subscriber_id,
    msisdn,
    full_name,
    balance,
    validity_end_date,
    status
FROM dbo.subscribers
WHERE plan_type = 'PREPAID'
WITH CHECK OPTION;
GO

-- 1b. vw_RechargeSummary
-- Summarizes prepaid recharge activity per subscriber without exposing
-- postpaid users or sensitive personal details.
CREATE OR ALTER VIEW dbo.vw_RechargeSummary
AS
SELECT
    s.subscriber_id,
    s.msisdn,
    s.full_name,
    s.balance AS current_balance,
    s.validity_end_date,
    COUNT(r.recharge_id) AS total_recharges,
    COALESCE(SUM(r.amount), 0.00) AS total_amount_recharged,
    MAX(r.recharge_date) AS last_recharge_date
FROM dbo.subscribers s
LEFT JOIN dbo.recharges r ON r.subscriber_id = s.subscriber_id
WHERE s.plan_type = 'PREPAID'
GROUP BY
    s.subscriber_id,
    s.msisdn,
    s.full_name,
    s.balance,
    s.validity_end_date;
GO

-- Quick verification queries
SELECT * FROM dbo.vw_PrepaidSubscribers ORDER BY balance ASC;
SELECT * FROM dbo.vw_RechargeSummary ORDER BY total_amount_recharged DESC;
