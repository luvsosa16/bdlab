-- 1. СВЯЗАННЫЙ КУРСОР
-- Перемещение MOVE, изменение четных строк
-- и удаление нечетных строк

-- Создаем временную копию таблицы начислений
DROP TABLE IF EXISTS lab7_nachislenie;

CREATE TEMP TABLE lab7_nachislenie AS
SELECT *
FROM "Nachislenie";


DO $$
DECLARE
    -- Объявляем курсор для простого запроса
    c_simple CURSOR FOR
        SELECT
            "id_начисления",
            "Количество_часов"
        FROM lab7_nachislenie
        ORDER BY "id_начисления";

    v_row RECORD;
    v_counter INTEGER := 0;
    v_step INTEGER := 1;
    v_moved INTEGER;
BEGIN
    -- Открываем курсор
    OPEN c_simple;

    LOOP
        -- Перемещаем курсор
        MOVE FORWARD v_step FROM c_simple;

        -- Получаем количество перемещенных строк
        GET DIAGNOSTICS v_moved = ROW_COUNT;

        -- Проверяем, удалось ли переместиться
        IF v_moved < v_step THEN
            EXIT;
        END IF;

        -- Получаем текущую строку
        FETCH PRIOR FROM c_simple INTO v_row;

        EXIT WHEN NOT FOUND;

        v_counter := v_counter + 1;

        -- Нечетные строки удаляем
        IF v_counter % 2 = 1 THEN

            DELETE FROM lab7_nachislenie
            WHERE "id_начисления" = v_row."id_начисления";

            RAISE NOTICE
                'Удалена нечетная строка: %',
                v_row."id_начисления";

        -- Четные строки изменяем
        ELSE

            UPDATE lab7_nachislenie
            SET "Количество_часов" =
                "Количество_часов" + 1
            WHERE "id_начисления" = v_row."id_начисления";

            RAISE NOTICE
                'Изменена четная строка: %',
                v_row."id_начисления";

        END IF;

        -- После первой строки перемещаемся на две позиции
        v_step := 2;

    END LOOP;

    -- Закрываем курсор
    CLOSE c_simple;

    RAISE NOTICE 'Обработка строк завершена';
END;
$$;


-- Проверяем результат первого задания
SELECT *
FROM lab7_nachislenie
ORDER BY "id_начисления";



-- 2. СВЯЗАННЫЙ ПАРАМЕТРИЧЕСКИЙ КУРСОР
-- Получение данных из пятой строки с конца
-- Используем FETCH
DO $$
DECLARE
    -- Объявляем параметрический курсор
    c_param CURSOR (p_start_date DATE) FOR
        SELECT
            "id_начисления",
            "id_сотрудника",
            "id_вид_работы",
            "id_работы",
            "Дата_начисления",
            "Количество_часов",
            "Налог"
        FROM "Nachislenie"
        WHERE "Дата_начисления" >= p_start_date
        ORDER BY
            "Дата_начисления",
            "id_начисления";

    v_row RECORD;
BEGIN
    -- Открываем курсор с параметром
    OPEN c_param(DATE '2023-01-01');

    -- Получаем пятую строку с конца
    FETCH ABSOLUTE -5 FROM c_param INTO v_row;

    IF FOUND THEN

        RAISE NOTICE 'Пятая строка с конца:';
        RAISE NOTICE 'ID начисления: %',
            v_row."id_начисления";
        RAISE NOTICE 'ID сотрудника: %',
            v_row."id_сотрудника";
        RAISE NOTICE 'ID вида работы: %',
            v_row."id_вид_работы";
        RAISE NOTICE 'ID работы: %',
            v_row."id_работы";
        RAISE NOTICE 'Дата начисления: %',
            v_row."Дата_начисления";
        RAISE NOTICE 'Количество часов: %',
            v_row."Количество_часов";
        RAISE NOTICE 'Налог: %',
            v_row."Налог";

    ELSE

        RAISE NOTICE
            'В таблице недостаточно строк для получения пятой с конца';

    END IF;

    -- Закрываем курсор
    CLOSE c_param;
END;
$$;


-- 3. НЕСВЯЗАННЫЙ КУРСОР
-- Открытие для динамически создаваемого запроса
DO $$
DECLARE
    -- Объявляем несвязанный курсор
    c_dynamic REFCURSOR;

    v_row RECORD;

    -- Условие динамического запроса
    v_min_hours INTEGER := 30;
BEGIN
    -- Открываем курсор для динамического запроса
    OPEN c_dynamic FOR EXECUTE
        'SELECT
            "id_начисления",
            "id_сотрудника",
            "Дата_начисления",
            "Количество_часов",
            "Налог"
         FROM "Nachislenie"
         WHERE "Количество_часов" >= $1
         ORDER BY "Дата_начисления"'
    USING v_min_hours;

    RAISE NOTICE
        'Начисления, в которых отработано не менее % часов:',
        v_min_hours;

    -- Получаем строки из курсора
    LOOP
        FETCH NEXT FROM c_dynamic INTO v_row;

        EXIT WHEN NOT FOUND;

        RAISE NOTICE
            'Начисление: %, сотрудник: %, дата: %, часы: %, налог: %',
            v_row."id_начисления",
            v_row."id_сотрудника",
            v_row."Дата_начисления",
            v_row."Количество_часов",
            v_row."Налог";
    END LOOP;

    -- Закрываем курсор
    CLOSE c_dynamic;

    RAISE NOTICE 'Работа с динамическим курсором завершена';
END;
$$;
