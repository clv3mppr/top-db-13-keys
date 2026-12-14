-- Паспорт индексов: sqlite_% исключены фильтром и потому в этом списке не видны
DROP TABLE IF EXISTS orders_demo;
DROP TABLE IF EXISTS orders_null;
DROP TABLE IF EXISTS clients_demo;
SELECT name,tbl_name FROM sqlite_master WHERE type='index' ORDER BY name;
PRAGMA table_info(clients);
PRAGMA table_info(tools);
PRAGMA table_info(rentals);
PRAGMA foreign_key_list(rentals);
-- PK всех трёх таблиц id; rentals.client_id→clients.id, tool_id→tools.id, NO ACTION.
-- INTEGER PRIMARY KEY в SQLite — алиас rowid, отдельный автоматический индекс для него не обязателен.
INSERT INTO rentals(id,client_id,tool_id,rent_date,return_date,deposit) VALUES(99,2,1,'2026-10-05','2026-10-06',100);
-- EXPECT_ERROR
CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);
-- Создание на грязных данных отклонено: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date
DELETE FROM rentals WHERE id=99;
CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);
-- EXPECT_ERROR
INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,1,'2026-10-05',100);
-- Другой инструмент в этот день, тот же в другой день: обе пары новые
INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,2,'2026-10-05',100),(100,2,1,'2026-10-06',100);
SELECT * FROM rentals WHERE id>=99;
-- Собственное правило: один клиент оформляет не больше одной выдачи в день.
CREATE UNIQUE INDEX uq_client_day ON rentals(client_id,rent_date);
-- EXPECT_ERROR
INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(101,2,3,'2026-10-05',100);
EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SCAN rentals
CREATE INDEX idx_rentals_client ON rentals(client_id);
EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SEARCH ... USING INDEX idx_rentals_client
-- SCAN проверяет строки всей таблицы; SEARCH использует индекс client_id. Индекс требует места и обновлений при записи.
CREATE TABLE clients_demo(id INTEGER PRIMARY KEY,name TEXT NOT NULL);
CREATE TABLE orders_demo(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL REFERENCES clients_demo(id) ON DELETE CASCADE,item TEXT NOT NULL);
CREATE TABLE orders_null(id INTEGER PRIMARY KEY,client_id INTEGER REFERENCES clients_demo(id) ON DELETE SET NULL,item TEXT NOT NULL);
INSERT INTO clients_demo VALUES(1,'Демо-клиент'),(2,'Второй');
INSERT INTO orders_demo VALUES(1,1,'дрель'),(2,1,'молоток'),(3,2,'пила');
INSERT INTO orders_null VALUES(1,1,'исторический факт'),(2,2,'чужой факт');
DELETE FROM clients_demo WHERE id=1;
SELECT * FROM orders_demo; -- осталась одна строка второго клиента
SELECT * FROM orders_null; -- обе строки живы, первая ссылка NULL
PRAGMA foreign_key_list(orders_demo);
PRAGMA foreign_key_list(orders_null);
-- rentals→clients: NO ACTION, чтобы не потерять историю владельца.
-- rentals→tools: NO ACTION, историю конкретного инструмента сохраняем.
-- CASCADE годится для временных зависимых строк; SET NULL для фактов, где допустима потеря ссылки.
SELECT name,tbl_name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%' ORDER BY name;
PRAGMA index_list(tools);
PRAGMA foreign_key_check;
