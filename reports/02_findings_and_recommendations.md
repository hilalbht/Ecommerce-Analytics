# Findings and Business Recommendations (Stage 6)

Scope: Olist delivered orders, Jan 2017 - Aug 2018 for trends, all delivered orders for totals.
Revenue = `SUM(order_items.price)` (freight excluded); customers = `customer_unique_id`.
Every number below comes from the SQL files in `sql/` or the notebooks in `notebooks/` and was cross-checked between the two.

Each topic is written in four parts so that facts and opinions stay separate:
**Observation** (what the data shows), **Possible explanations** (hypotheses the data does not test),
**Recommendation**, and **How to measure** it.

The dataset has no cost, margin, marketing or population data. Recommendations are therefore about where to look
and what to test, not about how much profit an action would bring.

---

## 1. Growth has levelled off

**Observation.** Delivered orders grew from 750 (Jan 2017) to a peak of 7,289 (Nov 2017). In 2018, monthly orders stayed between 6,099 and 7,069, and revenue stayed between 826,437 and 977,545. Most month-over-month order changes in 2018 are between -10% and +7%. Nov 2017 is the strongest month for both orders and revenue (+62.8% orders vs Oct 2017).

**Possible explanations.** Seasonal events (the November spike matches the usual timing of Black Friday in Brazil), market saturation, or changes in marketing. None of these are in the data.

**Recommendation.** Treat 2018 as a plateau and look for growth in retention (section 3) rather than only in new customers. Plan stock and delivery capacity around November.

**How to measure.** Monthly order growth and revenue growth (dashboard page 1). Compare Nov 2018 with Nov 2017 once the data exists.

## 2. Delivery delays go together with low review scores

**Observation.** 6,381 of 95,824 reviewed delivered orders (6.66%) arrived after the estimated date. Average score: 4.29 on time or early, 3.29 for 1-3 days late, 2.11 for 4-7 days late, 1.70 for 8+ days late. The same gap appears inside each of the five largest states and the five largest categories. By region, the late share is highest in the Northeast (12.72%) and the North (8.57%), against 5.90-6.53% in the South, Southeast and Center-West. Among large states, RJ has a late share of 11.92%.

**Possible explanations.** Delays may lower satisfaction directly. Other factors that were not checked, such as the seller, the carrier or the distance, could also affect both delays and scores. This analysis shows an association, not causation.

**Recommendation.** Make on-time delivery a tracked KPI, starting with the Northeast and RJ. Two practical options to test: more realistic (longer) estimated delivery dates for distant regions, and proactive messages to the customer when an order is going to be late.

**How to measure.** Late-delivery share and average review score by region, every month. Run any change as an A/B test, for example new estimates for half of the orders to a region, and compare review scores.

## 3. Almost all customers buy only once

**Observation.** 90,557 of 93,358 customers (97.0%) have exactly one delivered order. The 2,801 repeat customers (3.0%) bring 5.51% of revenue. Repeat customers spend more in total (260.05 vs 137.96), but per order they spend about the same or less (about 123 vs 137.96).

**Possible explanations.** Olist is a marketplace, so customers may see themselves as buying from a store rather than from Olist. Many categories, such as furniture or appliances, are not bought often. There is also no loyalty programme in the data.

**Recommendation.** Make the second purchase the main retention goal. Even a small rise in the repeat rate matters, because the one-time base is very large.

**How to measure.** Repeat-customer share, calculated as the share of customers with 2 or more delivered orders, and the time between the first and second order.

## 4. A clear candidate segment for a second-purchase campaign

**Observation (RFM, notebook 04).** The two "big" one-time segments (customers whose spend is in the top two quintiles) are 37.5% of customers and 71% of revenue. "One-time - recent big" has 14,452 customers (15.48%) and 29.27% of revenue. Its last purchase was on average about 92 days before the end of the data.

**Possible explanations.** These customers recently made a relatively large purchase and may still remember the experience.

**Recommendation.** Use "One-time - recent big" as the **candidate** audience for a second-purchase offer. Choose products from categories that are often bought together, which needs a separate basket analysis. Exclude customers whose last order was late or got a low score until the delivery issue is handled. This is a hypothesis; past data cannot show whether the campaign will work.

**How to measure.** Run an A/B test with a random control group from the same segment. Compare the repeat rate and revenue per customer after 60-90 days.

## 5. Revenue is spread across many categories and products

**Observation.** The top 10 categories make up about 62% of revenue, led by health_beauty (9.33%), watches_gifts (8.82%) and bed_bath_table (7.74%). The top 10 products by revenue make up only about 3.35%. Ranking products by units and by revenue gives different lists; only 5 products appear in both.

**Possible explanations.** It is a marketplace with a very wide catalogue.

**Recommendation.** Plan at **category** level, not product level, for range and marketing. Track bestseller lists both by units and by revenue, because they answer different questions: units relate to logistics and stock, revenue to sales.

**How to measure.** Revenue share by category (dashboard page 2), checked every month.

## 6. Regional concentration and order value

**Observation.** The Southeast brings 65.41% of revenue, and SP alone brings 38.33%. Revenue per order is higher in the North (182.11) and Northeast (165.53) than in the Southeast (130.64). These regions also pay more freight per order (41.35 and 35.99 vs 19.84), and their freight-to-product ratio is higher (22.71% and 21.74% vs 15.18%).

**Possible explanations.** Distance from sellers raises freight. Customers in distant regions may combine items or buy more expensive products to make the shipping worth it. The data does not tell which.

**Recommendation.** Do not read a low revenue share as low performance: there is no population or market-size data. For the North and Northeast, test freight promotions such as free shipping above a threshold, and track both orders and margin. Margin needs cost data that this dataset does not have.

**How to measure.** Orders, AOV and late share by region (dashboard page 3), before and after any freight change.

## 7. Payments

**Observation.** Credit card is used in 77.02% of delivered orders and carries 78.46% of payment value; boleto follows with 17.96%. Only 33.20% of credit-card payments are single-installment.

**Recommendation.** Keep instalment options visible at checkout. Their effect on conversion cannot be measured here, because the data has no checkout sessions or abandoned carts.

---

## Data limitations

- Only delivered orders are counted as revenue. Aug 2018 may be slightly incomplete (some orders were still invoiced or shipped when the data was exported).
- The data has no product names, costs, margins, marketing spend, website traffic or population figures.
- The currency is not stated on the dataset page. Olist is a Brazilian marketplace, so the Brazilian real (BRL) is likely, but this is an assumption.
- Two category translations (`pc_gamer` and `portateis_cozinha_e_preparadores_de_alimentos`) were added manually (`sql/08`).
- RFM thresholds and segment names are the analyst's choice.
- `order_payments` totals are 2,688.02 higher than items plus freight for delivered orders. The dataset does not explain this difference.
