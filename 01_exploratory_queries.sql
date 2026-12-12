-- Q1: Portfolio Performance by Product Type (Basic Joins & Aggregations)
-- Business Question: Summarize loan count, disbursed principal, and total
-- repayments collected per product_type for management oversight.
WITH aggregated_payments AS (
  SELECT
    loan_id,
    COALESCE(SUM(amount), 0) AS total_amount_paid
  FROM `project-90aa4604-1a9c-49fe-9f7.test_project.payment`
  GROUP BY loan_id
)
SELECT
  l.product_type,
  COUNT(l.loan_id) AS loans_disbursed,
  SUM(l.disbursed_amount) AS disbursed_amount,
  COALESCE(SUM(p.total_amount_paid), 0) AS amount_paid
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans` AS l
LEFT JOIN aggregated_payments AS p
  ON l.loan_id = p.loan_id
GROUP BY l.product_type;

-- Q2: Late Payment Activity (Date Filtering & Joins)
-- Business Question: Identify payments made after loan_due_date to monitor 
--collection efficiency and late repayment behavior.
SELECT
  l.loan_id,
  l.customer_id,
  l.loan_due_date,
  p.payment_date,
  p.amount AS payment_amount
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans` AS l
INNER JOIN `project-90aa4604-1a9c-49fe-9f7.test_project.payment` AS p
  ON l.loan_id = p.loan_id
WHERE DATE(p.payment_date) > DATE(l.loan_due_date);

-- Q3: Active Loan Remaining Balance (Conditional Logic & NULL Handling)
-- Business Question: Calculate current_outstanding_balance (total_due minus
-- total paid) for active loans with a remaining balance greater than 0.
SELECT
  l.loan_id,
  l.total_due AS total_due,
  SUM(IFNULL(p.amount, 0)) AS amount_paid,
  l.total_due - SUM(IFNULL(p.amount, 0)) AS current_balance
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans` AS l
LEFT JOIN `project-90aa4604-1a9c-49fe-9f7.test_project.payment` AS p
  ON p.loan_id = l.loan_id
GROUP BY ALL
HAVING current_balance > 0;

-- Q4: Upfront Fee Revenue vs. Disbursed Principal (Conditional Aggregation)
-- Business Question: Compare total principal disbursed, combined initiation
-- and admin fees, and average disbursed_amount where joining_fee > 0.
SELECT
  SUM(disbursed_amount) AS total_disbursed,
  SUM(COALESCE(initiation_fee, 0) + COALESCE(admin_fee, 0)) AS total_upfront_fee,
  AVG(CASE WHEN joining_fee > 0 THEN disbursed_amount END)
    AS avg_disbursed_with_joining_fee
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans`;

-- Q5: High-Risk / Anomalous Audit Watchlist (Multi-Condition Filtering)
-- Business Question: Flag unpaid loans (settlement_date IS NULL) disbursed
-- between 2025-01-01 and 2025-06-30 that carry penalties > 0 OR waivers > 0.
SELECT
  loan_id,
  disbursed_date,
  settlement_date,
  penalties,
  waiver
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans`
WHERE
  DATE(disbursed_date) BETWEEN '2025-01-01' AND '2025-06-30'
  AND settlement_date IS NULL
  AND (COALESCE(penalties, 0) > 0 OR COALESCE(waiver, 0) > 0);

  -- Q6: Cumulative Repayment Velocity Over Time (Window Functions)
-- Business Question: Track running cumulative payments per loan chronologically
-- across each individual payment transaction row.
SELECT
  loan_id,
  payment_id,
  amount,
  payment_date,
  SUM(amount) OVER (
    PARTITION BY loan_id
    ORDER BY DATE(payment_date), payment_id
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS cumulative_amount_paid
FROM `project-90aa4604-1a9c-49fe-9f7.test_project.payment`
WHERE payment_id IS NOT NULL
ORDER BY loan_id, DATE(payment_date), payment_id;

-- Q7: Reliable Repeat Borrowers for Loyalty Targeting (Cohort & Compliance)
-- Business Question: Find customers with > 1 total loan whose historical loans
-- were all settled on or before loan_due_date (DATE(settlement_date) <= loan_due_date).
WITH
  repeat_borrowers AS (
    SELECT
      customer_id,
      COUNT(DISTINCT loan_id) AS no_of_loans
    FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans`
    GROUP BY customer_id
    HAVING no_of_loans > 1
  ),
  repayment_history AS (
    SELECT
      customer_id,
      SUM(
        CASE
          WHEN DATE(settlement_date) <= DATE(loan_due_date) THEN 0
          ELSE 1
        END
      ) AS late_loans_count
    FROM `project-90aa4604-1a9c-49fe-9f7.test_project.loans`
    GROUP BY customer_id
  )
SELECT
  r.customer_id,
  r.no_of_loans,
  h.late_loans_count
FROM repeat_borrowers AS r
INNER JOIN repayment_history AS h
  ON r.customer_id = h.customer_id
WHERE h.late_loans_count = 0;