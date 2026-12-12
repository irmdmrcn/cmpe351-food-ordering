BEGIN;
SET LOCAL search_path = food, pg_temp;

CREATE OR REPLACE FUNCTION food.guard_payment()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = food, pg_temp
AS $$
DECLARE
    v_total numeric;
    v_paid numeric;
    v_refunded numeric;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION 'Payment records are immutable';
    END IF;

    SELECT total_amount INTO STRICT v_total
    FROM customer_order
    WHERE order_id = NEW.order_id
    FOR UPDATE;

    SELECT
        COALESCE(SUM(amount) FILTER (
            WHERE payment_type = 'PAYMENT'), 0),
        COALESCE(SUM(amount) FILTER (
            WHERE payment_type = 'REFUND'), 0)
    INTO v_paid, v_refunded
    FROM payment
    WHERE order_id = NEW.order_id;

    IF NEW.payment_type = 'PAYMENT'
       AND v_paid + NEW.amount > v_total THEN
        RAISE EXCEPTION
        'Order %: payment exceeds total',
        NEW.order_id;
    END IF;

    IF NEW.payment_type = 'REFUND'
       AND v_refunded + NEW.amount > v_paid THEN
        RAISE EXCEPTION
        'Order %: refund exceeds paid amount',
        NEW.order_id;
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER payment_integrity_guard
BEFORE INSERT OR UPDATE OR DELETE ON food.payment
FOR EACH ROW
EXECUTE FUNCTION food.guard_payment();

CREATE OR REPLACE FUNCTION food.guard_stock_history()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION 'Stock movement records are immutable';
END;
$$;

CREATE TRIGGER stock_history_guard
BEFORE UPDATE OR DELETE ON food.stock_movement
FOR EACH ROW
EXECUTE FUNCTION food.guard_stock_history();

REVOKE ALL ON FUNCTION food.guard_payment() FROM PUBLIC;
REVOKE ALL ON FUNCTION food.guard_stock_history() FROM PUBLIC;

COMMIT;

BEGIN;

CREATE OR REPLACE FUNCTION food.guard_order_history()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = food, pg_temp
AS $$
BEGIN
    IF OLD.status <> 'CART'
       AND NEW.delivery_fee_charged
           IS DISTINCT FROM OLD.delivery_fee_charged THEN
        RAISE EXCEPTION
        'Historical delivery fee cannot be changed';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER order_history_guard
BEFORE UPDATE ON food.customer_order
FOR EACH ROW
EXECUTE FUNCTION food.guard_order_history();

CREATE OR REPLACE FUNCTION food.guard_order_line_delete()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = food, pg_temp
AS $$
DECLARE
    v_status text;
BEGIN
    SELECT status INTO v_status
    FROM customer_order
    WHERE order_id = OLD.order_id
    FOR UPDATE;

    IF FOUND AND v_status <> 'CART' THEN
        RAISE EXCEPTION
        'Only CART order lines can be deleted';
    END IF;

    RETURN OLD;
END;
$$;

CREATE TRIGGER order_line_delete_guard
BEFORE DELETE ON food.order_line
FOR EACH ROW
EXECUTE FUNCTION food.guard_order_line_delete();

REVOKE ALL ON FUNCTION food.guard_order_history()
FROM PUBLIC;

REVOKE ALL ON FUNCTION food.guard_order_line_delete()
FROM PUBLIC;

COMMIT;
