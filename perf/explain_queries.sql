\set ON_ERROR_STOP on
\pset pager off
ANALYZE food.stock_movement;
-- belirli tarih aralığındaki stok hareketleri
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM food.stock_movement WHERE movement_time >= timestamptz '2026-06-15 00:00:00+03' AND movement_time < timestamptz '2026-06-16 00:00:00+03';
-- bir şubenin belirli tarihteki stok hareketleri
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM food.stock_movement WHERE branch_id=1 AND movement_time >= timestamptz '2026-06-15 00:00:00+03' AND movement_time < timestamptz '2026-06-16 00:00:00+03';
-- satın alma hareketleri
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM food.stock_movement WHERE movement_type='PURCHASE' AND movement_time >= timestamptz '2026-01-01 00:00:00+03';
-- çok fazla satır döndüren sorguda planner index kullanmayabilir
EXPLAIN (ANALYZE, BUFFERS) SELECT sum(quantity_change) FROM food.stock_movement WHERE movement_time >= timestamptz '2026-01-01 00:00:00+03';
