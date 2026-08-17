# Power BI Dashboard Specification

## Page 1 — Executive Overview
Cards:
- Total Revenue
- Total Orders
- Active Customers
- Average Order Value
- Repeat Purchase Rate

Charts:
1. Monthly Revenue + MoM Growth
2. Revenue by Category
3. Revenue by Acquisition Channel
4. Top 10 Products

Slicers:
- Date
- State
- Category
- Acquisition Channel

## Page 2 — Customer Intelligence
Cards:
- Total Customers
- Repeat Customers
- Average Customer Value

Charts:
- Customer segment distribution
- RFM segment revenue
- Revenue by city
- Top 20 customers
- At-risk customers

## Page 3 — Product & Operations
Charts:
- Category revenue and margin
- Product ranking within category
- Return rate by category
- Rating vs Revenue scatter plot
- Payment success rate

## Recommended KPI formulas
Revenue = SUM(order_items[quantity] * order_items[unit_price] * (1 - order_items[discount_pct]/100))

AOV = Revenue / DISTINCTCOUNT(orders[order_id])

Repeat Purchase Rate =
repeat customers / customers with at least one delivered order

Return Rate =
returned units / sold units

## Dashboard story
1. Start with overall business performance.
2. Show what categories/products drive revenue.
3. Explain who the valuable customers are.
4. Identify at-risk customers.
5. Highlight operational issues such as returns/payment failures.
6. End with actionable recommendations.
