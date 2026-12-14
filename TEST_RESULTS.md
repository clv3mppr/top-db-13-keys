# Фактические прогоны SQLite

```text

## Полная сборка 1

SQL: PRAGMA foreign_keys=ON;

SQL: DROP TABLE IF EXISTS payments_archive;

SQL: DROP TABLE IF EXISTS payments;

SQL: DROP TABLE IF EXISTS rentals_archive;

SQL: DROP TABLE IF EXISTS tools_import;

SQL: DROP TABLE IF EXISTS rentals;

SQL: DROP TABLE IF EXISTS tools;

SQL: DROP TABLE IF EXISTS clients;

SQL: CREATE TABLE clients (
  id      INTEGER PRIMARY KEY,
  name    TEXT NOT NULL,
  phone   TEXT
);

SQL: CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  category      TEXT NOT NULL,
  price_per_day REAL NOT NULL
);

SQL: CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     REAL NOT NULL
);

SQL: INSERT INTO clients (id, name, phone) VALUES
  (1, 'Учебный клиент 1',   'TEST 001'),
  (2, 'Учебный клиент 2', NULL),
  (3, 'Учебный клиент 3', 'TEST 003'),
  (4, 'Учебный клиент 4',  'TEST 004'),
  (5, 'Учебный клиент 5',  NULL);
affected: 5

SQL: INSERT INTO tools (id, name, category, price_per_day) VALUES
  (1, 'Дрель ударная',    'Электроинструмент', 350),
  (2, 'Шуруповёрт',       'Электроинструмент', 280),
  (3, 'Перфоратор',       'Электроинструмент', 420),
  (4, 'Молоток',          'Ручной инструмент', 90),
  (5, 'Стамеска',         'Ручной инструмент', 60),
  (6, 'Рубанок',          'Ручной инструмент', 120),
  (7, 'Уровень лазерный', 'Измерение', 240),
  (8, 'Рулетка',          'Измерение', 40);
affected: 8

SQL: INSERT INTO rentals (id, client_id, tool_id, rent_date, return_date, deposit) VALUES
  (1, 1, 1, '2026-10-05', '2026-10-09', 1000),
  (2, 2, 4, '2026-10-12', '2026-10-14', 300),
  (3, 3, 3, '2026-10-18', '2026-10-25', 1200),
  (4, 1, 6, '2026-10-20', '2026-10-27', 400),
  (5, 4, 2, '2026-11-02', NULL,         800),
  (6, 5, 7, '2026-11-05', NULL,         600),
  (7, 2, 8, '2026-11-08', '2026-11-10', 150),
  (8, 3, 1, '2026-11-12', NULL,         1000);
affected: 8

SQL: -- Паспорт индексов: sqlite_% исключены фильтром и потому в этом списке не видны
DROP TABLE IF EXISTS orders_demo;

SQL: DROP TABLE IF EXISTS orders_null;

SQL: DROP TABLE IF EXISTS clients_demo;

SQL: SELECT name,tbl_name FROM sqlite_master WHERE type='index' ORDER BY name;
name | tbl_name
sqlite_autoindex_tools_1 | tools

SQL: PRAGMA table_info(clients);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | name | TEXT | 1 | NULL | 0
2 | phone | TEXT | 0 | NULL | 0

SQL: PRAGMA table_info(tools);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | name | TEXT | 1 | NULL | 0
2 | category | TEXT | 1 | NULL | 0
3 | price_per_day | REAL | 1 | NULL | 0

SQL: PRAGMA table_info(rentals);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | client_id | INTEGER | 1 | NULL | 0
2 | tool_id | INTEGER | 1 | NULL | 0
3 | rent_date | TEXT | 1 | NULL | 0
4 | return_date | TEXT | 0 | NULL | 0
5 | deposit | REAL | 1 | NULL | 0

SQL: PRAGMA foreign_key_list(rentals);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | tools | tool_id | id | NO ACTION | NO ACTION | NONE
1 | 0 | clients | client_id | id | NO ACTION | NO ACTION | NONE

SQL: -- PK всех трёх таблиц id; rentals.client_id→clients.id, tool_id→tools.id, NO ACTION.
-- INTEGER PRIMARY KEY в SQLite — алиас rowid, отдельный автоматический индекс для него не обязателен.
INSERT INTO rentals(id,client_id,tool_id,rent_date,return_date,deposit) VALUES(99,2,1,'2026-10-05','2026-10-06',100);
affected: 1

SQL: CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);
IntegrityError: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date

SQL: -- Создание на грязных данных отклонено: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date
DELETE FROM rentals WHERE id=99;
affected: 1

SQL: CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);

SQL: INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,1,'2026-10-05',100);
IntegrityError: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date

SQL: -- Другой инструмент в этот день, тот же в другой день: обе пары новые
INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,2,'2026-10-05',100),(100,2,1,'2026-10-06',100);
affected: 2

SQL: SELECT * FROM rentals WHERE id>=99;
id | client_id | tool_id | rent_date | return_date | deposit
99 | 2 | 2 | 2026-10-05 | NULL | 100.0
100 | 2 | 1 | 2026-10-06 | NULL | 100.0

SQL: -- Собственное правило: один клиент оформляет не больше одной выдачи в день.
CREATE UNIQUE INDEX uq_client_day ON rentals(client_id,rent_date);

SQL: INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(101,2,3,'2026-10-05',100);
IntegrityError: UNIQUE constraint failed: rentals.client_id, rentals.rent_date

SQL: EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SCAN rentals
id | parent | notused | detail
3 | 0 | 62 | SEARCH rentals USING INDEX uq_client_day (client_id=?)

SQL: CREATE INDEX idx_rentals_client ON rentals(client_id);

SQL: EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SEARCH ... USING INDEX idx_rentals_client
id | parent | notused | detail
3 | 0 | 61 | SEARCH rentals USING INDEX idx_rentals_client (client_id=?)

SQL: -- SCAN проверяет строки всей таблицы; SEARCH использует индекс client_id. Индекс требует места и обновлений при записи.
CREATE TABLE clients_demo(id INTEGER PRIMARY KEY,name TEXT NOT NULL);

SQL: CREATE TABLE orders_demo(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL REFERENCES clients_demo(id) ON DELETE CASCADE,item TEXT NOT NULL);

SQL: CREATE TABLE orders_null(id INTEGER PRIMARY KEY,client_id INTEGER REFERENCES clients_demo(id) ON DELETE SET NULL,item TEXT NOT NULL);

SQL: INSERT INTO clients_demo VALUES(1,'Демо-клиент'),(2,'Второй');
affected: 2

SQL: INSERT INTO orders_demo VALUES(1,1,'дрель'),(2,1,'молоток'),(3,2,'пила');
affected: 3

SQL: INSERT INTO orders_null VALUES(1,1,'исторический факт'),(2,2,'чужой факт');
affected: 2

SQL: DELETE FROM clients_demo WHERE id=1;
affected: 1

SQL: SELECT * FROM orders_demo; -- осталась одна строка второго клиента
id | client_id | item
3 | 2 | пила

SQL: SELECT * FROM orders_null; -- обе строки живы, первая ссылка NULL
id | client_id | item
1 | NULL | исторический факт
2 | 2 | чужой факт

SQL: PRAGMA foreign_key_list(orders_demo);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | clients_demo | client_id | id | NO ACTION | CASCADE | NONE

SQL: PRAGMA foreign_key_list(orders_null);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | clients_demo | client_id | id | NO ACTION | SET NULL | NONE

SQL: -- rentals→clients: NO ACTION, чтобы не потерять историю владельца.
-- rentals→tools: NO ACTION, историю конкретного инструмента сохраняем.
-- CASCADE годится для временных зависимых строк; SET NULL для фактов, где допустима потеря ссылки.
SELECT name,tbl_name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%' ORDER BY name;
name | tbl_name
idx_rentals_client | rentals
uq_client_day | rentals
uq_tool_day | rentals

SQL: PRAGMA index_list(tools);
seq | name | unique | origin | partial
0 | sqlite_autoindex_tools_1 | 1 | u | 0

SQL: PRAGMA foreign_key_check;
table | rowid | parent | fkid

## Полная сборка 2

SQL: PRAGMA foreign_keys=ON;

SQL: DROP TABLE IF EXISTS payments_archive;

SQL: DROP TABLE IF EXISTS payments;

SQL: DROP TABLE IF EXISTS rentals_archive;

SQL: DROP TABLE IF EXISTS tools_import;

SQL: DROP TABLE IF EXISTS rentals;

SQL: DROP TABLE IF EXISTS tools;

SQL: DROP TABLE IF EXISTS clients;

SQL: CREATE TABLE clients (
  id      INTEGER PRIMARY KEY,
  name    TEXT NOT NULL,
  phone   TEXT
);

SQL: CREATE TABLE tools (
  id            INTEGER PRIMARY KEY,
  name          TEXT NOT NULL UNIQUE,
  category      TEXT NOT NULL,
  price_per_day REAL NOT NULL
);

SQL: CREATE TABLE rentals (
  id          INTEGER PRIMARY KEY,
  client_id   INTEGER NOT NULL REFERENCES clients(id),
  tool_id     INTEGER NOT NULL REFERENCES tools(id),
  rent_date   TEXT NOT NULL,
  return_date TEXT,
  deposit     REAL NOT NULL
);

SQL: INSERT INTO clients (id, name, phone) VALUES
  (1, 'Учебный клиент 1',   'TEST 001'),
  (2, 'Учебный клиент 2', NULL),
  (3, 'Учебный клиент 3', 'TEST 003'),
  (4, 'Учебный клиент 4',  'TEST 004'),
  (5, 'Учебный клиент 5',  NULL);
affected: 5

SQL: INSERT INTO tools (id, name, category, price_per_day) VALUES
  (1, 'Дрель ударная',    'Электроинструмент', 350),
  (2, 'Шуруповёрт',       'Электроинструмент', 280),
  (3, 'Перфоратор',       'Электроинструмент', 420),
  (4, 'Молоток',          'Ручной инструмент', 90),
  (5, 'Стамеска',         'Ручной инструмент', 60),
  (6, 'Рубанок',          'Ручной инструмент', 120),
  (7, 'Уровень лазерный', 'Измерение', 240),
  (8, 'Рулетка',          'Измерение', 40);
affected: 8

SQL: INSERT INTO rentals (id, client_id, tool_id, rent_date, return_date, deposit) VALUES
  (1, 1, 1, '2026-10-05', '2026-10-09', 1000),
  (2, 2, 4, '2026-10-12', '2026-10-14', 300),
  (3, 3, 3, '2026-10-18', '2026-10-25', 1200),
  (4, 1, 6, '2026-10-20', '2026-10-27', 400),
  (5, 4, 2, '2026-11-02', NULL,         800),
  (6, 5, 7, '2026-11-05', NULL,         600),
  (7, 2, 8, '2026-11-08', '2026-11-10', 150),
  (8, 3, 1, '2026-11-12', NULL,         1000);
affected: 8

SQL: -- Паспорт индексов: sqlite_% исключены фильтром и потому в этом списке не видны
DROP TABLE IF EXISTS orders_demo;

SQL: DROP TABLE IF EXISTS orders_null;

SQL: DROP TABLE IF EXISTS clients_demo;

SQL: SELECT name,tbl_name FROM sqlite_master WHERE type='index' ORDER BY name;
name | tbl_name
sqlite_autoindex_tools_1 | tools

SQL: PRAGMA table_info(clients);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | name | TEXT | 1 | NULL | 0
2 | phone | TEXT | 0 | NULL | 0

SQL: PRAGMA table_info(tools);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | name | TEXT | 1 | NULL | 0
2 | category | TEXT | 1 | NULL | 0
3 | price_per_day | REAL | 1 | NULL | 0

SQL: PRAGMA table_info(rentals);
cid | name | type | notnull | dflt_value | pk
0 | id | INTEGER | 0 | NULL | 1
1 | client_id | INTEGER | 1 | NULL | 0
2 | tool_id | INTEGER | 1 | NULL | 0
3 | rent_date | TEXT | 1 | NULL | 0
4 | return_date | TEXT | 0 | NULL | 0
5 | deposit | REAL | 1 | NULL | 0

SQL: PRAGMA foreign_key_list(rentals);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | tools | tool_id | id | NO ACTION | NO ACTION | NONE
1 | 0 | clients | client_id | id | NO ACTION | NO ACTION | NONE

SQL: -- PK всех трёх таблиц id; rentals.client_id→clients.id, tool_id→tools.id, NO ACTION.
-- INTEGER PRIMARY KEY в SQLite — алиас rowid, отдельный автоматический индекс для него не обязателен.
INSERT INTO rentals(id,client_id,tool_id,rent_date,return_date,deposit) VALUES(99,2,1,'2026-10-05','2026-10-06',100);
affected: 1

SQL: CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);
IntegrityError: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date

SQL: -- Создание на грязных данных отклонено: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date
DELETE FROM rentals WHERE id=99;
affected: 1

SQL: CREATE UNIQUE INDEX uq_tool_day ON rentals(tool_id,rent_date);

SQL: INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,1,'2026-10-05',100);
IntegrityError: UNIQUE constraint failed: rentals.tool_id, rentals.rent_date

SQL: -- Другой инструмент в этот день, тот же в другой день: обе пары новые
INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(99,2,2,'2026-10-05',100),(100,2,1,'2026-10-06',100);
affected: 2

SQL: SELECT * FROM rentals WHERE id>=99;
id | client_id | tool_id | rent_date | return_date | deposit
99 | 2 | 2 | 2026-10-05 | NULL | 100.0
100 | 2 | 1 | 2026-10-06 | NULL | 100.0

SQL: -- Собственное правило: один клиент оформляет не больше одной выдачи в день.
CREATE UNIQUE INDEX uq_client_day ON rentals(client_id,rent_date);

SQL: INSERT INTO rentals(id,client_id,tool_id,rent_date,deposit) VALUES(101,2,3,'2026-10-05',100);
IntegrityError: UNIQUE constraint failed: rentals.client_id, rentals.rent_date

SQL: EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SCAN rentals
id | parent | notused | detail
3 | 0 | 62 | SEARCH rentals USING INDEX uq_client_day (client_id=?)

SQL: CREATE INDEX idx_rentals_client ON rentals(client_id);

SQL: EXPLAIN QUERY PLAN SELECT * FROM rentals WHERE client_id=1; -- SEARCH ... USING INDEX idx_rentals_client
id | parent | notused | detail
3 | 0 | 61 | SEARCH rentals USING INDEX idx_rentals_client (client_id=?)

SQL: -- SCAN проверяет строки всей таблицы; SEARCH использует индекс client_id. Индекс требует места и обновлений при записи.
CREATE TABLE clients_demo(id INTEGER PRIMARY KEY,name TEXT NOT NULL);

SQL: CREATE TABLE orders_demo(id INTEGER PRIMARY KEY,client_id INTEGER NOT NULL REFERENCES clients_demo(id) ON DELETE CASCADE,item TEXT NOT NULL);

SQL: CREATE TABLE orders_null(id INTEGER PRIMARY KEY,client_id INTEGER REFERENCES clients_demo(id) ON DELETE SET NULL,item TEXT NOT NULL);

SQL: INSERT INTO clients_demo VALUES(1,'Демо-клиент'),(2,'Второй');
affected: 2

SQL: INSERT INTO orders_demo VALUES(1,1,'дрель'),(2,1,'молоток'),(3,2,'пила');
affected: 3

SQL: INSERT INTO orders_null VALUES(1,1,'исторический факт'),(2,2,'чужой факт');
affected: 2

SQL: DELETE FROM clients_demo WHERE id=1;
affected: 1

SQL: SELECT * FROM orders_demo; -- осталась одна строка второго клиента
id | client_id | item
3 | 2 | пила

SQL: SELECT * FROM orders_null; -- обе строки живы, первая ссылка NULL
id | client_id | item
1 | NULL | исторический факт
2 | 2 | чужой факт

SQL: PRAGMA foreign_key_list(orders_demo);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | clients_demo | client_id | id | NO ACTION | CASCADE | NONE

SQL: PRAGMA foreign_key_list(orders_null);
id | seq | table | from | to | on_update | on_delete | match
0 | 0 | clients_demo | client_id | id | NO ACTION | SET NULL | NONE

SQL: -- rentals→clients: NO ACTION, чтобы не потерять историю владельца.
-- rentals→tools: NO ACTION, историю конкретного инструмента сохраняем.
-- CASCADE годится для временных зависимых строк; SET NULL для фактов, где допустима потеря ссылки.
SELECT name,tbl_name FROM sqlite_master WHERE type='index' AND name NOT LIKE 'sqlite_%' ORDER BY name;
name | tbl_name
idx_rentals_client | rentals
uq_client_day | rentals
uq_tool_day | rentals

SQL: PRAGMA index_list(tools);
seq | name | unique | origin | partial
0 | sqlite_autoindex_tools_1 | 1 | u | 0

SQL: PRAGMA foreign_key_check;
table | rowid | parent | fkid
PASS: две полные сборки, ограничения, контрольные числа и отсутствие разорванных ссылок.

```
