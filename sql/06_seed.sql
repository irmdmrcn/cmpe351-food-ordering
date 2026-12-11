BEGIN;
SET search_path TO food, public;
INSERT INTO branch(branch_code,branch_name,city,district,current_delivery_fee) VALUES ('KDK','Kadıköy','Istanbul','Kadıköy',30),('BSK','Beşiktaş','Istanbul','Beşiktaş',35),('CNK','Çankaya','Ankara','Çankaya',25),('ALS','Alsancak','Izmir','Konak',30);
INSERT INTO customer(full_name,email,phone) SELECT (ARRAY['Ayşe','Mehmet','Elif','Can','Zeynep','Deniz','Ece','Burak','Selin','Mert','Derya','Emre'])[(g-1)%12+1]||' '||(ARRAY['Yılmaz','Kaya','Demir','Şahin','Çelik','Arslan','Aydın','Koç','Öztürk','Doğan'])[(g-1)/12+1],'customer'||g||'@example.test','0500000'||lpad(g::text,4,'0') FROM generate_series(1,120) g;
INSERT INTO customer_address(customer_id,city,district,street_address) SELECT c.customer_id,b.city,b.district,'Atatürk Caddesi No: '||c.customer_id FROM customer c JOIN branch b ON b.branch_id=(c.customer_id-1)%4+1;
INSERT INTO customer_address(customer_id,city,district,street_address) SELECT customer_id,CASE WHEN customer_id>100 THEN (ARRAY['Bursa','Antalya','Konya','Adana','Eskişehir'])[(customer_id-101)%5+1] ELSE city END,CASE WHEN customer_id>100 THEN 'Merkez' ELSE district END,'Cumhuriyet Sokak No: '||customer_id FROM customer_address WHERE customer_id<=40 OR customer_id>100;
INSERT INTO employee(branch_id,full_name,monthly_wage,employee_type) SELECT b.branch_id,(ARRAY['Ahmet Kaya','Sibel Demir','Murat Çelik','Esra Aydın'])[b.branch_id],45000,'MANAGER' FROM branch b ORDER BY branch_id;
INSERT INTO employee(branch_id,manager_id,full_name,monthly_wage,employee_type) SELECT b.branch_id,b.branch_id,(ARRAY['Kerem','Onur','Barış'])[g]||' '||(ARRAY['Kara','Akın','Güneş','Yıldız'])[b.branch_id],30000,'COURIER' FROM branch b CROSS JOIN generate_series(1,3) g ORDER BY b.branch_id,g;
INSERT INTO employee(branch_id,manager_id,full_name,monthly_wage,employee_type) SELECT b.branch_id,b.branch_id,(ARRAY['Fatma','Cem'])[g]||' '||(ARRAY['Polat','Kurt','Aslan','Ekin'])[b.branch_id],32000,'COOK' FROM branch b CROSS JOIN generate_series(1,2) g ORDER BY b.branch_id,g;
INSERT INTO employee(branch_id,manager_id,full_name,monthly_wage,employee_type) SELECT b.branch_id,b.branch_id,(ARRAY['Ali','Seda','Eren','Pınar'])[g]||' '||(ARRAY['Toprak','Tekin','Uçar','Keskin'])[b.branch_id],31000,(ARRAY['CLERK','DISPATCHER','PURCHASING','SUPPORT'])[g] FROM branch b CROSS JOIN generate_series(1,4) g;
INSERT INTO courier SELECT employee_id,'Motorcycle','TEST-'||employee_id FROM employee WHERE employee_type='COURIER';
INSERT INTO cook SELECT employee_id,'Station '||employee_id FROM employee WHERE employee_type='COOK';
INSERT INTO category(category_name) VALUES ('Main'),('Sides'),('Drinks'),('Desserts'),('Soups'),('Bakery');
INSERT INTO ingredient(ingredient_name,measurement_unit,is_prepared) VALUES ('Flour','kg',false),('Beef','kg',false),('Chicken','kg',false),('Tomato','kg',false),('Onion','kg',false),('Rice','kg',false),('Oil','l',false),('Yogurt','kg',false),('Water','l',false),('Sugar','kg',false),('Tea','kg',false),('Salt','kg',false),('Bread','piece',false),('Lettuce','kg',false),('Cheese','kg',false),('Potato','kg',false),('Lentil','kg',false),('Spice','kg',false),('Dough','kg',true),('Meat mixture','kg',true);
INSERT INTO ingredient(ingredient_name,measurement_unit,is_prepared) VALUES ('Mozzarella','kg',false),('Butter','kg',false),('Egg','piece',false),('Milk','l',false),('Cucumber','kg',false),('Parsley','kg',false),('Mint','kg',false),('Lemon','kg',false),('Garlic','kg',false),('Pepper','kg',false),('Chickpea','kg',false),('Beans','kg',false),('Bulgur','kg',false),('Pasta','kg',false),('Mushroom','kg',false),('Spinach','kg',false),('Eggplant','kg',false),('Zucchini','kg',false),('Carrot','kg',false),('Cabbage','kg',false),('Olive','kg',false),('Walnut','kg',false),('Hazelnut','kg',false),('Cocoa','kg',false),('Honey','kg',false),('Tahini','kg',false),('Sesame','kg',false),('Yeast','kg',false),('Cumin','kg',false),('Paprika','kg',false),('Black pepper','kg',false),('Oregano','kg',false),('Vinegar','l',false),('Pomegranate molasses','kg',false),('Cream','l',false),('Corn','kg',false),('Tomato sauce','kg',true),('Hummus','kg',true),('Soup base','kg',true),('Olive oil','l',false);
INSERT INTO menu_item(category_id,item_name,current_price) VALUES (1,'Lahmacun',110),(1,'Chicken wrap',150),(1,'Meatballs',210),(1,'Rice bowl',120),(1,'Lentil soup',75),(1,'Pide',165),(1,'Chicken plate',190),(1,'Beef wrap',185),(2,'Fries',65),(2,'Salad',70),(2,'Rice',55),(2,'Bread',15),(3,'Ayran',30),(3,'Tea',25),(3,'Water',15),(4,'Rice pudding',85),(4,'Sweet pastry',95),(1,'Cheese pide',150),(2,'Yogurt',45),(1,'Vegetable wrap',115);
INSERT INTO menu_item(category_id,item_name,current_price) VALUES (5,'Tomato soup',85),(5,'Chicken soup',105),(6,'Sesame bread',45),(6,'Cheese pastry',80),(2,'Hummus',95),(1,'Mushroom pide',175),(1,'Spinach pide',160),(4,'Chocolate pudding',90),(3,'Mint lemonade',55),(1,'Grilled eggplant',145);
INSERT INTO recipe_line VALUES (1,19,.15),(1,20,.10),(2,3,.15),(2,13,1),(3,20,.20),(3,12,.005),(4,6,.15),(4,7,.02),(5,17,.1),(5,9,.25),(6,19,.2),(6,20,.12),(7,3,.25),(7,6,.1),(8,2,.15),(8,13,1),(9,16,.2),(9,7,.03),(10,14,.1),(10,4,.1),(11,6,.15),(11,7,.01),(12,13,1),(13,8,.15),(13,9,.1),(14,11,.01),(14,9,.2),(15,9,.5),(16,6,.08),(16,10,.03),(17,19,.1),(17,10,.05),(18,19,.2),(18,15,.1),(19,8,.2),(20,13,1),(20,14,.15);
INSERT INTO recipe_line VALUES (21,57,.2),(21,59,.1),(22,59,.2),(22,3,.1),(23,1,.15),(23,47,.02),(24,19,.15),(24,15,.08),(25,58,.2),(26,19,.2),(26,35,.12),(27,19,.2),(27,36,.12),(28,24,.2),(28,44,.03),(29,28,.08),(29,27,.01),(29,9,.3),(30,37,.25),(30,60,.02);
INSERT INTO prep_recipe VALUES (19,1),(20,1),(57,1),(58,1),(59,1);
INSERT INTO prep_recipe_line VALUES (19,1,.7),(19,9,.3),(20,2,.8),(20,5,.15),(20,18,.05);
INSERT INTO prep_recipe_line VALUES (57,4,.8),(57,5,.1),(57,60,.1),(58,31,.8),(58,46,.2),(59,3,.2),(59,9,.8);
INSERT INTO supplier(supplier_name,contact_email) SELECT (ARRAY['Marmara Gıda','Ege Tarım','Anadolu Bakliyat','Başkent Süt','Kuzey Un','Güney Sebze','Bereket Et','Doğa Market','Akdeniz Yağ','Trakya Çiftlik','Has Baharat','Güneş Tedarik'])[g],'supplier'||g||'@example.test' FROM generate_series(1,12) g;
INSERT INTO supplier_offer SELECT (ingredient_id-1)%12+1,ingredient_id,10+ingredient_id*2,1+ingredient_id%4,true FROM ingredient;
INSERT INTO supplier_offer SELECT ingredient_id%12+1,ingredient_id,12+ingredient_id*2,2+ingredient_id%4,false FROM ingredient;
INSERT INTO supplier_offer SELECT (ingredient_id+offset_no-1)%12+1,ingredient_id,14+ingredient_id*2+offset_no,3+offset_no,false FROM ingredient CROSS JOIN generate_series(2,4) offset_no;
INSERT INTO branch_stock SELECT b.branch_id,i.ingredient_id,1000,0,CASE WHEN i.ingredient_id%7=0 THEN 1100 ELSE 10 END FROM branch b CROSS JOIN ingredient i;
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type) SELECT branch_id,ingredient_id,on_hand,'2026-01-01 00:00+03','OPENING' FROM branch_stock;
INSERT INTO purchase_order(supplier_id,branch_id,created_at,status) SELECT g%12+1,(g-1)%4+1,'2026-01-02 09:00+03'::timestamptz+g*interval '1 day',CASE WHEN g%2=0 THEN 'RECEIVED' ELSE 'PARTIAL' END FROM generate_series(1,100) g;
INSERT INTO purchase_order_line SELECT p.purchase_order_id,1,o.ingredient_id,20,o.unit_price FROM purchase_order p CROSS JOIN LATERAL (SELECT ingredient_id,unit_price FROM supplier_offer WHERE supplier_id=p.supplier_id ORDER BY ingredient_id LIMIT 1) o;
INSERT INTO purchase_receipt(purchase_order_id,line_no,received_at,received_quantity) SELECT purchase_order_id,1,created_at+interval '1 day',8 FROM purchase_order;
INSERT INTO purchase_receipt(purchase_order_id,line_no,received_at,received_quantity) SELECT purchase_order_id,1,created_at+interval '2 days',12 FROM purchase_order WHERE status='RECEIVED';
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type) SELECT p.branch_id,l.ingredient_id,r.received_quantity,r.received_at,'PURCHASE' FROM purchase_receipt r JOIN purchase_order p USING(purchase_order_id) JOIN purchase_order_line l USING(purchase_order_id,line_no);
INSERT INTO campaign(campaign_code,valid_from,valid_until,max_uses,minimum_subtotal,discount_percent) VALUES ('WELCOME','2026-11-01 00:00+03','2026-12-31 23:59+03',100,100,10),('WINTER','2026-12-01 00:00+03','2026-12-31 23:59+03',50,150,15);
-- use deterministic sample dates and explicit order state distribution
INSERT INTO campaign(campaign_code,valid_from,valid_until,max_uses,minimum_subtotal,discount_percent) SELECT 'SEASON'||g,'2026-01-01 00:00+03','2026-12-31 23:59+03',90,100,5+g FROM generate_series(1,4) g;
INSERT INTO customer_order(customer_id,address_id,branch_id,city,campaign_id,order_time,promised_at,status,delivery_fee_charged,subtotal,discount)
SELECT c.customer_id,a.address_id,b.branch_id,b.city,NULL,'2026-01-02 12:00+03'::timestamptz+g*interval '20 hours','2026-01-02 12:45+03'::timestamptz+g*interval '20 hours',CASE WHEN g<=400 THEN 'DELIVERED' WHEN g<=404 THEN 'CANCELLED' WHEN g<=408 THEN 'CART' WHEN g<=412 THEN 'PLACED' WHEN g<=416 THEN 'PREPARING' ELSE 'ON_THE_WAY' END,b.current_delivery_fee,0,0 FROM generate_series(1,420) g JOIN customer c ON c.customer_id=(g-1)%100+1 JOIN LATERAL (SELECT address_id FROM customer_address WHERE customer_id=c.customer_id ORDER BY address_id LIMIT 1) a ON true JOIN branch b ON b.branch_id=(c.customer_id-1)%4+1;
INSERT INTO order_line SELECT o.order_id,l.n,m.menu_item_id,1+(o.order_id+l.n)%3,m.current_price FROM customer_order o CROSS JOIN generate_series(1,4) l(n) JOIN menu_item m ON m.menu_item_id=(o.order_id*3+l.n-1)%30+1 WHERE o.status<>'CART';
UPDATE customer_order o SET subtotal=s.amount FROM (SELECT order_id,sum(quantity*unit_price_charged) amount FROM order_line GROUP BY order_id) s WHERE o.order_id=s.order_id;
UPDATE customer_order SET campaign_id=3,discount=round(subtotal*.06,2) WHERE order_id%5=0 AND status='DELIVERED' AND subtotal>=100;
INSERT INTO wallet SELECT customer_id,1000 FROM customer;
INSERT INTO wallet_transaction(customer_id,amount_change,transaction_type,transaction_time) SELECT customer_id,500,'TOPUP','2026-01-01 00:00+03' FROM customer;
INSERT INTO wallet_transaction(customer_id,amount_change,transaction_type,transaction_time) SELECT customer_id,500,'TOPUP','2026-01-02 00:00+03' FROM customer;
INSERT INTO payment(order_id,amount,payment_method,payment_type,paid_at) SELECT order_id,total_amount,CASE WHEN order_id%2=0 THEN 'CARD' ELSE 'CASH' END,'PAYMENT',order_time FROM customer_order WHERE status IN ('DELIVERED','ON_THE_WAY');
INSERT INTO payment(order_id,amount,payment_method,payment_type,paid_at) SELECT order_id,20,'CARD','REFUND',order_time+interval '1 day' FROM customer_order WHERE status='DELIVERED' AND order_id%10=0;
-- her teslimat icin ilgili kuryenin vardiyasini olusturuyoruz
WITH assigned AS (
    SELECT o.*, c.employee_id
    FROM customer_order o
    CROSS JOIN LATERAL (
        SELECT c.employee_id FROM courier c JOIN employee e USING(employee_id)
        WHERE e.branch_id=o.branch_id ORDER BY c.employee_id
        OFFSET ((o.order_id-1)/4)%3 LIMIT 1
    ) c
    WHERE o.status IN ('DELIVERED','ON_THE_WAY')
)
INSERT INTO courier_shift(employee_id,branch_id,shift_start,shift_end)
SELECT employee_id,branch_id,order_time-interval '1 hour',
       CASE WHEN status='DELIVERED' THEN order_time+interval '7 hours' END
FROM assigned;
INSERT INTO delivery(order_id,branch_id,courier_id,shift_id,dispatched_at,delivered_at)
SELECT o.order_id,o.branch_id,s.employee_id,s.shift_id,
       o.order_time+interval '20 minutes',
       CASE WHEN o.status='DELIVERED' THEN o.order_time+(25+o.order_id%30)*interval '1 minute' END
FROM customer_order o JOIN courier_shift s
  ON s.branch_id=o.branch_id AND s.shift_start=o.order_time-interval '1 hour'
WHERE o.status IN ('DELIVERED','ON_THE_WAY');
INSERT INTO review(order_id,rating,comment) SELECT order_id,1+order_id%5,(ARRAY['Sıcak geldi','Lezzetliydi','Porsiyon güzeldi','Teslimat hızlıydı','Tekrar sipariş veririm'])[1+order_id%5] FROM customer_order WHERE status='DELIVERED' AND order_id%2=0;
INSERT INTO prep_batch(branch_id,prepared_ingredient_id,batch_count,status,completed_at) SELECT b.branch_id,p.prepared_ingredient_id,2,CASE WHEN g=3 THEN 'PLANNED' ELSE 'COMPLETED' END,CASE WHEN g<3 THEN '2026-01-01 08:00+03'::timestamptz+g*interval '1 hour' END FROM branch b CROSS JOIN prep_recipe p CROSS JOIN generate_series(1,3) g;
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type) SELECT b.branch_id,r.source_ingredient_id,-r.quantity_per_batch*b.batch_count,b.completed_at,'PREP_INPUT' FROM prep_batch b JOIN prep_recipe_line r USING(prepared_ingredient_id) WHERE b.status='COMPLETED';
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type) SELECT b.branch_id,b.prepared_ingredient_id,p.batch_yield*b.batch_count,b.completed_at,'PREP_OUTPUT' FROM prep_batch b JOIN prep_recipe p USING(prepared_ingredient_id) WHERE b.status='COMPLETED';
INSERT INTO stock_movement(branch_id,ingredient_id,quantity_change,movement_time,movement_type) SELECT o.branch_id,r.ingredient_id,-sum(l.quantity*r.quantity_per_portion),o.order_time,'CONSUMPTION' FROM customer_order o JOIN order_line l USING(order_id) JOIN recipe_line r USING(menu_item_id) WHERE o.status IN ('PREPARING','ON_THE_WAY','DELIVERED') GROUP BY o.order_id,o.branch_id,r.ingredient_id,o.order_time;
INSERT INTO stock_reservation(order_id,branch_id,ingredient_id,reserved_quantity) SELECT o.order_id,o.branch_id,r.ingredient_id,sum(l.quantity*r.quantity_per_portion) FROM customer_order o JOIN order_line l USING(order_id) JOIN recipe_line r USING(menu_item_id) WHERE o.status='PLACED' GROUP BY o.order_id,o.branch_id,r.ingredient_id;
UPDATE branch_stock s SET on_hand=m.qty FROM (SELECT branch_id,ingredient_id,sum(quantity_change) qty FROM stock_movement GROUP BY branch_id,ingredient_id) m WHERE (s.branch_id,s.ingredient_id)=(m.branch_id,m.ingredient_id);
UPDATE branch_stock s SET reserved=r.qty FROM (SELECT branch_id,ingredient_id,sum(reserved_quantity) qty FROM stock_reservation GROUP BY branch_id,ingredient_id) r WHERE (s.branch_id,s.ingredient_id)=(r.branch_id,r.ingredient_id);
COMMIT;
