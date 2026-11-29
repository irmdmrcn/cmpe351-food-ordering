# S3 Food Ordering — ER Diagram v1 Modeling Notes

**Milestone:** M1 — 29 November 2026  
**Diagram:** `docs/ER/er_v1.mmd`  
**Schema planned for implementation:** `food`

## 1. Entity coverage

The Mermaid ER diagram covers customer and saved addresses; branches; employees, couriers, and cooks; categories, menu items, ingredients, and recipes; suppliers, offers, purchase orders, purchase lines, and partial receipts; branch stock, stock movement, and reservations; orders and their lines; campaigns, payments, wallets, wallet transactions; shifts, deliveries, reviews, preparation batches, and audit logs. The diagram is a conceptual/early logical draft, not executed SQL.

## 2. Weak entity: ORDER_LINE

An order line has no meaningful independent identity outside its owning order. It is identified by the **composite primary key** `(order_id, line_no)`, where `order_id` is also a foreign key to `CUSTOMER_ORDER`. A given order may have line 1 and line 2; another order can independently have line 1. An order line has **total participation** in its identifying relationship: every `ORDER_LINE` belongs to exactly one `CUSTOMER_ORDER`. An order in `CART` status can have zero lines, but an order cannot transition to `PLACED` without at least one line.

The same identifying pattern is used for `PURCHASE_ORDER_LINE(purchase_order_id, line_no)`.

<!-- satır numarası tek başına yetmiyor sipariş numarası da lazım -->

## 3. M:N relationships with attributes

### Menu item — ingredient (RECIPE_LINE)

A menu item needs multiple ingredients; an ingredient can be used in multiple menu items. The M:N relationship is represented by `RECIPE_LINE(menu_item_id, ingredient_id, quantity_per_portion)`. The `quantity_per_portion` is an **attribute of the relationship**, not of the menu item or ingredient separately. A menu item has **total participation** (at least one recipe line); an ingredient may have **partial participation** (it might not yet be used in a menu item).

### Supplier — ingredient (SUPPLIER_OFFER)

A supplier may sell several ingredients, and each ingredient may be offered by several suppliers. This M:N relationship is represented by `SUPPLIER_OFFER(supplier_id, ingredient_id, unit_price, lead_time_days, is_preferred)`. These are **relationship attributes** because different suppliers can offer the same ingredient on different terms. Both supplier and ingredient may have partial participation until offers are registered. Only one preferred offer per ingredient is permitted in the intended implementation; this needs a database constraint/index or trigger.

<!-- iki çoktan çoğa ilişkiyi ara tablolarla tuttuk -->

## 4. Recursive relationship: EMPLOYEE manages EMPLOYEE

`EMPLOYEE.manager_id` references `EMPLOYEE.employee_id` (self-reference). A subordinate has zero or one direct manager, while a manager can have zero or many direct reports. Participation is **partial on both sides**: a branch manager may have no manager, and an employee may manage no one. Cycles in the management hierarchy should be rejected in implementation, as an explicit design choice.

<!-- çalışan başka bir çalışanın yöneticisi olabiliyor -->

## 5. Specialization / generalization

We choose a **supertype/subtype design**:

- Supertype: `EMPLOYEE(employee_id, branch_id, manager_id, full_name, monthly_wage, employee_type)`
- Subtype: `COURIER(employee_id, vehicle_type, license_plate)`
- Subtype: `COOK(employee_id, kitchen_station)`

Each subtype's `employee_id` is both its PK and an FK to `EMPLOYEE`. A courier/cook **must** exist as an employee (total subtype-to-supertype participation); an employee **need not** belong to either subtype (partial supertype specialization), because dispatchers, managers and clerks are employees too. For this first version we choose **disjoint** types (a person is not simultaneously a `COURIER` and `COOK` in the same employee record). This disjointness will be enforced by `employee_type` and suitable constraints/triggers.

**Alternative considered:** one large `EMPLOYEE` table with nullable `vehicle_type`, `license_plate`, and `kitchen_station`. We reject it because it permits irrelevant nulls and makes subtype-specific integrity harder to maintain. In Mermaid, subtype edges are represented as 1-to-0/1 relationships; explicit generalization constraints are stated here because Mermaid ER notation has no native ISA triangle.

<!-- kurye ve aşçı çalışan tablosunun alt türleri -->

## 6. Selected cardinality and participation decisions

| Relationship | Cardinality and participation |
|---|---|
| CUSTOMER — CUSTOMER_ADDRESS | Each address belongs to exactly one customer (address total); scenario says each customer has at least one saved address (customer total) |
| CUSTOMER — CUSTOMER_ORDER | Every order has one customer (order total); a customer can have no orders (customer partial) |
| BRANCH — CUSTOMER_ORDER | Every order has one branch (order total); a branch may currently have no orders (branch partial) |
| CUSTOMER_ORDER — ORDER_LINE | Every order line has one owning order (line total); a CART order may have zero lines (order partial) |
| MENU_ITEM — RECIPE_LINE | Every recipe line belongs to exactly one menu item; a menu item has one or more recipe lines |
| INGREDIENT — RECIPE_LINE | Every recipe line refers to one ingredient; an ingredient may appear in zero or more recipes |
| BRANCH — BRANCH_STOCK — INGREDIENT | Each stock row identifies one branch/ingredient pair; a branch or ingredient may temporarily have no stock rows |
| CUSTOMER_ORDER — DELIVERY | An order may have zero or one delivery; every delivery belongs to exactly one order |
| COURIER — DELIVERY | Every dispatched delivery is assigned to one courier; a courier may have zero or more historical deliveries |
| CUSTOMER_ORDER — PAYMENT | An order may have zero or many payment records; each payment belongs to one order |
| CUSTOMER_ORDER — REVIEW | An order can have at most one review; a review must refer to a delivered order (the delivery-status condition will be enforced later) |

## 7. Business-rule design links

- **BR1, BR2, BR6:** `BRANCH_STOCK` stores `on_hand` and `reserved`; `STOCK_MOVEMENT` is the ledger; `STOCK_RESERVATION` links reservations to orders. Stock checks and updates must occur atomically.
- **BR3:** `CUSTOMER_ORDER.status` transition rules and cancellation/reservation release require trigger/procedure logic.
- **BR4:** `ORDER_LINE.unit_price_charged` and `CUSTOMER_ORDER.delivery_fee_charged` are historical snapshots rather than current prices.
- **BR5:** `DELIVERY` and `COURIER_SHIFT` support branch/shift checks and the maximum of three simultaneously active deliveries.
- **BR7:** `PREP_RECIPE_LINE` specifies ingredients per batch; `PREP_BATCH` records planned/completed preparation.
- **BR8:** `PURCHASE_RECEIPT` allows partial receipts linked to purchase order lines; total received may not exceed ordered quantity.
- **BR9:** `PAYMENT` and order totals need transactional checks for payments/refunds and VAT rounding.
- **BR10:** foreign-key deletion policies protect business documents; deleting a CART order should delete its lines.
- **BR11:** `AUDIT_LOG` holds old and new values, actor and time for price and wage changes.
- **BR12:** customer email and phone access must be restricted by PostgreSQL roles and views.

## 8. Explicit design limitations and validation to do at M2

The Mermaid model is not executable DDL: constraints involving multiple rows or tables (e.g. available stock, courier capacity, total payment, delivered-order reviews) require SQL procedures/triggers and concurrent transaction tests. In particular, verify that an order's selected address belongs to its customer, that a shift is the courier's active shift at the order's branch, and that the two ingredient FKs in `PREP_RECIPE_LINE` refer to different roles (prepared target and input). The duplicated `INGREDIENT — PREP_RECIPE_LINE` edges intentionally represent different roles. The `PREP_RECIPE_LINE` data model will need an explicit yield rule at batch level and cycle prevention for prepared ingredients.

The initial ER diagram and normalisation documents use descriptive names, not the final SQL DDL. The required `food.*` table and routine names will be applied exactly during M2 and final implementation.
