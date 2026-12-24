# Email Marketing & Account Registration Funnel Analysis (BigQuery SQL & Looker Studio)

## Business Problem
Marketing and product teams often monitor account signups and email campaign engagement in silos, making it difficult to compare market-level acquisition against actual inbox activity. Without a unified reporting dataset across geography, send intervals, verification status, and unsubscription state, teams cannot reliably identify top markets or optimize retention workflows.

## Objectives
- Build a single BigQuery SQL dataset combining account registration metrics and email funnel metrics (`sent_msg`, `open_msg`, `visit_msg`) without date-logic conflicts.
- Segment both accounts and campaigns by `date`, `country`, `send_interval`, `is_verified`, and `is_unsubscribed`.
- Compute country-level totals (`total_country_account_cnt`, `total_country_sent_cnt`) and rankings (`rank_total_country_account_cnt`, `rank_total_country_sent_cnt`) using window functions.
- Filter the final mart to top markets where either country rank is `<= 10`.
- Publish an interactive Looker Studio dashboard covering country-level summaries and daily `sent_msg` dynamics.

## Repository Structure
- `query.sql` — commented BigQuery SQL query producing the unified reporting dataset.
- `images/` — database ER diagram, dashboard screenshots, and supporting visuals.
- `README.md` — project documentation, schema notes, and dashboard link.

## Database Schema (ERD)
The analysis uses the e-commerce BigQuery dataset, joining account, session, and email engagement tables (`account`, `account_session`, `session`, `session_params`, `email_sent`, `email_open`, and `email_visit`).

<p align="center">
  <img src="images/database_connections1_4dea495902.png.webp" width="760" alt="E-Commerce Database ER Diagram">
</p>

## SQL Architecture & Methodology
- **Separated Funnel CTEs:** Account creation metrics (using account creation date) and email engagement metrics (using email send date) are aggregated in separate CTEs to preserve distinct `date` semantics.
- **Dataset Unification:** Both branches are combined via `UNION` / `UNION ALL` on the shared grouping dimensions (`date`, `country`, `send_interval`, `is_verified`, `is_unsubscribed`).
- **Window Rankings:** Country-level account and sent-message totals are aggregated with window functions (`SUM() OVER (PARTITION BY country)`) and ranked (`DENSE_RANK()` / `RANK()`).
- **Top-10 Market Filter:** Final output retains rows where `rank_total_country_account_cnt <= 10` or `rank_total_country_sent_cnt <= 10`.

## Output Schema
- Dimensions: `date`, `country`, `send_interval`, `is_verified`, `is_unsubscribed`
- Core metrics: `account_cnt`, `sent_msg`, `open_msg`, `visit_msg`
- Country totals & ranks: `total_country_account_cnt`, `total_country_sent_cnt`, `rank_total_country_account_cnt`, `rank_total_country_sent_cnt`

## Looker Studio Dashboard
Interactive dashboard presenting country-level totals (`account_cnt`, `total_country_sent_cnt`, `rank_total_country_account_cnt`, `rank_total_country_sent_cnt`) alongside daily `sent_msg` trends: **[View Dashboard on Looker Studio](https://lookerstudio.google.com/)**.

<p align="center">
  <img src="images/looker_dashboard.png" width="760" alt="Looker Studio Email Marketing Dashboard">
</p>

## Key Takeaways & Next Steps
- **Market Prioritization:** Ranking countries separately by signups and outbound volume highlights where acquisition scale diverges from campaign delivery.
- **Segmentation Checks:** Comparing verified vs. unverified users and active vs. unsubscribed cohorts across `send_interval` helps pinpoint deliverability and churn bottlenecks.
- **Data Quality Note:** Document any `NULL` or unmapped `country` / `send_interval` values in `query.sql` before automating downstream refreshes.
