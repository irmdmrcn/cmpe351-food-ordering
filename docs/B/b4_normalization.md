# Part B4 — Normalization and controlled redundancy (schema-based analysis)

**Scenario:** S3 — Food Ordering

The original B4 question is not present in the repository. This draft analyzes the implemented schema rather than claiming to reproduce an unseen assignment question.

## Operational dependencies and decomposition

In a flattened order/address/branch relation, order_id determines address_id and branch_id; address_id determines customer_id and city; branch_id determines city. Address and branch data are independently maintained in customer_address and branch. A normalized order relation could store order_id, address_id, branch_id and other order-specific attributes, obtaining address ownership and city through joins.

The implemented customer_order additionally stores customer_id and city to enforce ownership and same-city delivery through composite foreign keys. Consequently address_id -> customer_id, city and branch_id -> city are non-key dependencies in customer_order. Under these dependencies the relation is not in 3NF or BCNF. This is deliberate controlled redundancy rather than a claim that all operational tables are BCNF.

For a decomposition into order facts and address facts, the intersection address_id is the key of the address relation; the corresponding binary decomposition is lossless under the stated FDs. The same reasoning applies to branch facts using branch_id. Cross-relation equality of city must still be enforced; it does not follow from separate local keys.

## Additional controlled redundancy

| Relation | Redundant or derived data | Enforcement / limitation |
|---|---|---|
| customer_order | subtotal, discount, total_amount | subtotal trigger, placement procedure and generated total; direct updates need controlled permissions |
| branch_stock | on_hand, reserved | stock movement trigger, reservation procedures and consistency tests |
| wallet | current_balance | seed and consistency checks; complete runtime ledger synchronization is not demonstrated |
| stock_reservation | branch_id | composite foreign key to customer_order |
| courier_shift | branch_id | composite foreign key to employee |
| delivery | branch_id, courier_id | composite foreign keys to order and shift |

A historical charged price or delivery fee is not equivalent to a current catalogue price or current tariff, and should not be removed as redundant. The application uses a generated stored total rounded to two decimal places with 20% VAT.

## Multivalued dependency example (if 4NF is required)

For an illustrative relation CustomerContactAddress(customer_id, phone, address_id), if phone numbers and saved addresses are independent sets per customer, customer_id ->> phone and customer_id ->> address_id hold. customer_id is not a superkey in the combined relation. Decomposing into CustomerPhone(customer_id, phone) and CustomerAddress(customer_id, address_id) removes the 4NF violation and is lossless under the independence assumption. The operational schema currently stores a single phone per customer; this example is conceptual, not an implemented multiple-phone feature.

## Conclusion

The legacy decomposition in B2 and the BCNF trade-off in B3 are distinct from operational normalization. The final schema uses explicit constraints and selected redundant values to support historical accuracy, transactions and integrity. No claim of universal BCNF or 4NF is made.
