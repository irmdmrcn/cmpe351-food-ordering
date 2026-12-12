BEGIN;
SET LOCAL search_path = food, pg_temp;

DO $$
DECLARE
    oid integer;
    total numeric;
    mid integer;
BEGIN
    SELECT order_id, total_amount
    INTO STRICT oid, total
    FROM customer_order
    ORDER BY order_id
    LIMIT 1;

    BEGIN
        INSERT INTO payment
        (order_id, amount, payment_method,
         payment_type, paid_at)
        VALUES (oid, total + 100, 'CARD',
                'PAYMENT', now());

        RAISE EXCEPTION 'Overpayment accepted'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE '%payment exceeds total%'
        THEN RAISE;
        END IF;
        RAISE NOTICE 'PASS: overpayment rejected';
    END;

    BEGIN
        INSERT INTO payment
        (order_id, amount, payment_method,
         payment_type, paid_at)
        VALUES (oid, total + 100, 'CARD',
                'REFUND', now());

        RAISE EXCEPTION 'Excess refund accepted'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM NOT LIKE '%refund exceeds paid amount%'
        THEN RAISE;
        END IF;
        RAISE NOTICE 'PASS: excess refund rejected';
    END;

    SELECT movement_id INTO STRICT mid
    FROM stock_movement
    ORDER BY movement_id
    LIMIT 1;

    BEGIN
        UPDATE stock_movement
        SET quantity_change = quantity_change + 1
        WHERE movement_id = mid;

        RAISE EXCEPTION 'Stock history modified'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Stock movement records are immutable'
        THEN RAISE;
        END IF;
        RAISE NOTICE 'PASS: stock history update rejected';
    END;

    BEGIN
        DELETE FROM stock_movement
        WHERE movement_id = mid;

        RAISE EXCEPTION 'Stock history deleted'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <> 'Stock movement records are immutable'
        THEN RAISE;
        END IF;
        RAISE NOTICE 'PASS: stock history delete rejected';
    END;
END $$;
ROLLBACK;

BEGIN;
SET LOCAL search_path = food, pg_temp;

DO $$
DECLARE
    oid integer;
    lno integer;
BEGIN
    SELECT o.order_id, l.line_no
    INTO STRICT oid, lno
    FROM customer_order o
    JOIN order_line l USING (order_id)
    WHERE o.status = 'DELIVERED'
    ORDER BY o.order_id, l.line_no
    LIMIT 1;

    BEGIN
        UPDATE customer_order
        SET delivery_fee_charged =
            delivery_fee_charged + 10
        WHERE order_id = oid;

        RAISE EXCEPTION 'Historical fee modified'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <>
            'Historical delivery fee cannot be changed'
        THEN RAISE;
        END IF;

        RAISE NOTICE 'PASS: historical delivery fee protected';
    END;

    BEGIN
        DELETE FROM order_line
        WHERE order_id = oid
        AND line_no = lno;

        RAISE EXCEPTION 'Historical line deleted'
        USING ERRCODE = 'XX000';

    EXCEPTION WHEN raise_exception THEN
        IF SQLERRM <>
            'Only CART order lines can be deleted'
        THEN RAISE;
        END IF;

        RAISE NOTICE 'PASS: historical order line protected';
    END;
END $$;
ROLLBACK;

BEGIN;
SET LOCAL search_path = food, pg_temp;

DO $$
DECLARE
    oid integer;
    expected_subtotal numeric;
BEGIN
    SELECT order_id INTO STRICT oid
    FROM customer_order o
    WHERE status = 'CART'
    AND NOT EXISTS (
        SELECT 1 FROM order_line l
        WHERE l.order_id = o.order_id
    )
    ORDER BY order_id
    LIMIT 1;

    INSERT INTO order_line
        (order_id, line_no, menu_item_id, quantity)
    VALUES (oid, 1, 1, 2);

    SELECT COALESCE(SUM(quantity * unit_price_charged), 0)
    INTO expected_subtotal
    FROM order_line
    WHERE order_id = oid;

    IF (SELECT subtotal FROM customer_order
        WHERE order_id = oid)
        IS DISTINCT FROM expected_subtotal THEN
        RAISE EXCEPTION 'Subtotal insert mismatch';
    END IF;

    RAISE NOTICE 'PASS: CART subtotal after insert';

    DELETE FROM order_line
    WHERE order_id = oid AND line_no = 1;

    IF (SELECT subtotal FROM customer_order
        WHERE order_id = oid) IS DISTINCT FROM 0::numeric THEN
        RAISE EXCEPTION 'Subtotal delete mismatch';
    END IF;

    RAISE NOTICE 'PASS: CART subtotal after delete';

    INSERT INTO order_line
        (order_id, line_no, menu_item_id, quantity)
    VALUES (oid, 1, 1, 1);

    DELETE FROM customer_order
    WHERE order_id = oid;

    IF EXISTS (
        SELECT 1 FROM order_line
        WHERE order_id = oid
    ) THEN
        RAISE EXCEPTION 'Cascade delete failed';
    END IF;

    RAISE NOTICE 'PASS: CART cascade delete';
END $$;
ROLLBACK;
