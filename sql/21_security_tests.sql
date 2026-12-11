BEGIN;
-- her rol için bir izinli ve bir yasak işlem gerçek yetkiyle deneniyor
SET ROLE order_clerk;
SELECT count(*) FROM food.v_customer_directory;
DO $$ BEGIN
 BEGIN PERFORM email FROM food.customer; RAISE EXCEPTION 'order_clerk read private email';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: order_clerk denied private email'; END;
 IF NOT has_function_privilege(current_user,'food.place_order(integer)','EXECUTE') THEN RAISE EXCEPTION 'place_order grant missing'; END IF;
END $$;
RESET ROLE;
SET ROLE kitchen_clerk;
SELECT count(*) FROM food.prep_batch;
DO $$ BEGIN
 BEGIN UPDATE food.branch_stock SET on_hand=on_hand WHERE false; RAISE EXCEPTION 'kitchen_clerk updated stock';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: kitchen_clerk denied stock update'; END;
END $$;
RESET ROLE;
SET ROLE dispatcher;
SELECT count(*) FROM food.v_courier_workload;
DO $$ BEGIN
 BEGIN DELETE FROM food.delivery WHERE false; RAISE EXCEPTION 'dispatcher deleted delivery';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: dispatcher denied delivery delete'; END;
END $$;
RESET ROLE;
SET ROLE purchasing_officer;
SELECT count(*) FROM food.purchase_order;
DO $$ BEGIN
 BEGIN INSERT INTO food.stock_reservation DEFAULT VALUES; RAISE EXCEPTION 'purchasing_officer inserted reservation';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: purchasing_officer denied reservation insert'; END;
END $$;
RESET ROLE;
SET ROLE support_agent;
SELECT count(email),count(phone) FROM food.customer;
DO $$ BEGIN
 BEGIN UPDATE food.wallet SET current_balance=0 WHERE false; RAISE EXCEPTION 'support_agent updated wallet';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: support_agent denied wallet update'; END;
END $$;
RESET ROLE;
SET ROLE auditor;
SELECT count(*) FROM food.audit_log;
DO $$ BEGIN
 BEGIN UPDATE food.menu_item SET current_price=0 WHERE false; RAISE EXCEPTION 'auditor changed price';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: auditor denied price update'; END;
 BEGIN PERFORM phone FROM food.customer; RAISE EXCEPTION 'auditor read private phone';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: auditor denied private phone'; END;
END $$;
RESET ROLE;
SET ROLE food_admin;
SELECT count(email),count(phone) FROM food.customer;
DO $$ BEGIN
 BEGIN UPDATE food.stock_reservation SET reserved_quantity=1 WHERE false; RAISE EXCEPTION 'food_admin updated reservation directly';
 EXCEPTION WHEN insufficient_privilege THEN RAISE NOTICE 'PASS: food_admin denied direct reservation update'; END;
END $$;
RESET ROLE;
ROLLBACK;
