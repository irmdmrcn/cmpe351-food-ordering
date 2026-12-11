BEGIN;

SET search_path TO food, public;

-- örnek verilerin birbirleriyle tutarlı olup olmadığına bakıyoruz
DO $$
BEGIN
    IF (SELECT count(*) FROM branch) <> 4 THEN
        RAISE EXCEPTION 'Expected four branches';
    END IF;

    IF EXISTS (
        SELECT 1 FROM branch_stock s
        LEFT JOIN stock_movement m USING(branch_id, ingredient_id)
        GROUP BY s.branch_id, s.ingredient_id
        HAVING s.on_hand <> coalesce(sum(m.quantity_change), 0)
    ) THEN
        RAISE EXCEPTION 'Ledger mismatch';
    END IF;

    IF EXISTS (
        SELECT 1 FROM branch_stock s
        LEFT JOIN stock_reservation r USING(branch_id, ingredient_id)
        GROUP BY s.branch_id, s.ingredient_id
        HAVING s.reserved <> coalesce(sum(r.reserved_quantity), 0)
    ) THEN
        RAISE EXCEPTION 'Reservation mismatch';
    END IF;

    IF EXISTS (
        SELECT 1 FROM customer_order o
        LEFT JOIN order_line l USING(order_id)
        GROUP BY o.order_id
        HAVING o.subtotal <> coalesce(sum(l.quantity * l.unit_price_charged), 0)
    ) THEN
        RAISE EXCEPTION 'Subtotal mismatch';
    END IF;

    IF EXISTS (
        SELECT 1 FROM v_purchase_receipt_status
        WHERE remaining_quantity < 0
    ) THEN
        RAISE EXCEPTION 'Over-receipt';
    END IF;

    IF EXISTS (
        SELECT 1 FROM v_order_payment_status
        WHERE paid > total_amount OR refunded > paid
    ) THEN
        RAISE EXCEPTION 'Payment bounds';
    END IF;

    IF EXISTS (
        SELECT 1 FROM v_courier_workload
        WHERE active_deliveries > 3
    ) THEN
        RAISE EXCEPTION 'Courier capacity';
    END IF;

    RAISE NOTICE 'PASS: seed consistency checks';
END $$;

-- geçersiz değerler girince veritabanı kabul ediyor mu diye deniyoruz
DO $$
DECLARE
    cart_id integer;
    cart_line integer;
BEGIN
    BEGIN
        UPDATE branch_stock
        SET on_hand = -1
        WHERE branch_id = 1 AND ingredient_id = 1;

        RAISE EXCEPTION 'negative stock accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: negative stock rejected';
    END;

    -- sıfır miktar testini yapmak için geçici sepet oluşturuyoruz
-- boş sepetlerden birini seçip test için ürün ekliyoruz
SELECT order_id INTO STRICT cart_id
FROM customer_order
WHERE status = 'CART'
ORDER BY order_id
LIMIT 1;

cart_line := 1;

INSERT INTO order_line (
    order_id,
    line_no,
    menu_item_id,
    quantity
)
VALUES (cart_id, cart_line, 1, 1);

    BEGIN
        UPDATE order_line
        SET quantity = 0
        WHERE order_id = cart_id AND line_no = cart_line;

        RAISE EXCEPTION 'zero quantity accepted';
    EXCEPTION WHEN check_violation THEN
        RAISE NOTICE 'PASS: zero quantity rejected';
    END;

    BEGIN
        DELETE FROM customer WHERE customer_id = 1;

        RAISE EXCEPTION 'referenced customer deleted';
    EXCEPTION WHEN foreign_key_violation THEN
        RAISE NOTICE 'PASS: referenced customer protected';
    END;
END $$;

SELECT 'customer_order' AS table_name, count(*) FROM customer_order
UNION ALL
SELECT 'order_line', count(*) FROM order_line
UNION ALL
SELECT 'branch_stock', count(*) FROM branch_stock
UNION ALL
SELECT 'customer', count(*) FROM customer;

ROLLBACK;