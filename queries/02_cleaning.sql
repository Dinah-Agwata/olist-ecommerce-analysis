-- 1.1 Nulls in the orders table
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(order_approved_at) AS null_approved,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS null_carrier_date,
    COUNT(*) - COUNT(order_delivered_customer_date) AS null_delivered
FROM olist_orders_dataset;
-- Result: 99,441 orders. Missing: 160 approved, 1,783 carrier date, 2,965 customer delivery date.
-- 1.2 Order statuses with a missing delivery date
SELECT order_status,
    COUNT(*) AS num_orders
FROM olist_orders_dataset
WHERE order_delivered_customer_date IS NULL
GROUP BY order_status
ORDER BY num_orders DESC;
-- Result: shipped 1,107; canceled 619; unavailable 609; invoiced 314; processing 301; delivered 8; [plus created/approved, add after checking].
-- Conclusion: nearly all are legitimate (in transit or never delivered). Keep them and exclude them from delivery-time calculations.
-- 1.3 Delivered orders with no delivery date
SELECT COUNT(*) AS delivered_but_no_date
FROM olist_orders_dataset
WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NULL;
-- Result: 8 orders. A real data inconsistency, so exclude them from delivery-time analysis.
-- 2.4 Geolocation exact duplicates
SELECT COUNT(*) AS total_rows,
    (
        SELECT COUNT(*)
        FROM (
                SELECT DISTINCT *
                FROM olist_geolocation_dataset
            )
    ) AS distinct_rows
FROM olist_geolocation_dataset;
-- Result: 1,000,163 total rows, 738,332 distinct rows (about 26% duplicates). Deduplicate before any location analysis.
SELECT COUNT(*) AS unparseable_purchase_dates
FROM olist_orders_dataset
WHERE order_purchase_timestamp IS NOT NULL
    AND DATE(order_purchase_timestamp) IS NULL;
-- Result: dates are in the format YYYY-MM-DD HH:MM:SS, which SQLite reads.
SELECT COUNT(*) AS unparseable_purchase_dates
FROM olist_orders_dataset
WHERE order_purchase_timestamp IS NOT NULL
    AND DATE(order_purchase_timestamp) IS NULL;
-- Result: 0 unparseable purchase dates so SQLite can read every date.
SELECT MIN(order_purchase_timestamp) AS first_order,
    MAX(order_purchase_timestamp) AS last_order
FROM olist_orders_dataset;
-- Result: first order 2016-09-04, last order 2018-10-17.
-- Orders per month
SELECT STRFTIME('%Y-%m', order_purchase_timestamp) AS year_month,
    COUNT(*) AS num_orders
FROM olist_orders_dataset
GROUP BY year_month
ORDER BY year_month;
-- Result: Sep-Dec 2016 has only 329 orders in total (November 2016 is missing) and Sep-Oct 2018 has 20, so those months are incomplete.
-- limit trend analysis (monthly revenue, growth, order counts) to January 2017 to August 2018. Including the edge months, a chart would show a false "crash" at the end and a false "launch" at the start.
-- Logical date erroe: delivered before purchase (should be 0)
SELECT COUNT(*) AS delivered_before_purchase
FROM olist_orders_dataset
WHERE order_delivered_customer_date < order_purchase_timestamp;
-- Result: 0 orders delivered before they were purchased.
-- Decision: restrict trend analysis to 2017-01 through 2018-08. Note the Nov 2017 spike (7,544 orders), likely Black Friday.
SELECT review_score,
    COUNT(*) AS cnt
FROM olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score;
-- Result: review scores 1-5 only, no invalid values. 5 stars = 57,328 (about 58%), 1 star = 11,424 (about 11.5%).
SELECT payment_type,
    COUNT(*) AS cnt
FROM olist_order_payments_dataset
GROUP BY payment_type
ORDER BY cnt DESC;
-- Result: payment types: credit_card 76,795; boleto 19,784; voucher 5,775; debit_card 1,529; not_defined 3.
SELECT MIN(price) AS min_price,
    MAX(price) AS max_price,
    ROUND(AVG(price), 2) AS avg_price
FROM olist_order_items_dataset;
-- Result: price min 0.85, max 6,735.00, avg 120.65. No zero or negative prices; a few very high prices skew the average.
-- The 3 payments with an undefined type
SELECT *
FROM olist_order_payments_dataset
WHERE payment_type = 'not_defined';
-- Result: 3 payments have type 'not_defined', all with payment_value 0. Negligible (3 of 103,886); check their orders' status.
-- The 5 most expensive items
SELECT order_id,
    product_id,
    price,
    freight_value
FROM olist_order_items_dataset
ORDER BY price DESC
LIMIT 5;
-- Result: top prices are 6,735; 6,729; 6,499; 4,799; 4,690, with high freight. Look like genuine high-value items, so we keep them. Use the median alongside the average.
SELECT order_id,
    order_status
FROM olist_orders_dataset
WHERE order_id IN (
        SELECT order_id
        FROM olist_order_payments_dataset
        WHERE payment_type = 'not_defined'
    );
-- Result: the 3 'not_defined' payments all belong to canceled orders (payment_value 0). Not an error.
-- Decision: exclude canceled orders from revenue calculations.
SELECT i.price,
    t.product_category_name_english AS category
FROM olist_order_items_dataset i
    JOIN olist_products_dataset p ON i.product_id = p.product_id
    LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
ORDER BY i.price DESC
LIMIT 5;
-- Result: the 5 most expensive items are in housewares, computers, art, and small_appliances. Plausible high-value items, so keep them.
-- Orders with no matching customer (expect 0)
SELECT COUNT(*) AS orders_without_customer
FROM olist_orders_dataset o
    LEFT JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;
-- Result: 0 orders without a customer; 0 items without a product. All table links are intact.
-- Order items pointing to a missing product (expect 0)
SELECT COUNT(*) AS items_without_product
FROM olist_order_items_dataset i
    LEFT JOIN olist_products_dataset p ON i.product_id = p.product_id
WHERE p.product_id IS NULL;
-- Result: 0 items without a product. All table links are intact.
-- Orders with no items, by status
SELECT o.order_status,
    COUNT(*) AS orders_without_items
FROM olist_orders_dataset o
    LEFT JOIN olist_order_items_dataset i ON o.order_id = i.order_id
WHERE i.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;
-- Result: 775 orders have no items: unavailable 603, canceled 164, created 5, invoiced 2, shipped 1.