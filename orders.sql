-- 01  What is in the orders file?
SELECT COUNT(*) AS order_rows, COUNT(DISTINCT order_id) AS order_ids,
       SUM(amount) AS total_amount
FROM orders;

-- 02  What changes when we join every customer version?
SELECT COUNT(*) AS joined_rows, COUNT(DISTINCT o.order_id) AS order_ids,
       SUM(o.amount) AS total_amount
FROM orders AS o
JOIN customers AS c ON o.customer_id = c.customer_id;

-- 03  Follow one order through that join.
SELECT o.order_id, o.amount, o.customer_id, c.country, DATE(c.updated_at) AS updated
FROM orders AS o
JOIN customers AS c ON o.customer_id = c.customer_id
WHERE o.order_id = 'O00054'
ORDER BY c.updated_at;

-- 04  How many customers do those rows represent?
SELECT COUNT(*) AS customer_rows, COUNT(DISTINCT customer_id) AS customer_ids
FROM customers;

-- 05  Stop if any customer has tied or missing update times.
SELECT COUNT(*) AS ambiguous_groups
FROM (
    SELECT customer_id, updated_at
    FROM customers
    GROUP BY customer_id, updated_at
    HAVING COUNT(*) > 1 OR updated_at IS NULL
) AS problems;

-- 06  Keep the most recent update for each customer.
CREATE OR REPLACE TEMP VIEW latest_customers AS
SELECT customer_id, country, updated_at
FROM (
    SELECT *, ROW_NUMBER() OVER (
        PARTITION BY customer_id ORDER BY updated_at DESC
    ) AS rn
    FROM customers
) AS ranked
WHERE rn = 1;
SELECT COUNT(*) AS customer_rows, COUNT(DISTINCT customer_id) AS customer_ids
FROM latest_customers;

-- 07  Which order rows would the inner join lose?
SELECT COUNT(*) AS unmatched_order_rows
FROM orders AS o
LEFT ANTI JOIN latest_customers AS c ON o.customer_id = c.customer_id;

-- 08  Does joining the latest customer records preserve the input?
SELECT COUNT(*) AS joined_rows, COUNT(DISTINCT o.order_id) AS order_ids,
       SUM(o.amount) AS total_amount
FROM orders AS o
JOIN latest_customers AS c ON o.customer_id = c.customer_id;

-- 09  Which order appears twice with every field identical?
SELECT order_id, customer_id, CAST(order_ts AS STRING) AS ordered,
       status, amount, COUNT(*) AS copies
FROM orders
GROUP BY order_id, customer_id, order_ts, status, amount
HAVING COUNT(*) > 1;

-- 10  Remove the exact copy from the input before joining.
WITH unique_orders AS (SELECT DISTINCT * FROM orders)
SELECT COUNT(*) AS joined_rows, COUNT(DISTINCT o.order_id) AS order_ids,
       SUM(o.amount) AS total_amount
FROM unique_orders AS o
JOIN latest_customers AS c ON o.customer_id = c.customer_id;

-- 11  Which country does the latest record assign to both orders?
SELECT o.order_id, DATE(o.order_ts) AS ordered, c.country AS latest_country,
       DATE(c.updated_at) AS updated
FROM orders AS o
JOIN latest_customers AS c ON o.customer_id = c.customer_id
WHERE o.order_id IN ('O00054', 'O00056')
ORDER BY o.order_ts;

-- 12  How many raw order rows have no customer record by order time?
SELECT COUNT(*) AS rows_without_prior_update
FROM orders AS o
LEFT ANTI JOIN customers AS c
  ON o.customer_id = c.customer_id AND c.updated_at <= o.order_ts;
