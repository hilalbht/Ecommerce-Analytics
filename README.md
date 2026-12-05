# E-Commerce Sales and Customer Analytics

End-to-end data analysis project on the Olist Brazilian E-Commerce dataset, built with PostgreSQL, Python and Power BI.

**Status:** stages 1-4 and 6 are done (data setup, database, SQL analysis, Python EDA and segmentation, recommendations). The Power BI model is designed and documented; the dashboard file and screenshots are being added.

## Business Problem

Acting as a Data Analyst for an e-commerce company, the goal is to answer management questions with data: total revenue and orders, average order value, best-selling products and categories, monthly sales trend, most valuable customers, repeat purchase behaviour, regional performance, and the relationship between customer reviews and order performance.

## Dataset

[Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle).

- 99,441 orders placed between 2016-09-04 and 2018-10-17
- Six CSV files are used: customers, orders, order_items, products, order_payments, order_reviews, plus the category translation file
- Raw CSV files are not stored in this repository (see Installation and Usage)

Database schema: see [reports/er_diagram.md](reports/er_diagram.md). Relationships and data quality notes: see [reports/01_table_relationships.md](reports/01_table_relationships.md).

## Technologies Used

- PostgreSQL, pgAdmin 4, psql
- Python (Pandas, NumPy, Matplotlib, Seaborn, SQLAlchemy, Jupyter)
- Power BI (Power Query, DAX)
- Git and GitHub

## Metric Definitions

- **Revenue:** sum of `order_items.price` for orders with status `delivered`. Freight is excluded. Amounts are in the dataset's currency unit (not stated on the dataset page; Olist is a Brazilian marketplace, so BRL is likely).
- **Orders and customers:** delivered orders only. Customers are counted with `customer_unique_id`, because `customer_id` is generated per order.
- **Average order value:** revenue divided by the number of delivered orders.
- **Late delivery:** delivered date is after the estimated delivery date, compared by calendar day.

Revenue by `price` and total payments differ slightly: 13,221,498.11 (price) + 2,198,275.64 (freight) = 15,419,773.75, versus 15,422,461.77 in `order_payments` (difference 2,688.02). 299 delivered orders have a payment that differs from items plus freight by more than 0.01, the largest difference being 182.81. The dataset does not explain the difference.

## Data Cleaning

The raw data was checked for quality before analysis (`sql/` comments, `reports/01_table_relationships.md`, `notebooks/03_eda.ipynb`). Decisions:

- **No rows are deleted.** Analyses filter instead: revenue, orders and customers use `order_status = 'delivered'`; trend charts use Jan 2017 - Aug 2018.
- **Missing values are not filled.** A missing delivery date means the order was not delivered (only 8 delivered orders lack it). Missing product attributes (610 products) are shown as category `unknown`.
- **Category names** are translated with the lookup table; two categories missing from the translation file were added manually (`sql/08`).
- **Duplicates:** no fully duplicated rows in any table. `review_id` is not unique, so reviews are reduced to one average score per order before joining.
- **Fan-out:** items and payments are never joined directly; each is aggregated to order level first.
- **Outliers** in item price (7.41% of items above the IQR upper fence, 35.31% of revenue) are real sales and are kept.
- Small aggregated outputs are saved in `data/processed/` (monthly KPIs, payment types, review vs delay, RFM segment summary).

## SQL Analysis

All queries are in `sql/` and use delivered orders only. Techniques used: GROUP BY, HAVING, INNER and LEFT JOIN, subqueries, CTEs, CASE WHEN, aggregate functions, ROW_NUMBER, RANK, DENSE_RANK, LAG, LEAD, date functions and EXPLAIN ANALYZE with an index.

| File | Content |
|---|---|
| 05_kpi_queries.sql | Orders, customers, revenue, average order value |
| 06_monthly_sales.sql | Monthly orders and revenue, month-over-month change (LAG) |
| 07-08 | Category name translation table and two manual additions |
| 09_category_revenue.sql | Revenue by category |
| 10_top_products.sql | Top 10 products by units and by revenue |
| 11_customers.sql | Repeat purchases, customer ranking window functions |
| 12_regional_sales.sql | Revenue by customer state |
| 13_reviews_vs_delivery.sql | Review score vs delivery delay |
| 14_lead_and_indexing.sql | LEAD example and index optimization |
| 15_powerbi_views.sql | Star-schema views for Power BI (fact_sales, dim_product, dim_customer) |
| 16_powerbi_validation.sql | Expected values for checking the Power BI measures |
| 17_region_delivery.sql | Freight and late-delivery share by region |

## Exploratory Data Analysis

Notebooks: [notebooks/03_eda.ipynb](notebooks/03_eda.ipynb) (EDA) and [notebooks/04_customer_segmentation.ipynb](notebooks/04_customer_segmentation.ipynb) (RFM). Data is read from PostgreSQL with Pandas; every total is checked against the SQL queries (96,478 orders, 93,358 customers, 13,221,498.11 revenue).

**Data quality checks (Pandas)**
- Date columns in `orders` are read as `datetime64` because they are `TIMESTAMP` in PostgreSQL.
- Missing values: `order_delivered_customer_date` 2,965; `order_delivered_carrier_date` 1,783; `order_approved_at` 160.
- 610 products have no category, name length, description length and photo count at the same time; 2 products have no weight or dimensions.
- `review_comment_title` (87,656) and `review_comment_message` (58,247) are mostly empty because many customers leave a score without a comment. These values are not filled.

**Monthly revenue of delivered orders**

![Monthly revenue](reports/figures/monthly_revenue.png)

Revenue peaks in November 2017 (987,765.37); April and May 2018 are the next highest months.

**Top 10 categories by revenue**

![Top 10 categories](reports/figures/top10_categories_revenue.png)

health_beauty (1,233,131.72), watches_gifts (1,166,176.98) and bed_bath_table (1,023,434.76) are the three largest categories.

**Monthly order growth**

![Monthly order growth](reports/figures/monthly_order_growth.png)

Order growth and revenue growth have the same shape but differ month by month (Sep 2017: orders -1.0%, revenue +9.5%). Largest rise Nov 2017 (+62.8%), largest fall Dec 2017 (-24.4%).

**Item price distribution**

![Price distribution](reports/figures/price_distribution.png)

Prices are right-skewed: median 74.90, mean 119.98, maximum single item 6,735.00. Items above the IQR upper fence (275.57) are 7.41% of items but 35.31% of revenue, so they are kept.

**Payment types**

![Payment types](reports/figures/payment_types.png)

Credit card: 77.02% of delivered orders and 78.46% of payment value; boleto 17.96%. Only 33.20% of credit card payments are single-installment.

**Review score vs delivery delay**

![Review vs delay](reports/figures/review_vs_delay.png)

The score falls from 4.29 (on time) to 1.70 (8+ days late). The gap also appears inside each of the five largest states and categories. This is an association, not proof of causation.

**Customer segmentation (RFM)**

![RFM segments](reports/figures/rfm_segments.png)

Recency is measured from the day after the last purchase in the data; frequency is grouped as 1 / 2 / 3+ because 97% of customers ordered once; monetary uses quintiles. The two "big" one-time segments are 37.5% of customers and 71% of revenue; repeat customers are 3.0% of customers and 5.5% of revenue. Segment thresholds are an analyst's choice and are documented in the notebook.

## Power BI Dashboard

Model: star schema built on PostgreSQL views (`sql/15_powerbi_views.sql`): `fact_sales` (one row per delivered order item) with `dim_product`, `dim_customer` (RFM segment from notebook 04) and a DAX date table. The same metric rules as SQL and Python are used, and the measures are checked against `sql/16_powerbi_validation.sql`.

KPIs: Total Revenue, Total Orders, Total Customers, Average Order Value, Monthly Revenue, Monthly Order Growth, Top 10 Products, Revenue by Category, Customer Segmentation, Regional Sales Performance.

Build steps and all DAX measures: [reports/powerbi_build_guide.md](reports/powerbi_build_guide.md). Screenshots will be added here after the dashboard is built.

## Key Findings

Results of the SQL analysis (observations only; causes are not tested in this analysis).

**Headline numbers (delivered orders):** 96,478 orders, 93,358 customers, revenue 13,221,498.11, average order value 137.04.

**Monthly trend**
- Revenue grew through 2017: 750 orders and 111,798.36 in Jan 2017, then 7,289 orders and 987,765.37 in Nov 2017, the highest month by orders.
- In 2018 monthly revenue stayed between 826,437 and 977,545 (peak in May 2018) and orders between 6,099 and 7,069: growth levelled off.
- Percentage changes in early 2017 look large because the starting level is small (Feb 2017: +109.5%, about +122 thousand in revenue, versus +52.4% and about +340 thousand in Nov 2017).
- Data limits: no orders in Nov 2016 and only one delivered order in Dec 2016; Sep-Oct 2018 contain only 20 orders, none delivered. Trend analysis uses Jan 2017 to Aug 2018.

**Categories and products**
- Revenue is spread across many categories: the top 10 categories hold about 62% of revenue, led by health_beauty (9.33%), watches_gifts (8.82%) and bed_bath_table (7.74%).
- 1.29% of revenue comes from products without a category; 0.04% from two categories missing in the translation file (translated manually in `sql/08`).
- Revenue is also spread across products: the top 10 products by revenue hold about 3.3% of total revenue. Ranking by units and by revenue gives different lists (5 of 10 products appear in both).

**Customers**
- 97.0% of customers (90,557) ordered once; 2,801 customers (3.0%) ordered more than once and generate 5.51% of revenue.
- Repeat customers spend more per customer (260.05 vs 137.96) because they place more orders, not larger ones (about 123 per order vs 137.96).
- The customers with the most orders are not the highest spenders: the top spender placed one order of 13,440 (several items).

**Regions**
- Sao Paulo (SP) accounts for 38.33% of revenue, followed by RJ (13.31%) and MG (11.74%). The Southeast region brings 65.41% of revenue.
- Revenue per order is higher in the North (182.11) and Northeast (165.53) than in the Southeast (130.64); these regions also pay more freight per order and have higher late-delivery shares (Northeast 12.72%, North 8.57%).

**Reviews and delivery**
- 6,381 of 95,824 reviewed orders (6.7%) arrived after the estimated date.
- Average review score falls as the delay grows: 4.29 (on time or early), 3.29 (1-3 days late), 2.11 (4-7 days late), 1.70 (8+ days late). This is an association; the analysis does not show that lateness causes the lower scores.

**Data quality**
- customer_id is unique per order; customer_unique_id identifies the real customer.
- review_id is not unique: 789 values repeat across different orders. 547 orders have more than one review, so reviews are reduced to one score per order before joining.
- 775 orders have no items (603 unavailable, 164 canceled, 5 created, 2 invoiced, 1 shipped); none are delivered.
- 2,965 orders have no delivery date; 8 of them are marked delivered. One delivered order has no payment record.

## Business Recommendations

Full report with observations, possible explanations, recommendations and how to measure them: [reports/02_findings_and_recommendations.md](reports/02_findings_and_recommendations.md). Summary:

1. **Delivery reliability first.** Late orders score much lower (1.70-3.29 vs 4.29). Track on-time delivery as a KPI, starting with the Northeast and RJ, and test more realistic delivery estimates and proactive delay messages.
2. **Make the second purchase the retention goal.** 97% of customers buy once. Test a second-purchase offer on the "One-time - recent big" segment (14,452 customers, 29% of revenue) against a random control group.
3. **Plan for the November peak.** Nov 2017 had the highest orders and revenue; prepare stock and delivery capacity.
4. **Manage at category level.** Revenue is spread widely (top 10 products are about 3.35% of revenue); track bestsellers by both units and revenue.
5. **Test freight offers in distant regions.** North and Northeast pay more freight per order; margins cannot be judged without cost data.

These are hypotheses to test, not proven effects: the dataset has no cost, margin or marketing data.

## Installation and Usage

1. Install PostgreSQL and create a database named ecommerce_db.
2. Download the dataset from Kaggle and place the CSV files in data/raw/.
3. Create tables and constraints with the scripts in sql/ (01, 02, 03), then load the CSV files with psql, customers first, then orders, then the other tables:

```
\copy customers FROM 'data/raw/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
```

4. Add the foreign keys after loading: sql/04_add_foreign_keys.sql
5. Create and load the category translation table (sql/07, then load product_category_name_translation.csv, then sql/08).
6. Run the analysis queries (05, 06, 09-14) in pgAdmin or psql.
7. Python: create a virtual environment and install the packages: `python -m venv .venv`, `.venv\Scripts\Activate.ps1`, `pip install -r requirements.txt`.
8. Create a `.env` file in the project folder with `DB_USER`, `DB_PASSWORD`, `DB_HOST`, `DB_PORT`, `DB_NAME` (it is listed in `.gitignore` and never committed).
9. Run `notebooks/03_eda.ipynb`, then `notebooks/04_customer_segmentation.ipynb` (it writes the `customer_rfm` table).
10. Create the Power BI views: `sql/15_powerbi_views.sql`, check them with `sql/16_powerbi_validation.sql`, then follow [reports/powerbi_build_guide.md](reports/powerbi_build_guide.md).

Note for Windows with Turkish locale: the PostgreSQL installer can fail at the initdb step because the locale name contains non-ASCII characters. Creating the database cluster manually with initdb --locale=C worked around this.