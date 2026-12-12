BEGIN;
SET search_path TO food, public;
CREATE FUNCTION food.test_atomic_failure() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN RAISE EXCEPTION 'Intentional atomic test failure'; END; $$;
CREATE TRIGGER test_atomic_failure BEFORE INSERT ON food.stock_movement FOR EACH ROW EXECUTE FUNCTION food.test_atomic_failure();
DO $$ DECLARE pid integer; before_count bigint; BEGIN
 SELECT l.po_line_id INTO STRICT pid FROM purchase_order_line l JOIN purchase_order p USING(purchase_order_id) WHERE p.status='PARTIAL' ORDER BY l.po_line_id LIMIT 1;
 SELECT count(*) INTO before_count FROM purchase_receipt;
 BEGIN CALL food.receive_purchase_order_line(pid,1); RAISE EXCEPTION 'Atomic test failed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Intentional atomic test failure' THEN RAISE; END IF; END;
 IF (SELECT count(*) FROM purchase_receipt) <> before_count THEN RAISE EXCEPTION 'Partial change detected'; END IF;
 RAISE NOTICE 'PASS: purchase receipt atomic rollback'; END; $$;
ROLLBACK;
BEGIN;
SET search_path TO food, public;
CREATE TEMP SEQUENCE atomic_test_counter START 1;
CREATE FUNCTION food.test_prep_failure() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF nextval('pg_temp.atomic_test_counter')=2 THEN RAISE EXCEPTION 'Intentional prep failure'; END IF; RETURN NEW; END; $$;
CREATE TRIGGER test_prep_failure BEFORE INSERT ON food.stock_movement FOR EACH ROW EXECUTE FUNCTION food.test_prep_failure();
DO $$ DECLARE batch integer; before_count bigint; before_stock jsonb; BEGIN
 SELECT prep_batch_id INTO STRICT batch FROM prep_batch WHERE status='PLANNED' ORDER BY prep_batch_id LIMIT 1;
 SELECT count(*) INTO before_count FROM stock_movement;
 SELECT jsonb_agg(to_jsonb(s) ORDER BY branch_id,ingredient_id) INTO before_stock FROM branch_stock s;
 BEGIN CALL food.complete_prep_batch(batch); RAISE EXCEPTION 'Atomic test failed'; EXCEPTION WHEN raise_exception THEN IF SQLERRM <> 'Intentional prep failure' THEN RAISE; END IF; END;
 IF (SELECT count(*) FROM stock_movement) <> before_count THEN RAISE EXCEPTION 'Partial movement detected'; END IF;
 IF (SELECT jsonb_agg(to_jsonb(s) ORDER BY branch_id,ingredient_id) FROM branch_stock s) IS DISTINCT FROM before_stock THEN RAISE EXCEPTION 'Stock changed after failure'; END IF;
 IF (SELECT status FROM prep_batch WHERE prep_batch_id=batch) <> 'PLANNED' THEN RAISE EXCEPTION 'Batch status changed'; END IF;
 RAISE NOTICE 'PASS: prep batch atomic rollback'; END; $$;
ROLLBACK;
