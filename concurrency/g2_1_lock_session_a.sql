BEGIN;
SELECT current_balance FROM food.wallet WHERE customer_id=1 FOR UPDATE;
\prompt 'Start B, then press Enter: ' go
UPDATE food.wallet SET current_balance=current_balance-100 WHERE customer_id=1;
COMMIT;
