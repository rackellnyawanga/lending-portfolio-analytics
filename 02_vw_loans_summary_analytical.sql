---- Analytical view serving Looker Studio: aggregates loan-level payments,
-- Calculates dynamic DPD and risk buckets, and flags audit exceptions.

CREATE OR REPLACE VIEW `project-90aa4604-1a9c-49fe-9f7.test_project.vw_loans_summary_analytical`
WITH
  aggregated_payments
  AS (
    -- Aggregate total payments at the loan level first to avoid duplicate inflation
    SELECT
      loan_id,
      COALESCE(SUM(amount), 0) AS total_amount_paid,
      COUNT(payment_id) AS total_payment_count,
      MAX(payment_date) AS last_payment_date
    FROM `project-90aa4604-1a9c-49fe-9f7.test_project.payment`
    GROUP BY loan_id
  ),
  base_metrics
  AS (
    -- First-pass CTE: Calculate base metrics and avoid repetitive CASE calculations
    SELECT
      l.loan_id,
      l.customer_id,
      l.product_type,
      l.disbursed_date,
      l.loan_due_date,
      l.settlement_date,
      l.disbursed_amount,
      l.initiation_fee,
      l.admin_fee,
      l.joining_fee,
      (l.initiation_fee + l.admin_fee) AS total_origination_fees,
      l.penalties,
      l.waiver,
      l.total_due,
      l.gross_loan_interest,
      l.unearned_interest,

      -- Payment Info
      COALESCE(p.total_amount_paid, 0) AS total_amount_paid,
      COALESCE(p.total_payment_count, 0) AS total_payment_count,
      p.last_payment_date,

      -- Outstanding Balance calculated once
      (l.total_due - COALESCE(p.total_amount_paid, 0))
        AS current_outstanding_balance,

      -- Calculated Days Past Due (DPD) calculated once
      CASE
        WHEN l.settlement_date IS NOT NULL
          THEN
            GREATEST(
              0, DATE_DIFF(DATE(l.settlement_date), l.loan_due_date, DAY))
        WHEN
          (l.total_due - COALESCE(p.total_amount_paid, 0)) > 0
          AND CURRENT_DATE() > l.loan_due_date
          THEN
            DATE_DIFF(CURRENT_DATE(), l.loan_due_date, DAY)
        ELSE 0
        END AS days_past_due
    FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans` l
    LEFT JOIN aggregated_payments p
      ON l.loan_id = p.loan_id
  )
SELECT
  -- Primary & Foreign Keys
  loan_id,
  customer_id,

  -- Categorical Attributes
  product_type,

  -- Key Dates
  disbursed_date,
  loan_due_date,
  settlement_date,

  -- Principal & Fees
  disbursed_amount,
  initiation_fee,
  admin_fee,
  joining_fee,
  total_origination_fees,
  penalties,
  waiver,
  total_due,

  -- Interests
  gross_loan_interest,
  unearned_interest,

  -- Payment Metrics
  total_amount_paid,
  total_payment_count,
  last_payment_date,
  current_outstanding_balance,

  -- Calculated Risk & Status Flags
  CASE
    WHEN settlement_date IS NOT NULL THEN 'Settled'
    WHEN current_outstanding_balance > 0 THEN 'Active'
    ELSE 'Closed'
    END AS loan_status,

  -- Dynamic Days Past Due (DPD)
  days_past_due,

  -- Audit Watchlist (Disbursed H1 2025, Unpaid, and has Penalties or Waivers)
  CASE
    WHEN
      disbursed_date BETWEEN '2025-01-01' AND '2025-06-30'
      AND settlement_date IS NULL
      AND (penalties > 0 OR waiver > 0)
      THEN TRUE
    ELSE FALSE
    END AS is_audit_watchlist,

  -- Settled On-Time or Early
  CASE
    WHEN
      settlement_date IS NOT NULL
      AND DATE(settlement_date) <= loan_due_date
      THEN TRUE
    ELSE FALSE
    END AS is_settled_on_time,

  -- Customer Level Metrics
  COUNT(loan_id) OVER (PARTITION BY customer_id) AS customer_total_loans,
  COUNTIF(
    settlement_date IS NOT NULL AND DATE(settlement_date) <= loan_due_date)
    OVER (PARTITION BY customer_id) AS customer_on_time_loans,
  CASE
    WHEN
      COUNT(loan_id) OVER (PARTITION BY customer_id) > 1
      AND COUNTIF(
        settlement_date IS NOT NULL AND DATE(settlement_date) <= loan_due_date)
        OVER (PARTITION BY customer_id)
        = COUNT(loan_id) OVER (PARTITION BY customer_id)
      THEN TRUE
    ELSE FALSE
    END AS is_loyalty_qualified,

  -- Audit & Exception Watchlist Categorization
  CASE
    WHEN current_outstanding_balance < 0 THEN 'Negative Balance Anomaly'
    WHEN current_outstanding_balance = 0 AND settlement_date IS NULL
      THEN 'Active Loan'
    WHEN days_past_due > 90 THEN 'High Risk'
    ELSE 'Compliant / Standard'
    END AS audit_exception_category,

  -- Days Past Due (DPD) Risk Bucketing
  CASE
    WHEN days_past_due <= 0 THEN 'Current (0 DPD)'
    WHEN days_past_due BETWEEN 1 AND 30 THEN 'Early Arrears (1-30 DPD)'
    WHEN days_past_due BETWEEN 31 AND 90 THEN 'Late Arrears (31-90 DPD)'
    WHEN days_past_due > 90 THEN 'Default Risk (90+ DPD)'
    ELSE 'Unknown'
    END AS dpd_risk_bucket
FROM base_metrics;
