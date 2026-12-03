-- Q1: How many orders are in the dataset?
SELECT COUNT(*) AS total_orders
FROM olist_orders_dataset;
-- Q2: What order statuses exist, and how common is each?
SELECT order_status,
    COUNT(*) AS num_orders
FROM olist_orders_dataset
GROUP BY order_status
ORDER BY num_orders DESC;
-- Q3: Orders vs unique customers (repeat buyer check)
SELECT COUNT(*) AS order_records,
    COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM olist_customers_dataset;
-- ============================================================
-- 02_cleaning.sql
-- Olist E-commerce Project: data quality checks
-- ============================================================
-- ============================================================
-- SECTION 1: NULL CHECKS
-- ============================================================
-- 1.1 Nulls in the orders table
-- (COUNT(*) - COUNT(col) = number of NULLs in col)
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(order_id) AS null_order_id,
    COUNT(*) - COUNT(customer_id) AS null_customer_id,
    COUNT(*) - COUNT(order_status) AS null_status,
    COUNT(*) - COUNT(order_purchase_timestamp) AS null_purchase_ts,
    COUNT(*) - COUNT(order_approved_at) AS null_approved,
    COUNT(*) - COUNT(order_delivered_carrier_date) AS null_carrier_date,
    COUNT(*) - COUNT(order_delivered_customer_date) AS null_delivered,
    COUNT(*) - COUNT(order_estimated_delivery_date) AS null_estimated
FROM olist_orders_dataset;
-- 1.2 Are missing delivery dates explained by order status?
SELECT order_status,
    COUNT(*) AS num_orders
FROM olist_orders_dataset
WHERE order_delivered_customer_date IS NULL
GROUP BY order_status
ORDER BY num_orders DESC;
-- 1.3 Delivered orders that still have no delivery date (real data problem)
SELECT COUNT(*) AS delivered_but_no_date
FROM olist_orders_dataset
WHERE order_status = 'delivered'
    AND order_delivered_customer_date IS NULL;
-- 1.4 Nulls in the products table
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(product_category_name) AS null_category,
    COUNT(*) - COUNT(product_weight_g) AS null_weight,
    COUNT(*) - COUNT(product_photos_qty) AS null_photos
FROM olist_products_dataset;
-- 1.5 Nulls in the reviews table
-- (missing comments are normal: most people only leave a score)
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(review_score) AS null_score,
    COUNT(*) - COUNT(review_comment_title) AS null_title,
    COUNT(*) - COUNT(review_comment_message) AS null_message
FROM olist_order_reviews_dataset;
-- 1.6 Nulls in order items and payments
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(price) AS null_price,
    COUNT(*) - COUNT(freight_value) AS null_freight
FROM olist_order_items_dataset;
SELECT COUNT(*) AS total_rows,
    COUNT(*) - COUNT(payment_type) AS null_payment_type,
    COUNT(*) - COUNT(payment_value) AS null_payment_value
FROM olist_order_payments_dataset;
-- ============================================================
-- SECTION 2: DUPLICATE CHECKS
-- ============================================================
-- 2.1 Duplicate order_id in orders (should be 0: one row per order)
SELECT order_id,
    COUNT(*) AS cnt
FROM olist_orders_dataset
GROUP BY order_id
HAVING COUNT(*) > 1;
-- 2.2 Duplicate customer_id in customers (should be 0)
SELECT customer_id,
    COUNT(*) AS cnt
FROM olist_customers_dataset
GROUP BY customer_id
HAVING COUNT(*) > 1;
-- 2.3 Duplicate product_id in products (should be 0)
SELECT product_id,
    COUNT(*) AS cnt
FROM olist_products_dataset
GROUP BY product_id
HAVING COUNT(*) > 1;
-- 2.4 Duplicate seller_id in sellers (should be 0)
SELECT seller_id,
    COUNT(*) AS cnt
FROM olist_sellers_dataset
GROUP BY seller_id
HAVING COUNT(*) > 1;
-- 2.5 Duplicate review_id in reviews (expect some)
SELECT COUNT(*) AS review_ids_appearing_more_than_once
FROM (
        SELECT review_id
        FROM olist_order_reviews_dataset
        GROUP BY review_id
        HAVING COUNT(*) > 1
    );
-- 2.6 Orders with more than one review
SELECT COUNT(*) AS orders_with_multiple_reviews
FROM (
        SELECT order_id
        FROM olist_order_reviews_dataset
        GROUP BY order_id
        HAVING COUNT(*) > 1
    );
-- 2.7 Fully duplicated rows in geolocation (expect MANY)
SELECT COUNT(*) AS total_rows,
    (
        SELECT COUNT(*)
        FROM (
                SELECT DISTINCT *
                FROM olist_geolocation_dataset
            )
    ) AS distinct_rows
FROM olist_geolocation_dataset;
-- 2.8 Order items: (order_id, order_item_id) should be unique
SELECT order_id,
    order_item_id,
    COUNT(*) AS cnt
FROM olist_order_items_dataset
GROUP BY order_id,
    order_item_id
HAVING COUNT(*) > 1;
-- ============================================================
-- SECTION 3: DATE FORMAT CHECKS
-- ============================================================
-- 3.1 Eyeball the date formats
SELECT order_purchase_timestamp,
    order_approved_at,
    order_delivered_customer_date,
    order_estimated_delivery_date
FROM olist_orders_dataset
LIMIT 5;
-- 3.2 Can SQLite parse the dates? (a NULL result means parsing failed)
SELECT order_purchase_timestamp,
    DATE(order_purchase_timestamp) AS parsed_date,
    STRFTIME('%Y-%m', order_purchase_timestamp) AS year_month
FROM olist_orders_dataset
LIMIT 5;
-- 3.3 Count rows where a non-null date fails to parse (should be 0)
SELECT COUNT(*) AS unparseable_purchase_dates
FROM olist_orders_dataset
WHERE order_purchase_timestamp IS NOT NULL
    AND DATE(order_purchase_timestamp) IS NULL;
-- 3.4 Date range of the data
SELECT MIN(order_purchase_timestamp) AS first_order,
    MAX(order_purchase_timestamp) AS last_order
FROM olist_orders_dataset;
-- 3.5 Orders per month (reveals incomplete months at the edges)
SELECT STRFTIME('%Y-%m', order_purchase_timestamp) AS year_month,
    COUNT(*) AS num_orders
FROM olist_orders_dataset
GROUP BY year_month
ORDER BY year_month;
-- 3.6 Logical date errors: delivered before purchased (should be 0)
SELECT COUNT(*) AS delivered_before_purchase
FROM olist_orders_dataset
WHERE order_delivered_customer_date < order_purchase_timestamp;
-- ============================================================
-- SECTION 4: VALUE & CONSISTENCY CHECKS
-- ============================================================
-- 4.1 Review scores should be 1 to 5 only
SELECT review_score,
    COUNT(*) AS cnt
FROM olist_order_reviews_dataset
GROUP BY review_score
ORDER BY review_score;
-- 4.2 Payment types
SELECT payment_type,
    COUNT(*) AS cnt
FROM olist_order_payments_dataset
GROUP BY payment_type
ORDER BY cnt DESC;
-- 4.3 Suspicious prices and payments (zero or negative)
SELECT MIN(price) AS min_price,
    MAX(price) AS max_price,
    AVG(price) AS avg_price
FROM olist_order_items_dataset;
SELECT COUNT(*) AS zero_or_negative_payments
FROM olist_order_payments_dataset
WHERE payment_value <= 0;
-- 4.4 Products whose category has no English translation
SELECT COUNT(*) AS products_without_translation
FROM olist_products_dataset p
    LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
WHERE p.product_category_name IS NOT NULL
    AND t.product_category_name IS NULL;
-- ============================================================
-- SECTION 5: RELATIONSHIP (ORPHAN) CHECKS
-- ============================================================
-- 5.1 Orders with no matching customer (should be 0)
SELECT COUNT(*) AS orders_without_customer
FROM olist_orders_dataset o
    LEFT JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
WHERE c.customer_id IS NULL;
-- 5.2 Orders with no items
SELECT COUNT(*) AS orders_without_items
FROM olist_orders_dataset o
    LEFT JOIN olist_order_items_dataset i ON o.order_id = i.order_id
WHERE i.order_id IS NULL;
-- 5.3 Order items pointing to a missing product (should be 0)
SELECT COUNT(*) AS items_without_product
FROM olist_order_items_dataset i
    LEFT JOIN olist_products_dataset p ON i.product_id = p.product_id
WHERE p.product_id IS NULL;