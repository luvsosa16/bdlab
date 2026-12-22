BEGIN;

DROP TRIGGER IF EXISTS trg8_before_update
ON "Nachislenie";

DROP TRIGGER IF EXISTS trg8_before_update_new
ON "Nachislenie";

DROP TRIGGER IF EXISTS trg8_after_insert
ON "Nachislenie";

DROP VIEW IF EXISTS v8_nachislenie;


-- Создание представления
CREATE VIEW v8_nachislenie AS
SELECT
    "id_начисления",
    "id_сотрудника",
    "Дата_начисления",
    "Количество_часов",
    "Налог"
FROM "Nachislenie";


-- 1.a. Создание триггерных функций и триггеров
-- 1.a.i. BEFORE на всю таблицу
CREATE OR REPLACE FUNCTION fn8_before_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Триггер: %, операция: %, таблица: %, уровень: %',
        TG_NAME,
        TG_OP,
        TG_TABLE_NAME,
        TG_LEVEL;

    RETURN NULL;
END;
$$;

CREATE TRIGGER trg8_before_update
BEFORE UPDATE ON "Nachislenie"
FOR EACH STATEMENT
EXECUTE FUNCTION fn8_before_update();


-- 1.a.ii. AFTER на одну строку
CREATE OR REPLACE FUNCTION fn8_after_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Добавлено начисление №%, сотрудник №%, часов: %, налог: %',
        NEW."id_начисления",
        NEW."id_сотрудника",
        NEW."Количество_часов",
        NEW."Налог";

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg8_after_insert
AFTER INSERT ON "Nachislenie"
FOR EACH ROW
EXECUTE FUNCTION fn8_after_insert();


-- 1.a.iii. INSTEAD OF
CREATE OR REPLACE FUNCTION fn8_instead_delete()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM "Nachislenie"
    WHERE "id_начисления" = OLD."id_начисления";

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    RAISE NOTICE 'Удалено начисление №% через представление %',
        OLD."id_начисления",
        TG_TABLE_NAME;

    RETURN OLD;
END;
$$;

CREATE TRIGGER trg8_instead_delete
INSTEAD OF DELETE ON v8_nachislenie
FOR EACH ROW
EXECUTE FUNCTION fn8_instead_delete();


-- 1.b. Событийный триггер не реализован
-- из-за отсутствия прав суперпользователя.


-- 1.c. Специальные переменные
-- TG_NAME, TG_OP, TG_TABLE_NAME,
-- TG_LEVEL, NEW, OLD.


-- 1.d. Проверка выполнения триггеров
-- Просмотр исходной таблицы
SELECT *
FROM "Nachislenie"
ORDER BY "id_начисления";


-- Точка сохранения перед проверками
SAVEPOINT test_triggers;


-- Проверка AFTER INSERT
INSERT INTO "Nachislenie"
(
    "id_начисления",
    "id_сотрудника",
    "id_вид_работы",
    "id_работы",
    "Дата_начисления",
    "Количество_часов",
    "Налог"
)
SELECT
    t.id,
    n."id_сотрудника",
    n."id_вид_работы",
    n."id_работы",
    n."Дата_начисления",
    t.hours,
    100
FROM
(
    SELECT *
    FROM "Nachislenie"
    ORDER BY "id_начисления"
    LIMIT 1
) n
CROSS JOIN
(
    VALUES (80001, 10), (80002, 20)
) AS t(id, hours)
RETURNING *;


-- Проверка BEFORE UPDATE
UPDATE "Nachislenie"
SET "Количество_часов" = "Количество_часов" + 1
WHERE "id_начисления" IN (80001, 80002)
RETURNING *;


-- Проверка INSTEAD OF DELETE
DELETE FROM v8_nachislenie
WHERE "id_начисления" = 80001
RETURNING *;


-- Проверка оставшейся записи
SELECT *
FROM "Nachislenie"
WHERE "id_начисления" IN (80001, 80002);


-- Отмена тестовых изменений
ROLLBACK TO SAVEPOINT test_triggers;


-- Проверка восстановления исходных данных
SELECT *
FROM "Nachislenie"
ORDER BY "id_начисления";


-- 1.e. Переименование и отключение триггера
ALTER TRIGGER trg8_before_update
ON "Nachislenie"
RENAME TO trg8_before_update_new;


-- Отключение
ALTER TABLE "Nachislenie"
DISABLE TRIGGER trg8_before_update_new;


-- Проверка состояния
SELECT tgname, tgenabled
FROM pg_trigger
WHERE tgname = 'trg8_before_update_new';


-- Проверка отключенного триггера
UPDATE "Nachislenie"
SET "Налог" = "Налог"
WHERE FALSE;


-- Включение триггера
ALTER TABLE "Nachislenie"
ENABLE TRIGGER trg8_before_update_new;


-- Проверка включенного триггера
UPDATE "Nachislenie"
SET "Налог" = "Налог"
WHERE FALSE;


-- 1.f. Удаление и восстановление триггера
DROP TRIGGER trg8_after_insert
ON "Nachislenie";


-- Проверка удаления
SELECT COUNT(*) AS "Количество триггеров"
FROM pg_trigger
WHERE tgname = 'trg8_after_insert';


-- Восстановление триггера
CREATE TRIGGER trg8_after_insert
AFTER INSERT ON "Nachislenie"
FOR EACH ROW
EXECUTE FUNCTION fn8_after_insert();


-- Итоговая проверка всех триггеров
SELECT
    tgname AS "Название триггера",
    tgenabled AS "Состояние"
FROM pg_trigger
WHERE tgname LIKE 'trg8_%'
ORDER BY tgname;


-- Сохранение созданных объектов
COMMIT;
