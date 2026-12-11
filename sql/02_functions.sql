BEGIN;

-- sipariş için gereken malzemeleri ve şubedeki kullanılabilir stoku buluyoruz
CREATE OR REPLACE FUNCTION food.order_requirements(p_order_id integer)
RETURNS TABLE(ingredient_id integer, required_quantity numeric, available_quantity numeric)
LANGUAGE sql STABLE
SET search_path = food, pg_temp
AS $$
    SELECT r.ingredient_id,
           SUM(r.quantity_per_portion * l.quantity),
           COALESCE(MAX(s.on_hand - s.reserved), 0)
    FROM food.customer_order o
    JOIN food.order_line l ON l.order_id = o.order_id
    JOIN food.recipe_line r ON r.menu_item_id = l.menu_item_id
    LEFT JOIN food.branch_stock s
      ON s.branch_id = o.branch_id AND s.ingredient_id = r.ingredient_id
    WHERE o.order_id = p_order_id
    GROUP BY r.ingredient_id
    ORDER BY r.ingredient_id;
$$;

-- sipariş toplamını satırlardan tekrar hesaplıyoruz kdv dahil
CREATE OR REPLACE FUNCTION food.order_total(p_order_id integer)
RETURNS numeric
LANGUAGE sql STABLE
SET search_path = food, pg_temp
AS $$
    SELECT round((COALESCE(SUM(l.quantity * l.unit_price_charged), 0)
                  - o.discount + o.delivery_fee_charged) * 1.20, 2)
    FROM food.customer_order o
    LEFT JOIN food.order_line l ON l.order_id = o.order_id
    WHERE o.order_id = p_order_id
    GROUP BY o.order_id, o.discount, o.delivery_fee_charged;
$$;

-- en az yeten malzemeye göre kaç porsiyon yapılabileceğini buluyoruz
CREATE OR REPLACE FUNCTION food.portions_available(p_menu_item_id integer, p_branch_id integer)
RETURNS integer
LANGUAGE sql STABLE
SET search_path = food, pg_temp
AS $$
    SELECT COALESCE(MIN(floor(COALESCE(s.on_hand - s.reserved, 0)
                              / r.quantity_per_portion)), 0)::integer
    FROM food.recipe_line r
    LEFT JOIN food.branch_stock s
      ON s.ingredient_id = r.ingredient_id AND s.branch_id = p_branch_id
    WHERE r.menu_item_id = p_menu_item_id;
$$;

COMMIT;
