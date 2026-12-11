BEGIN;
SET LOCAL search_path=food,pg_temp;
DO $$
DECLARE oid integer; bid integer; pid integer; batch integer; oldstock numeric; actual numeric; ing integer; before_audit bigint; expected numeric;
BEGIN
 SELECT order_id INTO STRICT oid FROM customer_order WHERE status='CART' ORDER BY order_id LIMIT 1;
 INSERT INTO order_line(order_id,line_no,menu_item_id,quantity) VALUES(oid,1,1,1);
 SELECT current_price INTO expected FROM menu_item WHERE menu_item_id=1;
 IF (SELECT unit_price_charged FROM order_line WHERE order_id=oid AND line_no=1) IS DISTINCT FROM expected THEN RAISE EXCEPTION 'Price trigger failed'; END IF;
 IF (SELECT total_amount FROM customer_order WHERE order_id=oid) IS DISTINCT FROM order_total(oid) THEN RAISE EXCEPTION 'Total mismatch'; END IF;
 CALL place_order(oid);
 IF (SELECT status FROM customer_order WHERE order_id=oid)<>'PLACED' OR NOT EXISTS(SELECT 1 FROM stock_reservation WHERE order_id=oid) THEN RAISE EXCEPTION 'Placement failed'; END IF;
 UPDATE customer_order SET status='CANCELLED' WHERE order_id=oid;
 IF EXISTS(SELECT 1 FROM stock_reservation WHERE order_id=oid) THEN RAISE EXCEPTION 'Cancellation failed'; END IF;
 RAISE NOTICE 'PASS: price, total, place_order and cancellation';
 BEGIN
 UPDATE customer_order SET status='DELIVERED' WHERE order_id=oid;
 RAISE EXCEPTION 'Invalid transition accepted' USING ERRCODE='XX000';
 EXCEPTION WHEN raise_exception THEN RAISE NOTICE 'PASS: invalid transition rejected'; END;
 SELECT l.po_line_id,p.branch_id,l.ingredient_id INTO STRICT pid,bid,ing FROM purchase_order_line l JOIN purchase_order p USING(purchase_order_id) WHERE p.status='PARTIAL' ORDER BY l.po_line_id LIMIT 1;
 SELECT on_hand INTO oldstock FROM branch_stock WHERE branch_id=bid AND ingredient_id=ing;
 CALL receive_purchase_order_line(pid,1);
 SELECT on_hand INTO actual FROM branch_stock WHERE branch_id=bid AND ingredient_id=ing;
 IF actual<>oldstock+1 THEN RAISE EXCEPTION 'Receipt stock trigger failed'; END IF;
 RAISE NOTICE 'PASS: purchase receipt and stock movement';
 SELECT prep_batch_id INTO STRICT batch FROM prep_batch WHERE status='PLANNED' ORDER BY prep_batch_id LIMIT 1;
 CALL complete_prep_batch(batch);
 IF (SELECT status FROM prep_batch WHERE prep_batch_id=batch)<>'COMPLETED' THEN RAISE EXCEPTION 'Prep failed'; END IF;
 RAISE NOTICE 'PASS: complete_prep_batch';
 SELECT count(*) INTO before_audit FROM audit_log;
 UPDATE menu_item SET current_price=current_price+1 WHERE menu_item_id=1;
 UPDATE employee SET monthly_wage=monthly_wage+1 WHERE employee_id=1;
 IF (SELECT count(*) FROM audit_log)<>before_audit+2 THEN RAISE EXCEPTION 'Audit failed'; END IF;
 RAISE NOTICE 'PASS: audit triggers';
 IF EXISTS(SELECT 1 FROM branch_stock s LEFT JOIN stock_movement m USING(branch_id,ingredient_id) GROUP BY s.branch_id,s.ingredient_id HAVING s.on_hand<>coalesce(sum(m.quantity_change),0)) THEN RAISE EXCEPTION 'Ledger mismatch'; END IF;
 RAISE NOTICE 'PASS: stock ledger consistency';
END $$;
ROLLBACK;
