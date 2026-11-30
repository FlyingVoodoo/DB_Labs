BEGIN;
DO $$
DECLARE
    cat bigint;
    wh bigint;
    a bigint;
    b bigint;
    first_doc bigint;
    second_doc bigint;
    last_doc bigint;
    balance_id bigint;
BEGIN
    INSERT INTO categories (name) VALUES ('ЛР3-' || txid_current()) RETURNING category_id INTO cat;
    INSERT INTO warehouses (name, address) VALUES ('Контроль ЛР3', 'Тула') RETURNING warehouse_id INTO wh;
    INSERT INTO products (sku, name, category_id, unit, min_stock_level)
    VALUES ('LR3-A-' || cat, 'Рис', cat, 'уп', 5) RETURNING product_id INTO a;
    INSERT INTO products (sku, name, category_id, unit)
    VALUES ('LR3-B-' || cat, 'Соль', cat, 'уп') RETURNING product_id INTO b;
    INSERT INTO products (sku, name, category_id, unit)
    VALUES ('LR3-C-' || cat, 'Чай', cat, 'уп');
    INSERT INTO stock (warehouse_id, product_id, quantity) VALUES (wh, a, 3) RETURNING stock_id INTO balance_id;
    INSERT INTO stock (warehouse_id, product_id, quantity) VALUES (wh, b, 8);

    IF (SELECT array_agg(place ORDER BY sku) FROM product_coverage WHERE category_id = cat)
       IS DISTINCT FROM ARRAY[1,1,2]::bigint[] THEN RAISE EXCEPTION '1.1: ошибка рейтинга'; END IF;

    INSERT INTO documents (warehouse_id, type, status, created_at)
    VALUES (wh, 'OUT', 'COMPLETED', '2026-04-01') RETURNING document_id INTO first_doc;
    INSERT INTO documents (warehouse_id, type, status, created_at)
    VALUES (wh, 'OUT', 'COMPLETED', '2026-04-01') RETURNING document_id INTO second_doc;
    INSERT INTO documents (warehouse_id, type, status, created_at)
    VALUES (wh, 'IN', 'COMPLETED', '2026-04-03') RETURNING document_id INTO last_doc;
    IF (SELECT array_agg(since_previous ORDER BY document_id) FROM warehouse_events WHERE warehouse_id = wh)
       IS DISTINCT FROM ARRAY[NULL, interval '0', interval '2 days'] THEN RAISE EXCEPTION '1.2: ошибка интервалов'; END IF;

    INSERT INTO document_items (document_id, product_id, quantity, price)
    VALUES (first_doc, a, 2, 15), (first_doc, b, 1, 70), (second_doc, a, 1, 0);
    IF (SELECT array_agg(percent_of_total ORDER BY document_id, product_id)
        FROM dispatch_shares WHERE document_id IN (first_doc, second_doc))
       IS DISTINCT FROM ARRAY[30,70,NULL]::numeric[] THEN RAISE EXCEPTION '1.3: ошибка долей'; END IF;

    IF (SELECT shortage FROM warehouse_balances WHERE stock_id = balance_id) IS DISTINCT FROM 2
       THEN RAISE EXCEPTION '2.1: исходный дефицит'; END IF;
    UPDATE positive_stock SET quantity = 4 WHERE stock_id = balance_id;
    IF (SELECT shortage FROM warehouse_balances WHERE stock_id = balance_id) IS DISTINCT FROM 1
       THEN RAISE EXCEPTION '2.1/2.3: остаток не обновился'; END IF;
    BEGIN
        UPDATE positive_stock SET quantity = 0 WHERE stock_id = balance_id;
        RAISE EXCEPTION '2.3: пропущено нарушение условия';
    EXCEPTION WHEN with_check_option_violation THEN
        RAISE NOTICE '2.3: нулевой остаток отклонён';
    END;

    IF EXISTS (SELECT FROM monthly_dispatch WHERE warehouse_id = wh)
       THEN RAISE EXCEPTION '3: ожидался прежний снимок'; END IF;
    REFRESH MATERIALIZED VIEW monthly_dispatch;
    IF NOT EXISTS (SELECT FROM monthly_dispatch WHERE warehouse_id = wh AND month_start = DATE '2026-04-01'
                   AND dispatch_count = 2 AND dispatch_value = 100)
       THEN RAISE EXCEPTION '3: неверная сумма после обновления'; END IF;
    RAISE NOTICE 'Контрольные проверки пройдены';
END $$;
ROLLBACK;
