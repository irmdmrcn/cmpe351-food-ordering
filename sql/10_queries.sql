SET search_path TO food, public;
SET TIME ZONE 'Europe/Istanbul';

-- Q01: recipe line count, preferred supplier food cost and percentage of menu price
SELECT m.menu_item_id,m.item_name,count(r.ingredient_id) AS recipe_lines,
       CASE WHEN count(r.ingredient_id)=count(s.ingredient_id) THEN sum(r.quantity_per_portion*s.unit_price) END AS food_cost,
       CASE WHEN count(r.ingredient_id)=count(s.ingredient_id) THEN round(100*sum(r.quantity_per_portion*s.unit_price)/nullif(m.current_price,0),2) END AS cost_percent
FROM menu_item m LEFT JOIN recipe_line r USING(menu_item_id)
LEFT JOIN supplier_offer s ON s.ingredient_id=r.ingredient_id AND s.is_preferred
GROUP BY m.menu_item_id ORDER BY m.menu_item_id;

-- Q02: stock below reorder level with preferred supplier and lead time
SELECT b.branch_code,i.ingredient_name,bs.on_hand-bs.reserved AS available,bs.reorder_level,s.supplier_name,so.lead_time_days
FROM branch_stock bs JOIN branch b USING(branch_id) JOIN ingredient i USING(ingredient_id)
LEFT JOIN supplier_offer so ON so.ingredient_id=i.ingredient_id AND so.is_preferred
LEFT JOIN supplier s USING(supplier_id)
WHERE bs.on_hand-bs.reserved<bs.reorder_level ORDER BY 1,2;

-- Q03a: customers who never placed an order, using left join
SELECT c.customer_id,c.full_name FROM customer c LEFT JOIN customer_order o
ON o.customer_id=c.customer_id AND o.status<>'CART' WHERE o.order_id IS NULL ORDER BY 1;
-- Q03b: same question using not exists
SELECT c.customer_id,c.full_name FROM customer c WHERE NOT EXISTS
(SELECT 1 FROM customer_order o WHERE o.customer_id=c.customer_id AND o.status<>'CART') ORDER BY 1;

-- Q04: monthly net sales in 2026, delivered order count and average basket
-- net sales here means delivered order total less recorded refunds
WITH refunds AS (SELECT order_id,sum(amount) AS refunded FROM payment WHERE payment_type='REFUND' GROUP BY order_id),
months AS (SELECT generate_series(date '2026-01-01',date '2026-12-01',interval '1 month')::date AS month)
SELECT m.month,count(o.order_id) AS delivered_orders,coalesce(sum(o.total_amount-coalesce(r.refunded,0)),0) AS net_sales,
round(avg(o.total_amount-coalesce(r.refunded,0)),2) AS average_basket
FROM months m LEFT JOIN customer_order o ON date_trunc('month',o.order_time)::date=m.month AND o.status='DELIVERED'
LEFT JOIN refunds r USING(order_id) GROUP BY m.month ORDER BY m.month;

-- Q05: top three menu items by quantity sold per branch
WITH sales AS (SELECT o.branch_id,l.menu_item_id,sum(l.quantity) AS units FROM customer_order o JOIN order_line l USING(order_id) WHERE o.status='DELIVERED' GROUP BY 1,2),
ranked AS (SELECT *,row_number() OVER(PARTITION BY branch_id ORDER BY units DESC,menu_item_id) AS rank_no FROM sales)
SELECT b.branch_code,m.item_name,r.units,r.rank_no FROM ranked r JOIN branch b USING(branch_id) JOIN menu_item m USING(menu_item_id) WHERE rank_no<=3 ORDER BY 1,4;

-- Q06: couriers with above-average review ratings
SELECT d.courier_id,e.full_name,round(avg(r.rating),2) AS average_rating FROM delivery d JOIN review r USING(order_id) JOIN employee e ON e.employee_id=d.courier_id GROUP BY d.courier_id,e.full_name HAVING avg(r.rating)>(SELECT avg(rating) FROM review) ORDER BY 1;

-- Q07: stock on hand but no usage in the last 90 days of the data
SELECT b.branch_code,i.ingredient_name,s.on_hand FROM branch_stock s JOIN branch b USING(branch_id) JOIN ingredient i USING(ingredient_id)
WHERE s.on_hand>0 AND NOT EXISTS (SELECT 1 FROM stock_movement m WHERE m.branch_id=s.branch_id AND m.ingredient_id=s.ingredient_id AND m.movement_type IN ('CONSUMPTION','PREP_INPUT') AND m.movement_time>=(SELECT max(movement_time)-interval '90 days' FROM stock_movement)) ORDER BY 1,2;

-- Q08: stored total versus recomputed total, expected 0 rows
SELECT o.order_id,o.total_amount,round((coalesce(sum(l.quantity*l.unit_price_charged),0)-o.discount+o.delivery_fee_charged)*1.20,2) AS recomputed
FROM customer_order o LEFT JOIN order_line l USING(order_id) GROUP BY o.order_id
HAVING o.total_amount<>round((coalesce(sum(l.quantity*l.unit_price_charged),0)-o.discount+o.delivery_fee_charged)*1.20,2) ORDER BY 1;

-- Q09: combined planned prep batch shortages
WITH needs AS (SELECT p.branch_id,r.source_ingredient_id AS ingredient_id,sum(p.batch_count*r.quantity_per_batch) AS required FROM prep_batch p JOIN prep_recipe_line r USING(prepared_ingredient_id) WHERE p.status='PLANNED' GROUP BY 1,2)
SELECT b.branch_code,i.ingredient_name,n.required,coalesce(s.on_hand-s.reserved,0) AS available,n.required-coalesce(s.on_hand-s.reserved,0) AS shortage FROM needs n JOIN branch b USING(branch_id) JOIN ingredient i USING(ingredient_id) LEFT JOIN branch_stock s USING(branch_id,ingredient_id) WHERE n.required>coalesce(s.on_hand-s.reserved,0) ORDER BY 1,2;

-- Q10: cheapest supplier and price difference to preferred supplier
WITH ranked AS (SELECT *,row_number() OVER(PARTITION BY ingredient_id ORDER BY unit_price,supplier_id) AS rn FROM supplier_offer)
SELECT i.ingredient_name,s.supplier_name,c.unit_price AS cheapest_price,p.unit_price AS preferred_price,p.unit_price-c.unit_price AS price_difference FROM ingredient i LEFT JOIN ranked c ON c.ingredient_id=i.ingredient_id AND c.rn=1 LEFT JOIN supplier s ON s.supplier_id=c.supplier_id LEFT JOIN supplier_offer p ON p.ingredient_id=i.ingredient_id AND p.is_preferred ORDER BY 1;

-- Q11: employee, manager and branch headcount
SELECT e.employee_id,e.full_name,m.full_name AS manager_name,b.branch_code,count(*) OVER(PARTITION BY e.branch_id) AS branch_headcount FROM employee e LEFT JOIN employee m ON m.employee_id=e.manager_id JOIN branch b ON b.branch_id=e.branch_id ORDER BY e.employee_id;

-- Q12: campaigns with more than 80 percent of uses consumed
SELECT c.campaign_code,c.max_uses,count(o.order_id) AS used,c.max_uses-count(o.order_id) AS uses_left FROM campaign c LEFT JOIN customer_order o ON o.campaign_id=c.campaign_id AND o.status NOT IN ('CART','CANCELLED') GROUP BY c.campaign_id HAVING count(o.order_id)>0.8*c.max_uses ORDER BY 1;

-- Q13: average delivery time by branch and quarter
SELECT b.branch_code,date_trunc('quarter',o.order_time)::date AS quarter,round(avg(extract(epoch FROM d.delivered_at-o.order_time)/60),2) AS average_minutes FROM delivery d JOIN customer_order o USING(order_id) JOIN branch b ON b.branch_id=o.branch_id WHERE d.delivered_at IS NOT NULL GROUP BY 1,2 ORDER BY 1,2;

-- Q14: suppliers offering every ingredient of menu item 1 (relational division)
SELECT s.supplier_id,s.supplier_name FROM supplier s WHERE NOT EXISTS (SELECT 1 FROM recipe_line r WHERE r.menu_item_id=1 AND NOT EXISTS(SELECT 1 FROM supplier_offer so WHERE so.supplier_id=s.supplier_id AND so.ingredient_id=r.ingredient_id)) ORDER BY 1;

-- Q15: cities with addresses only and cities with both addresses and branches
WITH address_only AS (SELECT city FROM customer_address EXCEPT SELECT city FROM branch), both_cities AS (SELECT city FROM customer_address INTERSECT SELECT city FROM branch)
SELECT 'address_only' AS city_type,city FROM address_only UNION ALL SELECT 'both',city FROM both_cities ORDER BY 1,2;

-- Q16: stock value by branch at last received purchase price and grand total
-- missing purchase prices stay unknown rather than silently using a different price
WITH valued AS (SELECT b.branch_code,s.on_hand,p.unit_price FROM branch_stock s JOIN branch b USING(branch_id) LEFT JOIN LATERAL (SELECT l.unit_price FROM purchase_order_line l JOIN purchase_order o USING(purchase_order_id) JOIN purchase_receipt r USING(purchase_order_id,line_no) WHERE o.branch_id=s.branch_id AND l.ingredient_id=s.ingredient_id ORDER BY r.received_at DESC,r.receipt_id DESC LIMIT 1) p ON true)
SELECT coalesce(branch_code,'TOTAL') AS branch,round(sum(on_hand*unit_price),2) AS known_stock_value,count(*) FILTER(WHERE unit_price IS NULL AND on_hand>0) AS missing_price_rows FROM valued GROUP BY ROLLUP(branch_code) ORDER BY grouping(branch_code),branch_code;

-- Q17: monthly percentage delivered within 30 minutes
SELECT date_trunc('month',o.order_time)::date AS month,count(*) AS delivered,round(100.0*count(*) FILTER(WHERE d.delivered_at-o.order_time<=interval '30 minutes')/count(*),2) AS within_30_percent FROM delivery d JOIN customer_order o USING(order_id) WHERE d.delivered_at IS NOT NULL GROUP BY 1 ORDER BY 1;

-- Q18: ABC consumption value in 2026 using preferred supplier prices
-- the item crossing a threshold stays in the preceding class
WITH costs AS (SELECT m.ingredient_id,sum(-m.quantity_change*s.unit_price) AS value FROM stock_movement m JOIN supplier_offer s ON s.ingredient_id=m.ingredient_id AND s.is_preferred WHERE m.movement_type IN ('CONSUMPTION','PREP_INPUT') AND m.quantity_change<0 AND m.movement_time>=date '2026-01-01' AND m.movement_time<date '2027-01-01' GROUP BY 1), ranked AS (SELECT *,sum(value) OVER(ORDER BY value DESC,ingredient_id ROWS UNBOUNDED PRECEDING) AS cumulative,sum(value) OVER() AS total FROM costs)
SELECT i.ingredient_name,r.value,round(100*r.cumulative/nullif(r.total,0),2) AS cumulative_percent,CASE WHEN (r.cumulative-r.value)<0.8*r.total THEN 'A' WHEN (r.cumulative-r.value)<0.95*r.total THEN 'B' ELSE 'C' END AS abc_class FROM ranked r JOIN ingredient i USING(ingredient_id) ORDER BY r.value DESC,r.ingredient_id;

-- Q19: wallet history and running balance for customer 1
SELECT transaction_id,transaction_time,transaction_type,amount_change,sum(amount_change) OVER(ORDER BY transaction_time,transaction_id ROWS UNBOUNDED PRECEDING) AS running_balance FROM wallet_transaction WHERE customer_id=1 ORDER BY transaction_time,transaction_id;

-- Q20: late deliveries with courier's total number of late deliveries
SELECT o.order_id,d.courier_id,e.full_name,round(extract(epoch FROM d.delivered_at-o.promised_at)/60,2) AS minutes_late,count(*) OVER(PARTITION BY d.courier_id) AS courier_late_count FROM delivery d JOIN customer_order o USING(order_id) JOIN employee e ON e.employee_id=d.courier_id WHERE d.delivered_at>o.promised_at ORDER BY d.courier_id,o.order_id;
