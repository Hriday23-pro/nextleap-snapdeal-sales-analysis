# Snapdeal Sales Analysis

A NextLeap Business Analyst Fellowship SQL case study using 500 orders and 1,500 order lines from April 2018 to March 2019. Analysis covers customer revenue rankings, category comparisons, quarterly sales changes, purchase frequency, regional product rankings, and profit margins.

- [Read the report (PDF)](Hriday_P_Barman_NextLeap_Snapdeal_Sales_Report.pdf)
- [Review the PostgreSQL queries](Hriday_P_Barman_NextLeap_Snapdeal_Sales_Analysis.sql)

## Key finding

₹4,31,502 in sales generated ₹23,955 in profit (5.55% margin). Some regional revenue leaders lost money in those regions: Printers in East (−₹594), Phones in North (−₹341), and Bookcases in South (−₹703). Revenue rank alone is therefore insufficient for promotion decisions.

## Interpretation notes

- The report uses Indian financial-year quarters (April–June is Q1). The one-year pattern is descriptive; it does not establish repeatable seasonality.
- The Q4 SQL uses `RANK() <= 5`. It returns 35 customers for calendar year 2019 because 33 customers tie at rank 3. The PDF displays only the two rank-1 customers and summarizes, rather than lists, the tied rows.
- “Below category-average sales” identifies a relative revenue position, not a proven case for discontinuing a product. Check profit, order volume, and demand before making stock decisions.
- This is an educational case dataset, not a claim about Snapdeal's current operations.
