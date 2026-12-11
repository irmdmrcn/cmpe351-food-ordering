SET search_path TO food, public;
-- Q01: active menu by category
SELECT c.category_name,m.item_name,m.current_price FROM category c JOIN menu_item m USING(category_id) WHERE m.active ORDER BY c.category_name,m.current_price;
-- Q02: order details including customer and branch
SELECT o.order_id,c.full_name,b.branch_code,o.status,o.total_amount FROM customer_order o JOIN customer c USING(customer_id) JOIN branch b USING(branch_id) ORDER BY o.order_id;
-- Q03: order line value
SELECT l.order_id,l.line_no,m.item_name,l.quantity,l.unit_price_charged,l.quantity*l.unit_price_charged AS line_total FROM order_line l JOIN menu_item m USING(menu_item_id) ORDER BY 1,2;
-- Q04: low available stock
SELECT * FROM v_branch_stock WHERE available<reorder_level ORDER BY branch_code,ingredient_name;
-- Q05: recipes with quantities
SELECT m.item_name,i.ingredient_name,r.quantity_per_portion,i.measurement_unit FROM recipe_line r JOIN menu_item m USING(menu_item_id) JOIN ingredient i USING(ingredient_id) ORDER BY 1,2;
-- Q06: suppliers and preferred offers
SELECT i.ingredient_name,s.supplier_name,o.unit_price,o.lead_time_days,o.is_preferred FROM supplier_offer o JOIN ingredient i USING(ingredient_id) JOIN supplier s USING(supplier_id) ORDER BY 1,5 DESC,3;
-- Q07: partial receipts
SELECT * FROM v_purchase_receipt_status WHERE received_quantity>0 AND remaining_quantity>0 ORDER BY 1,2;
-- Q08: daily delivered sales
SELECT * FROM v_daily_branch_sales ORDER BY sale_date,branch_code;
-- Q09: most ordered items
SELECT m.item_name,sum(l.quantity) AS units FROM order_line l JOIN menu_item m USING(menu_item_id) JOIN customer_order o USING(order_id) WHERE o.status='DELIVERED' GROUP BY m.menu_item_id ORDER BY units DESC,m.item_name LIMIT 10;
-- Q10: repeat customers (HAVING)
SELECT c.customer_id,c.full_name,count(*) AS orders FROM customer c JOIN customer_order o USING(customer_id) WHERE o.status='DELIVERED' GROUP BY c.customer_id HAVING count(*)>=2 ORDER BY orders DESC,c.customer_id;
-- Q11: customers who have not ordered (NOT EXISTS)
SELECT customer_id,full_name FROM customer c WHERE NOT EXISTS(SELECT 1 FROM customer_order o WHERE o.customer_id=c.customer_id) ORDER BY 1;
-- Q12: prices above category average (correlated subquery)
SELECT item_name,current_price FROM menu_item m WHERE current_price>(SELECT avg(current_price) FROM menu_item x WHERE x.category_id=m.category_id) ORDER BY 2 DESC;
-- Q13: payment status and refunds
SELECT * FROM v_order_payment_status ORDER BY order_id;
-- Q14: courier workload and capacity
SELECT *,3-active_deliveries AS remaining_capacity FROM v_courier_workload ORDER BY branch_code,employee_id;
-- Q15: average delivery minutes and late count
SELECT b.branch_code,round(avg(extract(epoch FROM(d.delivered_at-o.order_time))/60),2) AS avg_minutes,count(*) FILTER(WHERE d.delivered_at>o.promised_at) AS late_count FROM delivery d JOIN customer_order o USING(order_id) JOIN branch b ON b.branch_id=o.branch_id WHERE d.delivered_at IS NOT NULL GROUP BY b.branch_code ORDER BY 1;
-- Q16: review summary
SELECT b.branch_code,count(r.review_id) AS reviews,round(avg(r.rating),2) AS avg_rating FROM branch b LEFT JOIN customer_order o USING(branch_id) LEFT JOIN review r USING(order_id) GROUP BY b.branch_code ORDER BY 1;
-- Q17: stock ledger reconciliation
SELECT s.branch_id,s.ingredient_id,s.on_hand,coalesce(sum(m.quantity_change),0) AS ledger_total FROM branch_stock s LEFT JOIN stock_movement m USING(branch_id,ingredient_id) GROUP BY s.branch_id,s.ingredient_id HAVING s.on_hand<>coalesce(sum(m.quantity_change),0);
-- Q18: employee hierarchy (recursive CTE)
WITH RECURSIVE hierarchy AS (SELECT employee_id,manager_id,full_name,0 AS depth,ARRAY[employee_id] AS path FROM employee WHERE manager_id IS NULL UNION ALL SELECT e.employee_id,e.manager_id,e.full_name,h.depth+1,h.path||e.employee_id FROM employee e JOIN hierarchy h ON e.manager_id=h.employee_id WHERE NOT e.employee_id=ANY(h.path)) SELECT employee_id,manager_id,repeat('  ',depth)||full_name AS hierarchy FROM hierarchy ORDER BY path;
-- Q19: sales rank by branch (window function)
WITH totals AS (SELECT b.branch_code,sum(o.total_amount) AS sales FROM branch b JOIN customer_order o USING(branch_id) WHERE o.status='DELIVERED' GROUP BY b.branch_code) SELECT *,dense_rank() OVER(ORDER BY sales DESC) AS sales_rank FROM totals ORDER BY sales_rank,branch_code;
-- Q20: compare current and historical prices
SELECT m.item_name,m.current_price,min(l.unit_price_charged) AS min_charged,max(l.unit_price_charged) AS max_charged FROM menu_item m JOIN order_line l USING(menu_item_id) GROUP BY m.menu_item_id ORDER BY 1;
