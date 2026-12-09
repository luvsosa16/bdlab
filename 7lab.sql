-- ============================================================
-- ПОДГОТОВКА
-- Создаём временную копию таблицы начислений
-- Исходная таблица Nachislenie не изменяется
DROP TABLE IF EXISTS pg_temp.lab7_n7_cursor_test;

CREATE TEMP TABLE lab7_n7_cursor_test AS
SELECT *
FROM "Nachislenie";


-- 1. СВЯЗАННЫЙ КУРСОР
-- Чётные строки изменяем, нечётные удаляем
-- Для перемещения используем MOVE
DO $$
DECLARE
    -- Курсор связан с обычным SELECT-запросом
    c_simple SCROLL CURSOR FOR
        SELECT "id_начисления"
        FROM lab7_n7_cursor_test
        ORDER BY "id_начисления";

    v_id INTEGER;
    v_total INTEGER;
    v_i INTEGER;
BEGIN
    -- Получаем количество строк
    SELECT COUNT(*)
    INTO v_total
    FROM lab7_n7_cursor_test;

    -- Открываем курсор
    OPEN c_simple;

    v_i := 1;

    -- Перебираем строки курсора
    WHILE v_i <= v_total LOOP

        -- Перемещаем курсор к нужной позиции
        MOVE ABSOLUTE (v_i - 1) FROM c_simple;

        -- Получаем текущую строку
        FETCH NEXT FROM c_simple INTO v_id;

        EXIT WHEN NOT FOUND;

        IF v_i % 2 = 0 THEN

            -- Чётную строку изменяем
            UPDATE lab7_n7_cursor_test
            SET "Количество_часов" =
                COALESCE("Количество_часов", 0) + 1
            WHERE "id_начисления" = v_id;

            RAISE NOTICE 'Изменена строка с ID %', v_id;

        ELSE

            -- Нечётную строку удаляем
            DELETE FROM lab7_n7_cursor_test
            WHERE "id_начисления" = v_id;

            RAISE NOTICE 'Удалена строка с ID %', v_id;

        END IF;

        v_i := v_i + 1;

    END LOOP;

    -- Закрываем курсор
    CLOSE c_simple;

END;
$$;


-- Проверяем результат первого задания
SELECT *
FROM lab7_n7_cursor_test
ORDER BY "id_начисления";


-- 2. ПАРАМЕТРИЧЕСКИЙ КУРСОР
-- Выводим пятую с конца запись
-- Для перемещения используем FETCH
DO $$
DECLARE
    v_min_hours INTEGER := 0;
    v_count INTEGER;
    v_position INTEGER;
    v_row RECORD;

    -- Курсор с входным параметром
    c_param SCROLL CURSOR (p_min_hours INTEGER) FOR
        SELECT
            "id_начисления",
            "id_сотрудника",
            "id_вид_работы",
            "Дата_начисления",
            "Количество_часов",
            "Налог"
        FROM "Nachislenie"
        WHERE "Количество_часов" >= p_min_hours
        ORDER BY "id_начисления";

BEGIN

    -- Считаем количество подходящих записей
    SELECT COUNT(*)
    INTO v_count
    FROM "Nachislenie"
    WHERE "Количество_часов" >= v_min_hours;

    -- Открываем курсор и передаём параметр
    OPEN c_param(v_min_hours);

    IF v_count >= 5 THEN

        -- Определяем позицию пятой записи с конца
        v_position := v_count - 4;

        -- Получаем запись по её абсолютной позиции
        FETCH ABSOLUTE v_position
        FROM c_param
        INTO v_row;

        IF FOUND THEN
            RAISE NOTICE
                'Пятая с конца запись: ID=%, сотрудник=%, вид работы=%, дата=%, часы=%, налог=%',
                v_row."id_начисления",
                v_row."id_сотрудника",
                v_row."id_вид_работы",
                v_row."Дата_начисления",
                v_row."Количество_часов",
                v_row."Налог";
        END IF;

    ELSE

        RAISE NOTICE 'В таблице меньше пяти подходящих записей';

    END IF;

    -- Закрываем курсор
    CLOSE c_param;

END;
$$;


-- 3. НЕСВЯЗАННЫЙ КУРСОР
-- Динамический SQL с использованием PREPARE
DO $$
DECLARE
    v_sql TEXT;
    v_cursor REFCURSOR;
    v_row RECORD;
BEGIN

    -- Формируем динамический запрос
    v_sql := '
        SELECT
            "id_начисления",
            "id_сотрудника",
            "Дата_начисления",
            "Количество_часов"
        FROM "Nachislenie"
        ORDER BY "id_начисления"
    ';

    -- Открываем курсор для динамического запроса
    OPEN v_cursor FOR EXECUTE v_sql;

    -- Получаем строки по одной
    LOOP
        FETCH NEXT FROM v_cursor INTO v_row;

        EXIT WHEN NOT FOUND;

        RAISE NOTICE
            'ID: %, сотрудник: %, дата: %, часы: %',
            v_row."id_начисления",
            v_row."id_сотрудника",
            v_row."Дата_начисления",
            v_row."Количество_часов";
    END LOOP;

    -- Закрываем курсор
    CLOSE v_cursor;

END;
$$;


-- 4. ДОПОЛНИТЕЛЬНО: PREPARE
-- Пример подготовленного запроса по первой ссылке
PREPARE lab7_prepared_query (INTEGER) AS
SELECT *
FROM "Nachislenie"
WHERE "id_сотрудника" = $1;

-- Выполняем подготовленный запрос
EXECUTE lab7_prepared_query(1);

-- Удаляем подготовленный запрос
DEALLOCATE lab7_prepared_query;
