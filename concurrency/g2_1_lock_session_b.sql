BEGIN;
SELECT current_balance FROM food.wallet WHERE customer_id=1 FOR UPDATE;
UPDATE food.wallet SET current_balance=current_balance-200 WHERE customer_id=1 AND current_balance>=200;
COMMIT;
SELECT current_balance FROM food.wallet WHERE customer_id=1;
