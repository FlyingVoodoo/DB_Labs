BEGIN;

INSERT INTO suppliers (name, phone, email)
VALUES ('ООО «Бакалея»', NULL, 'bakaleya@example.org');

INSERT INTO products (sku, name, category_id, unit, min_stock_level)
SELECT v.sku, v.name, c.category_id, 'уп', v.minimum
FROM categories c
CROSS JOIN (VALUES
    ('GR-RICE', 'Рис, 1 кг', 90),
    ('GR-TEA', 'Чай, 100 г', 45),
    ('GR-OATS', 'Хлопья овсяные, 500 г', 100),
    ('GR-SALT', 'Соль, 1 кг', 15)
) AS v(sku, name, minimum)
WHERE c.name = 'Продукты питания';

WITH new_warehouse AS (
    INSERT INTO warehouses (name, address)
    VALUES ('Склад бакалеи', 'г. Тула, ул. Складская, д. 4')
    RETURNING warehouse_id
), new_documents AS (
    INSERT INTO documents (type, warehouse_id, supplier_id, created_at, status)
    SELECT CASE WHEN day_no % 2 = 1 THEN 'IN' ELSE 'OUT' END,
           w.warehouse_id,
           CASE WHEN day_no % 2 = 1 THEN s.supplier_id END,
           month_start + (day_no - 1) * INTERVAL '1 day' + INTERVAL '9 hours',
           CASE day_no WHEN 7 THEN 'CANCELLED' WHEN 12 THEN 'DRAFT'
                       ELSE 'COMPLETED' END
    FROM new_warehouse w
    CROSS JOIN suppliers s
    CROSS JOIN generate_series(TIMESTAMP '2026-01-01', TIMESTAMP '2026-03-01',
                               INTERVAL '1 month') AS m(month_start)
    CROSS JOIN generate_series(1, 12) AS n(day_no)
    WHERE s.email = 'bakaleya@example.org'
    RETURNING document_id, type, created_at
)
INSERT INTO document_items (document_id, product_id, quantity, price)
SELECT d.document_id, p.product_id,
       CASE WHEN d.type = 'OUT' AND p.sku = 'GR-TEA' THEN 8
            WHEN d.type = 'OUT' THEN 6
            WHEN p.sku = 'GR-OATS' THEN 11 ELSE 10 END
           + EXTRACT(MONTH FROM d.created_at)::int,
       CASE WHEN p.sku = 'GR-TEA' AND EXTRACT(DAY FROM d.created_at) = 1 THEN 0
            WHEN d.type = 'IN' THEN v.unit_cost ELSE v.unit_cost * 1.2 END
FROM new_documents d
CROSS JOIN (VALUES ('GR-RICE', 85), ('GR-TEA', 160), ('GR-OATS', 70)) AS v(sku, unit_cost)
JOIN products p ON p.sku = v.sku
WHERE p.sku = 'GR-RICE'
   OR p.sku = CASE WHEN EXTRACT(DAY FROM d.created_at)::int % 4 IN (1, 2)
                   THEN 'GR-TEA' ELSE 'GR-OATS' END;

WITH section AS (
    SELECT DISTINCT d.warehouse_id
    FROM documents d JOIN suppliers s USING (supplier_id)
    WHERE s.email = 'bakaleya@example.org'
), balances AS (
    SELECT d.warehouse_id, i.product_id,
           SUM(CASE d.type WHEN 'IN' THEN i.quantity ELSE -i.quantity END) AS balance
    FROM section w JOIN documents d USING (warehouse_id)
    JOIN document_items i USING (document_id)
    WHERE d.status = 'COMPLETED'
    GROUP BY d.warehouse_id, i.product_id
)
INSERT INTO stock (warehouse_id, product_id, quantity)
SELECT w.warehouse_id, p.product_id, COALESCE(b.balance, 0)
FROM section w CROSS JOIN products p
LEFT JOIN balances b ON b.product_id = p.product_id AND b.warehouse_id = w.warehouse_id
WHERE p.sku IN ('GR-RICE', 'GR-TEA', 'GR-OATS', 'GR-SALT');

COMMIT;
