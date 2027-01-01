-- 13  Which country was on file when each order arrived?
CREATE OR REPLACE TEMP VIEW orders_at_time AS
WITH lookups AS (
    -- Ask each question once. Keep the original order rows for the final join.
    SELECT DISTINCT customer_id, order_ts FROM orders
), ranked AS (
    SELECT k.customer_id, k.order_ts, c.country, c.updated_at,
           ROW_NUMBER() OVER (
               PARTITION BY k.customer_id, k.order_ts
               ORDER BY c.updated_at DESC
           ) AS rn
    FROM lookups AS k
    LEFT JOIN customers AS c
      ON c.customer_id = k.customer_id AND c.updated_at <= k.order_ts
)
SELECT o.*, r.country AS country_on_file, r.updated_at
FROM orders AS o
LEFT JOIN ranked AS r
  ON r.customer_id = o.customer_id AND r.order_ts = o.order_ts AND r.rn = 1;
SELECT order_id, DATE(order_ts) AS ordered, country_on_file, DATE(updated_at) AS updated
FROM orders_at_time
WHERE order_id IN ('O00054', 'O00056')
ORDER BY order_ts;

-- 14  Did every raw row survive, including both copies of O00501?
SELECT COUNT(*) AS order_rows, COUNT(DISTINCT order_id) AS order_ids,
       COUNT_IF(order_id = 'O00501') AS copies,
       COUNT_IF(country_on_file IS NULL) AS unknown,
       COUNT_IF(updated_at > order_ts) AS future_updates,
       SUM(amount) AS total_amount
FROM orders_at_time;
