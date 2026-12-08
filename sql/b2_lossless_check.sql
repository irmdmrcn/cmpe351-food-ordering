BEGIN;

-- Two districts in the same branch have different delivery fees.
CREATE TEMP TABLE legacy_orders AS
SELECT *
FROM (VALUES
    (101, TIMESTAMP '2026-03-12 12:00', 'KDK', 'Kadıköy', 21, 'Deniz Kaya',
     '0216 555 10 10, 0532 555 20 20', 'Moda', 35.00, 7, 'Ece Demir',
     'PIDE', 'Kaşarlı Pide', 210.00, 195.00, 2),
    (101, TIMESTAMP '2026-03-12 12:00', 'KDK', 'Kadıköy', 21, 'Deniz Kaya',
     '0216 555 10 10, 0532 555 20 20', 'Moda', 35.00, 7, 'Ece Demir',
     'SOUP', 'Mercimek Çorbası', 90.00, 90.00, 1),
    (102, TIMESTAMP '2026-03-12 13:00', 'KDK', 'Kadıköy', 21, 'Deniz Kaya',
     '0216 555 10 10, 0532 555 20 20', 'Fenerbahçe', 45.00, 7, 'Ece Demir',
     'PIDE', 'Kaşarlı Pide', 210.00, 210.00, 1)
) AS sample (
    order_no, order_time, branch_code, branch_name, customer_no,
    customer_name, customer_phones, delivery_district, delivery_fee,
    courier_id, courier_name, item_code, item_name, menu_price,
    unit_price, quantity
);

CREATE TEMP VIEW legacy_orders_atomic AS
SELECT order_no, order_time, branch_code, branch_name, customer_no,
       customer_name, delivery_district, delivery_fee, courier_id,
       courier_name, item_code, item_name, menu_price, unit_price, quantity
FROM legacy_orders;

CREATE TEMP VIEW orders AS
SELECT DISTINCT order_no, order_time, branch_code, customer_no,
                delivery_district, courier_id
FROM legacy_orders;

CREATE TEMP VIEW branches AS
SELECT DISTINCT branch_code, branch_name FROM legacy_orders;

CREATE TEMP VIEW customers AS
SELECT DISTINCT customer_no, customer_name FROM legacy_orders;

CREATE TEMP VIEW couriers AS
SELECT DISTINCT courier_id, courier_name FROM legacy_orders;

CREATE TEMP VIEW delivery_fees AS
SELECT DISTINCT branch_code, delivery_district, delivery_fee
FROM legacy_orders;

CREATE TEMP VIEW items AS
SELECT DISTINCT item_code, item_name, menu_price FROM legacy_orders;

CREATE TEMP VIEW order_lines AS
SELECT order_no, item_code, unit_price, quantity FROM legacy_orders;

CREATE TEMP VIEW customer_phone AS
SELECT DISTINCT l.customer_no, trim(p.phone) AS phone
FROM legacy_orders AS l
CROSS JOIN LATERAL string_to_table(l.customer_phones, ',') AS p(phone);

CREATE TEMP VIEW orders_with_items AS
SELECT o.order_no, o.order_time, o.branch_code, b.branch_name,
       o.customer_no, c.customer_name, o.delivery_district,
       o.courier_id, cr.courier_name, l.item_code, i.item_name,
       i.menu_price, l.unit_price, l.quantity
FROM orders AS o
JOIN order_lines AS l USING (order_no)
JOIN branches AS b USING (branch_code)
JOIN customers AS c USING (customer_no)
JOIN couriers AS cr USING (courier_id)
JOIN items AS i USING (item_code);

DO $$
DECLARE
    differences integer;
BEGIN
    WITH reconstructed AS (
        SELECT o.order_no, o.order_time, o.branch_code, o.branch_name,
               o.customer_no, o.customer_name, o.delivery_district,
               f.delivery_fee, o.courier_id, o.courier_name, o.item_code,
               o.item_name, o.menu_price, o.unit_price, o.quantity
        FROM orders_with_items AS o
        JOIN delivery_fees AS f USING (branch_code, delivery_district)
    )
    SELECT count(*) INTO differences
    FROM (
        (SELECT * FROM legacy_orders_atomic EXCEPT ALL SELECT * FROM reconstructed)
        UNION ALL
        (SELECT * FROM reconstructed EXCEPT ALL SELECT * FROM legacy_orders_atomic)
    ) AS diff;

    IF differences <> 0 THEN
        RAISE EXCEPTION 'B2 reconstruction failed: % differing rows', differences;
    END IF;
    RAISE NOTICE 'PASS: B2 reconstruction has zero differing rows';

    WITH expected(customer_no, phone) AS (
        VALUES (21, '0216 555 10 10'), (21, '0532 555 20 20')
    )
    SELECT count(*) INTO differences
    FROM (
        (SELECT * FROM expected EXCEPT ALL SELECT * FROM customer_phone)
        UNION ALL
        (SELECT * FROM customer_phone EXCEPT ALL SELECT * FROM expected)
    ) AS diff;

    IF differences <> 0 THEN
        RAISE EXCEPTION 'B2 phone split failed: % differing rows', differences;
    END IF;
    RAISE NOTICE 'PASS: B2 phone split preserves both numbers';

    -- Omitting the district pairs each line with the other district's fee.
    SELECT count(*) INTO differences
    FROM (
        SELECT o.order_no, o.item_code, f.delivery_fee
        FROM orders_with_items AS o
        JOIN delivery_fees AS f USING (branch_code)
        EXCEPT ALL
        SELECT order_no, item_code, delivery_fee FROM legacy_orders_atomic
    ) AS extra;

    IF differences <> 3 THEN
        RAISE EXCEPTION 'Expected 3 extra rows, got %', differences;
    END IF;
    RAISE NOTICE 'PASS: joining only by branch produces 3 extra rows';
END
$$;

ROLLBACK;