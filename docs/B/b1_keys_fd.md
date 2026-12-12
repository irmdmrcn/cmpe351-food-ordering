# Part B1 — Functional Dependencies and Keys (schema-based analysis)

**Scenario:** S3 — Food Ordering (Lezzet Durağı)

This analysis uses the implemented `food` schema. The original B1 question is not included in the repository; the examples below are a schema-based draft.

## Functional dependencies and candidate keys

| Relation | Determinant | Dependent attributes |
|---|---|---|
| branch | branch_id (or branch_code) | all remaining attributes |
| customer | customer_id (or email) | all remaining attributes |
| menu_item | menu_item_id (or item_name) | all remaining attributes |
| recipe_line | (menu_item_id, ingredient_id) | quantity_per_portion |
| supplier_offer | (supplier_id, ingredient_id) | unit_price, lead_time_days, is_preferred |
| branch_stock | (branch_id, ingredient_id) | on_hand, reserved, reorder_level |
| order_line | (order_id, line_no) | menu_item_id, quantity, unit_price_charged |
| purchase_order_line | (purchase_order_id, line_no) | ingredient_id, ordered_quantity, unit_price, po_line_id |

For purchase_order_line, the final trigger script also adds the unique identity po_line_id. A nullable unique index is not by itself a general proof of a non-null candidate key; the identity column is non-null in this implementation.

## Attribute closure example

Let O = order_id, L = line_no, M = menu_item_id, Q = quantity, P = unit_price_charged.
Under OL -> MQP, (OL)+ = {O,L,M,Q,P}. O+ = {O} and L+ = {L}. Therefore OL is a minimal candidate key. Neither M nor (O,M) is assumed unique: an item may appear on multiple lines. The FD M -> P does not hold for historical prices.

## Minimal cover example

For the order-line relation, split OL -> MQP into OL -> M, OL -> Q and OL -> P.
Neither O nor L is extraneous because neither alone determines any of M, Q or P.
No dependency is redundant under this FD set. This is a minimal cover.

## Normalization and anomalies

Keeping current item price and category name in every order line would create update and insertion anomalies. Separating category, menu_item and order_line avoids these repetitions while preserving the historical charged price. The composite-key relations above are in BCNF under their stated dependencies, subject to additional business dependencies not listed here. See B2 and B3 for the separate legacy-export and zone-courier exercises.
