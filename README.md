# Lending Portfolio Analytics & Credit Risk Monitoring

## Project Overview

An end-to-end data analytics project exploring a lending portfolio to evaluate portfolio growth, product performance, collections, repayment behaviour, and credit risk.

Using **Google BigQuery (SQL)** and **Looker Studio**, the project transforms raw loan and payment records into actionable insights to support business and operational decision-making.

## Business Questions

- What drives portfolio growth: loan volume or average loan size?
- Are recorded collections keeping pace with contractual obligations?
- How do CASH_SALES and VERIFIED_SALES compare in performance and risk?
- How does repayment performance vary across loan origination cohorts?
- How do data quality issues affect the reliability of portfolio metrics?

## Tools & Technologies

- **Google BigQuery:** Data exploration, transformation, analysis and reusable SQL views.
- **SQL:** CTEs, joins, aggregations, window functions and analytical calculations.
- **Looker Studio:** Interactive portfolio performance dashboards.
- **Google Sheets:** Source data.

## Key Analysis & Findings

- **Portfolio Growth:** Analysed disbursement trends and decomposed growth into loan volume and average loan size contributions.
- **Product Performance:** Compared lending volume, average loan size, collections and estimated outstanding exposure across products.
- **Credit Risk:** Evaluated on-time settlements, overdue exposure, DPD and repayment performance by origination cohort.
- **Data Quality:** Identified 20,708 repeated loan IDs and 215,278 payment records matching multiple loan records, highlighting the risk of inflated reporting metrics.

## Dashboard

The Looker Studio report covers four areas:

1. Executive Overview
2. Product & Fee Analytics
3. Collection Efficiency & Cash Velocity
4. Risk, Delinquency & Compliance

## Data Quality Considerations

Loan-level analysis uses unique loan IDs, with payments aggregated before joining to reduce duplicate inflation. Original source records are preserved, and potential anomalies are flagged rather than blindly removed.

Recorded collections are not treated as verified unique transactions, and estimated outstanding balances are analytical estimates rather than audited accounting balances.

## Skills Demonstrated

SQL Analytics · Data Cleaning & Validation · Financial Analysis · Portfolio Monitoring · Credit Risk Analysis · Cohort Analysis · BigQuery · Looker Studio · Business Intelligence

## Dashboard Preview

### 1. Executive Portfolio & Risk Performance
![Executive Portfolio & Risk Performance Dashboard](images/01_executive_portfolio_overview.png)
![Executive Portfolio & Risk Performance Dashboard](images/02_executive_portfolio_overview.png)


### 2. Risk, Delinquency & Compliance
![Risk, Delinquency & Compliance Dashboard](images/03_risk_delinquency & compliance.png)

### 3. Product Performance & Origination Fee Analysis
![Product Performance & Origination Fee Analysis](images/04_product_origination_fees.png)

### 4. Collection Efficiency & Cash Velocity
![Collection Efficiency & Cash Velocity](images/05_collection_cash_velocity.png)
