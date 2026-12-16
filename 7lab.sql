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
    v_cursor REFCURSOR;
    v_min_hours INTEGER := 10;
    v_count INTEGER;
    v_position INTEGER;
    v_row RECORD;
    v_sql TEXT;
BEGIN
    -- Запрос с параметром $1
    v_sql := '
        SELECT
            "id_начисления",
            "id_сотрудника",
            "Дата_начисления",
            "Количество_часов",
            "Налог"
        FROM "Nachislenie"
        WHERE "Количество_часов" >= $1
        ORDER BY "id_начисления"
    ';

    -- Считаем количество подходящих записей
    EXECUTE '
        SELECT COUNT(*)
        FROM "Nachislenie"
        WHERE "Количество_часов" >= $1
    '
    INTO v_count
    USING v_min_hours;

    -- Открываем курсор и передаём значение для $1
    OPEN v_cursor FOR EXECUTE v_sql USING v_min_hours;

    IF v_count >= 5 THEN
        v_position := v_count - 4;

        -- Получаем пятую запись с конца
        FETCH ABSOLUTE v_position FROM v_cursor INTO v_row;

        IF FOUND THEN
            RAISE NOTICE 'Пятая запись с конца: ID = %, сотрудник = %, дата = %, часы = %, налог = %',
                v_row."id_начисления",
                v_row."id_сотрудника",
                v_row."Дата_начисления",
                v_row."Количество_часов",
                v_row."Налог";
        END IF;
    ELSE
        RAISE NOTICE 'Найдено меньше пяти подходящих записей';
    END IF;

    CLOSE v_cursor;
END;
$$;


-- 3. НЕСВЯЗАННЫЙ КУРСОР
DO $$
DECLARE
    v_cursor REFCURSOR;
    v_row RECORD;

    -- Название таблицы
    v_table_name TEXT := 'Nachislenie';

    -- Названия столбцов
    v_id_column TEXT := 'id_начисления';
    v_hours_column TEXT := 'Количество_часов';
    v_employee_column TEXT := 'id_сотрудника';

    -- Значение параметра
    v_min_hours INTEGER := 10;

    -- Строка динамического SQL
    v_sql TEXT;
BEGIN
    -- Формируем запрос из переменных
    v_sql := format(
        'SELECT %I, %I, %I
         FROM %I
         WHERE %I >= $1
         ORDER BY %I',
        v_id_column,
        v_employee_column,
        v_hours_column,
        v_table_name,
        v_hours_column,
        v_id_column
    );

    RAISE NOTICE 'Выполняемый запрос: %', v_sql;

    -- Открываем курсор для динамического запроса
    OPEN v_cursor FOR EXECUTE v_sql USING v_min_hours;

    LOOP
        FETCH NEXT FROM v_cursor INTO v_row;
        EXIT WHEN NOT FOUND;

        RAISE NOTICE 'ID = %, сотрудник = %, часы = %',
            v_row."id_начисления",
            v_row."id_сотрудника",
            v_row."Количество_часов";
    END LOOP;

    CLOSE v_cursor;
END;
$$;
