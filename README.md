# E-Commerce Customer Intelligence & Revenue Analytics

A resume-level end-to-end data analytics project using **MySQL + Python/Pandas + Power BI**.

## Business Goal
Analyze an e-commerce business to answer:
- How is revenue changing over time?
- Which products/categories drive revenue?
- Who are the highest-value customers?
- Which customers are at risk of becoming inactive?
- How strong is customer retention?
- Which products/categories have high return rates?
- Which cities/customer segments generate the most value?

## Tech Stack
- MySQL 8+
- Python 3
- Pandas
- Power BI
- SQL: CTEs, window functions, CASE, joins, subqueries, date functions

## Dataset
The included generator creates realistic synthetic data:
- 10,000 customers
- 500 products
- 50,000 orders
- 100,000+ order items
- payments
- reviews
- returns

No real customer information is used.

## Run

### 1. Generate CSV data
```bash
cd python
python generate_data.py
```

### 2. Create MySQL database
Run:
```sql
SOURCE sql/01_schema.sql;
```

Then load the generated CSV files using MySQL `LOAD DATA LOCAL INFILE`, or import them through MySQL Workbench.

### 3. Run analytics
```sql
SOURCE sql/02_analytics.sql;
```

### 4. Power BI
Import the MySQL tables/views and build the dashboard described in:
`dashboard/dashboard_spec.md`

## Suggested resume title
**E-Commerce Customer Intelligence & Revenue Analytics Platform**
