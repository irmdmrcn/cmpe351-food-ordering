BEGIN;
-- roller giriş hesabı değil görev bazlı yetki grupları
DO $$
DECLARE r text;
BEGIN
 FOREACH r IN ARRAY ARRAY['food_admin','order_clerk','kitchen_clerk','dispatcher','purchasing_officer','support_agent','auditor'] LOOP
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname=r) THEN
   EXECUTE format('CREATE ROLE %I NOLOGIN',r);
  END IF;
 END LOOP;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='food_order_demo') THEN CREATE ROLE food_order_demo LOGIN; END IF;
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='food_kitchen_demo') THEN CREATE ROLE food_kitchen_demo LOGIN; END IF;
END $$;
GRANT order_clerk TO food_order_demo;
GRANT kitchen_clerk TO food_kitchen_demo;

REVOKE ALL ON SCHEMA food FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA food FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA food FROM PUBLIC;
REVOKE ALL ON ALL ROUTINES IN SCHEMA food FROM PUBLIC;
GRANT USAGE ON SCHEMA food TO food_admin,order_clerk,kitchen_clerk,dispatcher,purchasing_officer,support_agent,auditor;

-- telefonun sadece son dört rakamı görünüyor eposta hiç görünmüyor
CREATE OR REPLACE VIEW food.v_customer_directory AS
SELECT customer_id,full_name,'***' || right(regexp_replace(phone,'[^0-9]','','g'),4) AS masked_phone FROM food.customer;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA food TO food_admin;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA food TO food_admin;
GRANT EXECUTE ON ALL ROUTINES IN SCHEMA food TO food_admin;
-- normal kullanıcılar stok ve rezervasyon tablolarına doğrudan yazamaz
ALTER PROCEDURE food.place_order(integer) SECURITY DEFINER;
ALTER PROCEDURE food.dispatch_order(integer,integer) SECURITY DEFINER;
ALTER PROCEDURE food.receive_purchase_order_line(integer,numeric) SECURITY DEFINER;
ALTER PROCEDURE food.complete_prep_batch(integer) SECURITY DEFINER;
ALTER PROCEDURE food.place_order(integer) SET search_path TO food, pg_temp;
ALTER PROCEDURE food.dispatch_order(integer,integer) SET search_path TO food, pg_temp;
ALTER PROCEDURE food.receive_purchase_order_line(integer,numeric) SET search_path TO food, pg_temp;
ALTER PROCEDURE food.complete_prep_batch(integer) SET search_path TO food, pg_temp;

GRANT SELECT ON food.branch,food.category,food.menu_item,food.customer_order,food.order_line,food.v_customer_directory,food.v_branch_stock TO order_clerk;
GRANT EXECUTE ON PROCEDURE food.place_order(integer) TO order_clerk;
GRANT SELECT ON food.customer_order,food.order_line,food.menu_item,food.recipe_line,food.ingredient,food.prep_recipe,food.prep_recipe_line,food.prep_batch,food.v_branch_stock TO kitchen_clerk;
GRANT EXECUTE ON PROCEDURE food.complete_prep_batch(integer) TO kitchen_clerk;
GRANT SELECT ON food.customer_order,food.courier,food.courier_shift,food.delivery,food.v_courier_workload TO dispatcher;
GRANT EXECUTE ON PROCEDURE food.dispatch_order(integer,integer) TO dispatcher;
GRANT SELECT ON food.supplier,food.supplier_offer,food.ingredient,food.purchase_order,food.purchase_order_line,food.purchase_receipt,food.v_purchase_receipt_status,food.v_branch_stock TO purchasing_officer;
GRANT EXECUTE ON PROCEDURE food.receive_purchase_order_line(integer,numeric) TO purchasing_officer;
GRANT SELECT ON food.customer,food.customer_address,food.customer_order,food.order_line,food.payment,food.wallet,food.wallet_transaction,food.v_customer_directory,food.v_order_payment_status TO support_agent;
-- denetçi her tabloyu okuyabilir ancak müşteri gizlilik kuralı öncelikli
GRANT SELECT ON ALL TABLES IN SCHEMA food TO auditor;
REVOKE SELECT ON food.customer FROM auditor;
GRANT SELECT (customer_id,full_name) ON food.customer TO auditor;
-- yönetici de stok değişikliklerini iş prosedürleri üzerinden yapmalı
REVOKE INSERT,UPDATE,DELETE,TRUNCATE ON food.branch_stock,food.stock_reservation FROM food_admin;
COMMIT;
