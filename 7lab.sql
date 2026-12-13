-- Создаём временную копию таблицы начислений
DROP TABLE IF EXISTS lab7_n7_cursor_test;

CREATE TEMP TABLE lab7_n7_cursor_test AS
SELECT *
FROM "Nachislenie";

-- 1. СВЯЗАННЫЙ КУРСОР
DO $$
DECLARE
    c_simple SCROLL CURSOR FOR
        SELECT "id_начисления"
        FROM lab7_n7_cursor_test
        ORDER BY "id_начисления";

    v_id INTEGER;
    v_total INTEGER;
    v_i INTEGER;
BEGIN
    -- Считаем количество строк
    SELECT COUNT(*)
    INTO v_total
    FROM lab7_n7_cursor_test;

    -- Открываем курсор
    OPEN c_simple;

    v_i := 1;

    -- Перебираем строки
    WHILE v_i <= v_total LOOP

        -- Перемещаем курсор к предыдущей позиции
        MOVE ABSOLUTE (v_i - 1) FROM c_simple;

        -- Получаем следующую запись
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

        -- Получаем нужную запись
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
DO $$
DECLARE
    v_sql TEXT;
    v_sql_count TEXT;
    v_cursor REFCURSOR;
    v_row RECORD;

    v_min_hours INTEGER := 0;
    v_count INTEGER;

BEGIN
    
    -- 3.1. Динамический запрос с одной строкой результата
    v_sql_count :=
        'SELECT COUNT(*)
         FROM "Nachislenie"
         WHERE "Количество_часов" >= $1';

    -- Выполняем запрос и сохраняем результат в переменную
    EXECUTE v_sql_count
    INTO v_count
    USING v_min_hours;

    RAISE NOTICE 'Количество подходящих начислений: %', v_count;


    -- 3.2. Динамический запрос с несколькими строками
    -- Открываем несвязанный курсор
    v_sql :=
        'SELECT
            "id_начисления",
            "id_сотрудника",
            "Дата_начисления",
            "Количество_часов"
         FROM "Nachislenie"
         WHERE "Количество_часов" >= $1
         ORDER BY "id_начисления"';

    -- Открываем курсор для динамического запроса
    OPEN v_cursor FOR EXECUTE v_sql
    USING v_min_hours;

    -- Получаем записи по одной
    LOOP
        FETCH NEXT FROM v_cursor INTO v_row;

        EXIT WHEN NOT FOUND;

        RAISE NOTICE
            'ID начисления=%, сотрудник=%, дата=%, часы=%',
            v_row."id_начисления",
            v_row."id_сотрудника",
            v_row."Дата_начисления",
            v_row."Количество_часов";
    END LOOP;

    -- Закрываем курсор
    CLOSE v_cursor;

END;
$$;


-- 4. PREPARE
-- 4.1. Подготовленный запрос INSERT
-- Создаём временную таблицу для проверки INSERT
DROP TABLE IF EXISTS lab7_prepare_test;

CREATE TEMP TABLE lab7_prepare_test (
    id INTEGER,
    name TEXT,
    active BOOLEAN,
    amount NUMERIC
);

-- Подготавливаем запрос с четырьмя параметрами
PREPARE lab7_insert_plan (
    INTEGER,
    TEXT,
    BOOLEAN,
    NUMERIC
) AS
INSERT INTO lab7_prepare_test
VALUES ($1, $2, $3, $4);

-- Выполняем подготовленный запрос
EXECUTE lab7_insert_plan(
    1,
    'Hunter Valley',
    TRUE,
    200.00
);

-- Проверяем добавленную запись
SELECT *
FROM lab7_prepare_test;

-- Освобождаем подготовленный запрос
DEALLOCATE lab7_insert_plan;


-- 4.2. Подготовленный запрос SELECT
PREPARE lab7_select_plan (
    INTEGER,
    DATE
) AS
SELECT
    s."ФИО",
    n."id_начисления",
    n."Дата_начисления",
    n."Количество_часов",
    n."Налог"
FROM "Sotrudnik" s
JOIN "Nachislenie" n
    ON s."id_сотрудника" = n."id_сотрудника"
WHERE s."id_сотрудника" = $1
  AND n."Дата_начисления" = $2;

-- Выполняем запрос для сотрудника с ID 1
EXECUTE lab7_select_plan(
    1,
    DATE '2023-04-01'
);

-- Освобождаем подготовленный запрос
DEALLOCATE lab7_select_plan;
