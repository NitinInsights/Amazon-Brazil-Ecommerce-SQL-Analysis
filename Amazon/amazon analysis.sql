use amazon;
show tables;

#Q1. Find the total number of orders fulfilled by each seller state. 

SELECT sellers.seller_state,
       COUNT(DISTINCT order_items.order_id) AS total_orders
FROM sellers
JOIN order_items ON sellers.seller_id = order_items.seller_id
JOIN orders ON order_items.order_id = orders.order_id
WHERE orders.order_status = 'delivered'
GROUP BY sellers.seller_state
ORDER BY total_orders DESC;

#Q2. For each product category, calculate the cumulative revenue generated as orders come in over time. 

WITH category_order_revenue AS (
    SELECT products.product_category_name,
           orders.order_id,
           orders.order_purchase_timestamp,
           SUM(order_items.price) AS order_revenue
    FROM order_items
    JOIN orders   ON order_items.order_id = orders.order_id
    JOIN products ON order_items.product_id = products.product_id
    GROUP BY products.product_category_name,
             orders.order_id,
             orders.order_purchase_timestamp
)
SELECT product_category_name,
       order_id,
       order_purchase_timestamp,
       ROUND(order_revenue, 2) AS order_revenue,
       ROUND(SUM(order_revenue) OVER (
           PARTITION BY product_category_name
           ORDER BY order_purchase_timestamp, order_id
           ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ), 2) AS cumulative_revenue
FROM category_order_revenue
ORDER BY product_category_name, order_purchase_timestamp, order_id;      
         
         
#Q3. Which payment method do customers use the most, and what is the average order value for each payment type? 

SELECT order_payments.payment_type,
       COUNT(DISTINCT order_payments.order_id) AS total_orders,
       AVG(order_payments.payment_value) AS avg_order_value
FROM order_payments
GROUP BY order_payments.payment_type
ORDER BY total_orders DESC;

#Q4. Find the customer who has spent the most money across all their orders. 

SELECT customers.customer_unique_id,
       SUM(order_payments.payment_value) AS total_spent
FROM customers
JOIN orders ON customers.customer_id = orders.customer_id
JOIN order_payments ON orders.order_id = order_payments.order_id
GROUP BY customers.customer_unique_id
ORDER BY total_spent DESC
LIMIT 1;


#Q5. Find the average review score for each product category. 

SELECT products.product_category_name,
       AVG(order_reviews.review_score) AS avg_review_score
FROM order_reviews
JOIN order_items ON order_reviews.order_id = order_items.order_id
JOIN products ON order_items.product_id = products.product_id
GROUP BY products.product_category_name
ORDER BY avg_review_score;


#Q6. Find the total number of orders placed by each customer, broken down by the state they live in. 

SELECT customers.customer_state,
       customers.customer_unique_id,
       COUNT(orders.order_id) AS total_orders
FROM customers
JOIN orders ON customers.customer_id = orders.customer_id
GROUP BY customers.customer_state, customers.customer_unique_id
ORDER BY customers.customer_state, total_orders DESC;

#Q7. Identify sellers who registered on the platform but have never fulfilled a single order. 

SELECT sellers.seller_id, sellers.seller_city, sellers.seller_state
FROM sellers
LEFT JOIN order_items ON sellers.seller_id = order_items.seller_id
WHERE order_items.seller_id IS NULL;

#Q8. Find the top 5 product categories by total revenue. 

SELECT products.product_category_name,
       SUM(order_items.price) AS total_revenue
FROM order_items
JOIN products ON order_items.product_id = products.product_id
GROUP BY products.product_category_name
ORDER BY total_revenue DESC
LIMIT 5;

#Q9. Find the median delivery time (in days) between order placement and actual delivery. 

WITH delivery_times (delivery_days) AS (
    SELECT DATEDIFF(order_delivered_customer_date, order_purchase_timestamp)
    FROM orders
    WHERE order_delivered_customer_date IS NOT NULL
),
ranked_times (delivery_days, row_num, total_rows) AS (
    SELECT delivery_days,
           ROW_NUMBER() OVER (ORDER BY delivery_days),
           COUNT(*) OVER ()
    FROM delivery_times
)
SELECT AVG(delivery_days) AS median_delivery_days
FROM ranked_times
WHERE row_num IN (FLOOR((total_rows + 1) / 2), CEIL((total_rows + 1) / 2));

#Q10. Find all products that have never been ordered. 

SELECT products.product_id, products.product_category_name
FROM products
LEFT JOIN order_items ON products.product_id = order_items.product_id
WHERE order_items.product_id IS NULL;

#Q11. Find sellers who have fulfilled more orders than the average seller on the platform. 

WITH seller_orders AS (
    SELECT seller_id, COUNT(DISTINCT order_id) AS order_count
    FROM order_items
    GROUP BY seller_id
)
SELECT seller_id, order_count
FROM seller_orders
WHERE order_count > (SELECT AVG(order_count) FROM seller_orders)
ORDER BY order_count DESC;

#12. Find which Brazilian states have the highest average customer review score for orders delivered there. 

SELECT customers.customer_state,
       ROUND(AVG(order_reviews.review_score), 2) AS avg_review_score
FROM orders
JOIN customers     ON orders.customer_id = customers.customer_id
JOIN order_reviews ON orders.order_id = order_reviews.order_id
WHERE orders.order_status = 'delivered'
GROUP BY customers.customer_state
ORDER BY avg_review_score DESC;

#Q13. Identify customers who have placed orders but never left a review. 

SELECT COUNT(*) AS customers_without_review
FROM (
    SELECT DISTINCT customers.customer_unique_id
    FROM customers
    JOIN orders ON customers.customer_id = orders.customer_id
    WHERE customers.customer_unique_id NOT IN (
        SELECT customers.customer_unique_id
        FROM customers
        JOIN orders ON customers.customer_id = orders.customer_id
        JOIN order_reviews ON orders.order_id = order_reviews.order_id
    )
) AS never_reviewed;

#Q14. Find the month with the highest number of orders placed across the entire platform. 

SELECT MONTH(order_purchase_timestamp) AS order_month_number,
       COUNT(order_id) AS total_orders
FROM orders
GROUP BY MONTH(order_purchase_timestamp)
ORDER BY total_orders DESC
LIMIT 1;

