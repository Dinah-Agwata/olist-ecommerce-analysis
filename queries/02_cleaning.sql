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