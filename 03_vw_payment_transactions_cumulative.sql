-- Payment-grain analytical view: tracks cumulative repayments per loan
-- and flags payments made after the loan due date.
CREATE OR REPLACE VIEW `project-90aa4604-1a9c-49fe-9f7.test_project.vw_payment_transactions_cumulative`
SELECT 
  -- Payment Keys & Details
  p.payment_id,
  p.loan_id,
  p.payment_date,
  p.amount AS payment_amount,
  
  -- Joined Loan Context
  l.customer_id,
  l.product_type,
  l.disbursed_date,
  l.loan_due_date,
  l.total_due,
  -- Q6: Window Function for Cumulative Total Paid per Loan
  SUM(p.amount) OVER (
    PARTITION BY p.loan_id 
    ORDER BY p.payment_date, p.payment_id 
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS cumulative_amount_paid,
  -- Q2: Late Payment Indicator Logic
  CASE 
    WHEN p.payment_date > l.loan_due_date THEN TRUE 
    ELSE FALSE 
  END AS is_late_payment,
  
  -- Days Overdue Calculation
  CASE 
    WHEN p.payment_date > l.loan_due_date 
    THEN DATE_DIFF(p.payment_date, l.loan_due_date, DAY)
    ELSE 0 
  END AS days_paid_after_due_date

FROM `project-90aa4604-1a9c-49fe-9f7.test_project.payment` p
INNER JOIN `project-90aa4604-1a9c-49fe-9f7.test_project.loans` l
  ON p.loan_id = l.loan_id