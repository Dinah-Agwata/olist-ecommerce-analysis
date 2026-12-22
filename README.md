# E-commerce Sales & Customer Behavior Analysis (Olist)

An end-to-end analytics project using SQL and Python on a Brazilian e-commerce dataset of about 100,000 orders across 9 related tables.

> **Status: in progress.** Data loading, the data model, and the first exploration queries are done. Data quality checks are under way, and the analysis and dashboard stages come next. This README is updated as each stage is finished.

## Business question

*Where is the business making and losing money, and what should it do about it?*

## Dataset

[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), published on Kaggle. It contains orders placed on the Olist marketplace between 2016 and 2018, across 9 CSV files:

| Table | One row represents |
|---|---|
| `olist_orders_dataset` | One order |
| `olist_customers_dataset` | One customer record (a new `customer_id` is created for each order) |
| `olist_order_items_dataset` | One item within an order |
| `olist_order_payments_dataset` | One payment on an order |
| `olist_order_reviews_dataset` | One review of an order |
| `olist_products_dataset` | One product |
| `olist_sellers_dataset` | One seller |
| `product_category_name_translation` | Portuguese to English category names |
| `olist_geolocation_dataset` | One zip-code-prefix coordinate |

The raw data is not stored in this repository. To reproduce the project, download it from Kaggle and place the CSV files in the `data/` folder.

## Tools

- **SQL (SQLite)** for data storage, validation, and analysis
- **Python** (`sqlite3`, `pandas`) for loading data into the database
- **DB Browser for SQLite** for writing and testing queries
- **VS Code and Git/GitHub** for project management

## Project structure

```
olist_project/
├── data/                  # raw CSV files (not tracked)
├── queries/
│   ├── 01_exploration.sql # first exploration queries
│   └── 02_cleaning.sql    # data quality checks
├── load_data.py           # loads all CSVs into a SQLite database
└── README.md
```

## How to run it

1. Download the dataset from Kaggle and place the 9 CSV files in `data/`.
2. Install pandas: `pip install pandas`
3. Build the database: `python load_data.py`
4. Open `olist.db` in DB Browser for SQLite and run the queries in `queries/`.

## Key things I learned about the data

- **`customer_id` is not a person.** Olist creates a new `customer_id` for every order, so counting real customers and repeat buyers requires `customer_unique_id`.
- **Watch the grain of each table.** An order can have several items and several payments. Joining all of them at once multiplies rows and inflates revenue, so each join needs a check on what one row represents.
- **Some missing values are legitimate.** For example, cancelled or in-transit orders have no delivery date, so these are understood before anything is removed or filled.

## Progress

- [x] Choose a dataset and define the business question
- [x] Load the 9 CSV files into a SQLite database
- [x] Understand the data model and the relationships between tables
- [x] First exploration queries (order counts, order statuses, orders vs. unique customers)
- [x] Data quality checks: nulls, duplicates, date formats, orphaned records 
- [x ] Sales trends and product category performance
- [ ] Customer analysis: repeat buyers and RFM segmentation
- [ ] Delivery performance vs. review scores
- [ ] Python analysis and charts
- [ ] Dashboard
- [ ] Insights and recommendations

## Findings

## Data quality findings

- **Corrupted dates fixed.** Opening and saving a CSV in Excel rewrote the dates as month/day/year with no seconds, which made all 99,441 order dates unreadable to SQLite. I caught it with a parse check, re-downloaded the source files, and reloaded the database.

- **Missing delivery dates are mostly legitimate.** About 3,000 orders have no delivery date, almost all because they are shipped, in processing, cancelled, or unavailable. I keep them and exclude them from delivery-time calculations. 8 orders marked "delivered" have no delivery date, which I flag as inconsistent.
- **The geolocation table has about 26% exact duplicate rows** (1,000,163 rows, 738,332 distinct). I will deduplicate it before any location analysis.
- **Orders, customers, and products have no duplicate IDs.**

- **The first and last months are incomplete.** Orders for Sep to Dec 2016 and Sep to Oct 2018 are very sparse, so trend analysis uses January 2017 to August 2018 only.

- **Zero-value payments belong to cancelled orders.** The 3 payments with an undefined type are all on cancelled orders, so revenue calculations exclude cancelled orders.

- **Table relationships are intact.** There are no orders without customers or items without products. The 775 orders without items are almost all unavailable or cancelled.

## Author

**Dinah Buyeke Agwata**
dinahbagwata@gmail.com
