-- Лабораторная работа № 8. PostgreSQL. Триггеры
-- База из предыдущих работ, схема public. Для раздела 6 нужен суперпользователь.
-- Проверки с BEGIN и ROLLBACK запускай целиком, без незавершённых транзакций.
-- Сообщения RAISE NOTICE видны в pgAdmin на вкладке Messages.

-- 1. Подготовка к повторному запуску
DROP TRIGGER IF EXISTS trg8_before_update ON public."Nachislenie";
DROP TRIGGER IF EXISTS trg8_after_insert ON public."Nachislenie";
DROP TRIGGER IF EXISTS trg8_before_update_new ON public."Nachislenie";
-- Вместе с представлением удаляется его старый триггер.
DROP VIEW IF EXISTS public.v8_nachislenie;

-- В PostgreSQL INSTEAD OF создаётся на представлении.
CREATE VIEW public.v8_nachislenie AS
SELECT "id_начисления", "id_сотрудника", "Дата_начисления",
       "Количество_часов", "Налог"
FROM public."Nachislenie";

-- 2. Сначала создаём триггерные функции

-- 2.1. Одно сообщение перед всем оператором UPDATE.
CREATE OR REPLACE FUNCTION public.fn8_before_update()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE '%: % % на таблице %, уровень %, пользователь %',
        TG_NAME, TG_WHEN, TG_OP, TG_TABLE_NAME, TG_LEVEL, CURRENT_USER;
    -- Для FOR EACH STATEMENT результат функции игнорируется.
    RETURN NULL;
END;
$$;

-- 2.2. После вставки выводим данные каждой новой строки.
CREATE OR REPLACE FUNCTION public.fn8_after_insert()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE '%: % %, начисление №%, сотрудник №%, часов %, налог %',
        TG_NAME, TG_WHEN, TG_OP, NEW."id_начисления",
        NEW."id_сотрудника", NEW."Количество_часов", NEW."Налог";
    RETURN NEW;
END;
$$;

-- 2.3. Вместо удаления из представления удаляем запись из базовой таблицы.
CREATE OR REPLACE FUNCTION public.fn8_instead_delete()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    DELETE FROM public."Nachislenie"
    WHERE "id_начисления" = OLD."id_начисления";

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    RAISE NOTICE '%: % % через %, удалено начисление №%',
        TG_NAME, TG_WHEN, TG_OP, TG_TABLE_NAME, OLD."id_начисления";
    RETURN OLD;
END;
$$;

-- 3. Создание триггеров на разные события

-- 3.1. BEFORE на весь оператор, независимо от числа строк.
CREATE TRIGGER trg8_before_update
BEFORE UPDATE ON public."Nachislenie"
FOR EACH STATEMENT
EXECUTE FUNCTION public.fn8_before_update();

-- 3.2. AFTER для каждой добавленной строки.
CREATE TRIGGER trg8_after_insert
AFTER INSERT ON public."Nachislenie"
FOR EACH ROW
EXECUTE FUNCTION public.fn8_after_insert();

-- 3.3. INSTEAD OF для каждой удаляемой строки представления.
CREATE TRIGGER trg8_instead_delete
INSTEAD OF DELETE ON public.v8_nachislenie
FOR EACH ROW
EXECUTE FUNCTION public.fn8_instead_delete();

-- 4. Проверка. Используем две копии существующего начисления.
-- Для данных из ЛР №3 номера 80001 и 80002 свободны.
BEGIN;

-- При совпадении номеров или пустой таблице прерываем проверку.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM public."Nachislenie"
               WHERE "id_начисления" IN (80001, 80002)) THEN
        RAISE EXCEPTION 'Тестовые номера заняты. Выберите два свободных номера.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public."Nachislenie") THEN
        RAISE EXCEPTION 'Сначала заполните Nachislenie по ЛР №3.';
    END IF;
END;
$$;

-- 4.1. Один INSERT добавляет две строки. AFTER выдаёт два сообщения.
INSERT INTO public."Nachislenie"
    ("id_начисления", "id_сотрудника", "id_вид_работы", "id_работы",
     "Дата_начисления", "Количество_часов", "Налог")
SELECT t.id, n."id_сотрудника", n."id_вид_работы", n."id_работы",
       n."Дата_начисления", t.hours, 100
FROM (SELECT * FROM public."Nachislenie" ORDER BY "id_начисления" LIMIT 1) n
CROSS JOIN (VALUES (80001, 10), (80002, 20)) AS t(id, hours)
RETURNING *;

-- 4.2. Меняем две строки. BEFORE выдаёт одно сообщение.
UPDATE public."Nachislenie"
SET "Количество_часов" = "Количество_часов" + 1
WHERE "id_начисления" IN (80001, 80002)
RETURNING "id_начисления", "Количество_часов";

-- 4.3. Удаляем первую копию через представление.
DELETE FROM public.v8_nachislenie
WHERE "id_начисления" = 80001
RETURNING *;

-- В базовой таблице из двух копий осталась только 80002.
SELECT * FROM public."Nachislenie"
WHERE "id_начисления" IN (80001, 80002);

-- Отменяем только тестовые изменения данных.
ROLLBACK;

-- После отката ожидается 0 строк.
SELECT COUNT(*) AS "Осталось тестовых записей"
FROM public."Nachislenie"
WHERE "id_начисления" IN (80001, 80002);

-- 5. Изменение, отключение, удаление и восстановление

-- 5.1. Переименовываем BEFORE и отключаем его.
ALTER TRIGGER trg8_before_update ON public."Nachislenie"
RENAME TO trg8_before_update_new;

ALTER TABLE public."Nachislenie"
DISABLE TRIGGER trg8_before_update_new;

-- D означает, что триггер отключён.
SELECT tgname, tgenabled FROM pg_trigger
WHERE tgrelid = 'public."Nachislenie"'::regclass
  AND tgname = 'trg8_before_update_new';

-- Нет сообщения BEFORE. Условие исключает изменение реальных строк.
UPDATE public."Nachislenie" SET "Налог" = "Налог" WHERE FALSE;

-- 5.2. Включаем обратно. Даже при нуле строк появится одно сообщение.
ALTER TABLE public."Nachislenie"
ENABLE TRIGGER trg8_before_update_new;

UPDATE public."Nachislenie" SET "Налог" = "Налог" WHERE FALSE;

-- 5.3. Удаляем AFTER. Проверка должна вернуть 0.
DROP TRIGGER trg8_after_insert ON public."Nachislenie";

SELECT COUNT(*) AS "Найдено триггеров"
FROM pg_trigger
WHERE tgrelid = 'public."Nachislenie"'::regclass
  AND tgname = 'trg8_after_insert';

-- 5.4. Восстанавливаем AFTER той же командой.
CREATE TRIGGER trg8_after_insert
AFTER INSERT ON public."Nachislenie"
FOR EACH ROW
EXECUTE FUNCTION public.fn8_after_insert();

-- Итог: три обычных триггера. O означает обычный режим работы.
SELECT tgrelid::regclass AS "Объект", tgname AS "Триггер",
       tgenabled AS "Состояние", pg_get_triggerdef(oid) AS "Определение"
FROM pg_trigger
WHERE tgrelid IN ('public."Nachislenie"'::regclass, 'public.v8_nachislenie'::regclass)
  AND tgname LIKE 'trg8_%' AND NOT tgisinternal
ORDER BY tgname;

-- 6. Событийный триггер. Выполнять под суперпользователем PostgreSQL.
-- Весь блок выполняется в одной транзакции, чтобы триггер не мешал другим сеансам.
BEGIN;
DROP EVENT TRIGGER IF EXISTS evt8_create_table;

CREATE OR REPLACE FUNCTION public.fn8_create_table()
RETURNS event_trigger
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE NOTICE 'Событие: %, команда: %, пользователь: %',
        TG_EVENT, TG_TAG, CURRENT_USER;
END;
$$;

-- Срабатывает при завершении CREATE TABLE в текущей базе.
CREATE EVENT TRIGGER evt8_create_table
ON ddl_command_end
WHEN TAG IN ('CREATE TABLE')
EXECUTE FUNCTION public.fn8_create_table();

-- Проверка: сообщение ddl_command_end, CREATE TABLE.
CREATE TEMP TABLE lab8_test_on (id INTEGER) ON COMMIT DROP;

-- Отключаем и повторяем проверку. Второго сообщения нет.
ALTER EVENT TRIGGER evt8_create_table DISABLE;
CREATE TEMP TABLE lab8_test_off (id INTEGER) ON COMMIT DROP;

-- Проверяем состояние D. После COMMIT временные таблицы исчезнут.
SELECT evtname, evtevent, evtenabled, evttags
FROM pg_event_trigger
WHERE evtname = 'evt8_create_table';
COMMIT;
