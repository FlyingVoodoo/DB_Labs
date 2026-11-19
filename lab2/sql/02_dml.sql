BEGIN;

CREATE TEMP TABLE trial_documents ON COMMIT DROP AS
WITH new_doc AS (
    INSERT INTO documents (type, warehouse_id, created_at, status)
    SELECT 'OUT', s.warehouse_id, TIMESTAMP '2026-04-01 10:00', 'DRAFT'
    FROM stock s JOIN products p USING (product_id)
    WHERE p.sku = 'GR-SALT'
    RETURNING document_id
)
SELECT document_id FROM new_doc;

INSERT INTO document_items (document_id, product_id, quantity, price)
SELECT d.document_id, p.product_id, 1, 30
FROM trial_documents d CROSS JOIN products p WHERE p.sku = 'GR-SALT'
RETURNING document_id, product_id;

UPDATE documents SET status = 'CANCELLED'
WHERE document_id IN (SELECT document_id FROM trial_documents) AND status = 'DRAFT'
RETURNING document_id, status;

UPDATE products p SET min_stock_level = min_stock_level + 5
FROM categories c
WHERE c.category_id = p.category_id AND c.name = 'Продукты питания'
  AND EXISTS (SELECT 1 FROM stock s WHERE s.product_id = p.product_id
              AND s.quantity < p.min_stock_level)
RETURNING p.sku, p.min_stock_level;

DELETE FROM documents
WHERE document_id IN (SELECT document_id FROM trial_documents) AND status = 'CANCELLED'
RETURNING document_id;

ROLLBACK;

SELECT sku, min_stock_level FROM products
WHERE sku IN ('GR-RICE', 'GR-TEA', 'GR-OATS', 'GR-SALT') ORDER BY sku;
