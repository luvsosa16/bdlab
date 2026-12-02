-- ============================================================
-- ЛАБОРАТОРНАЯ РАБОТА №6
-- ТЕМА: ФУНКЦИИ И ПРОЦЕДУРЫ
-- ============================================================


-- ============================================================
-- 0. УДАЛЕНИЕ СТАРЫХ ВЕРСИЙ ФУНКЦИЙ И ПРОЦЕДУР
-- ============================================================

DROP PROCEDURE IF EXISTS "pr_v6_PokazatSrednyuyuZP"();

DROP FUNCTION IF EXISTS "fn_v6_MaxLgotPercent"();
DROP FUNCTION IF EXISTS "fn_v6_MaxLgotPercentNew"();
DROP FUNCTION IF EXISTS "fn_v6_SotrudnikPoID"(INTEGER);
DROP FUNCTION IF EXISTS "fn_v6_StatistikaMesyaca"(DATE);
DROP FUNCTION IF EXISTS "fn_v6_NachisleniyaSotrudnika"(INTEGER);
DROP FUNCTION IF EXISTS "fn_v6_SotrudnikMaxLgota"();
DROP FUNCTION IF EXISTS "fn_v6_MesyacMaxRabot"();
DROP FUNCTION IF EXISTS "fn_v6_SrednyayaZPPoMesyacam"();
DROP FUNCTION IF EXISTS "fn_v6_MinVyplatyPoVidam"();
DROP FUNCTION IF EXISTS "fn_v6_MinStazhPoVidam"();


-- ============================================================
-- 1. ФУНКЦИЯ БЕЗ ВХОДНЫХ ПАРАМЕТРОВ, СКАЛЯРНЫЙ РЕЗУЛЬТАТ
-- Определяем максимальный процент льготы
-- ============================================================

CREATE FUNCTION "fn_v6_MaxLgotPercent"()
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
DECLARE
    v_max_percent NUMERIC;
BEGIN
    SELECT MAX("Процент_льготы")
    INTO v_max_percent
    FROM "TipOsvobozhdenia";

    RETURN COALESCE(v_max_percent, 0);
END;
$$;


-- Проверка первой функции
SELECT "fn_v6_MaxLgotPercent"();


-- ============================================================
-- 2. ФУНКЦИЯ СО СКАЛЯРНЫМ АРГУМЕНТОМ,
-- ВОЗВРАЩАЮЩАЯ ТИП СУЩЕСТВУЮЩЕЙ ТАБЛИЦЫ
-- Получаем сотрудника по его ID
-- ============================================================

CREATE FUNCTION "fn_v6_SotrudnikPoID"(p_id INTEGER)
RETURNS "Sotrudnik"
LANGUAGE plpgsql
AS $$
DECLARE
    v_sotrudnik "Sotrudnik";
BEGIN
    SELECT *
    INTO STRICT v_sotrudnik
    FROM "Sotrudnik"
    WHERE "id_сотрудника" = p_id;

    RETURN v_sotrudnik;

EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE NOTICE 'Сотрудник с таким ID не найден';
        RETURN NULL;
END;
$$;


-- Проверка второй функции
SELECT * FROM "fn_v6_SotrudnikPoID"(1);


-- ============================================================
-- 3. ФУНКЦИЯ С OUT-ПАРАМЕТРАМИ
-- Получаем количество начислений и среднюю зарплату за месяц
-- Средняя зарплата рассчитывается после вычета налога
-- ============================================================

CREATE FUNCTION "fn_v6_StatistikaMesyaca"(
    IN p_month DATE,
    OUT p_count BIGINT,
    OUT p_average_salary NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    -- Считаем количество начислений за выбранный месяц
    SELECT COUNT(*)
    INTO p_count
    FROM "Nachislenie" n
    WHERE DATE_TRUNC('month', n."Дата_начисления") =
          DATE_TRUNC('month', p_month);

    -- Считаем среднюю чистую зарплату сотрудников
    SELECT COALESCE(AVG(employee_salary.net_salary), 0)
    INTO p_average_salary
    FROM (
        SELECT
            n."id_сотрудника",
            SUM(
                r."Сумма_выплаты" -
                r."Сумма_налога"::NUMERIC
            ) AS net_salary
        FROM "Nachislenie" n
        JOIN "v4_RaschetOplaty" r
            ON r."id_начисления" = n."id_начисления"
        WHERE DATE_TRUNC('month', n."Дата_начисления") =
              DATE_TRUNC('month', p_month)
        GROUP BY n."id_сотрудника"
    ) AS employee_salary;
END;
$$;


-- Проверка третьей функции
SELECT * FROM "fn_v6_StatistikaMesyaca"('2023-04-01');


-- ============================================================
-- 4. ФУНКЦИЯ С RETURNS TABLE
-- Выводим все начисления выбранного сотрудника
-- ============================================================

CREATE FUNCTION "fn_v6_NachisleniyaSotrudnika"(p_id INTEGER)
RETURNS TABLE (
    "id_начисления" INTEGER,
    "Дата_начисления" DATE,
    "Сумма_выплаты" NUMERIC,
    "Сумма_налога" DOUBLE PRECISION
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        n."id_начисления",
        n."Дата_начисления",
        r."Сумма_выплаты",
        r."Сумма_налога"
    FROM "Nachislenie" n
    JOIN "v4_RaschetOplaty" r
        ON r."id_начисления" = n."id_начисления"
    WHERE n."id_сотрудника" = p_id;

    IF NOT FOUND THEN
        RAISE NOTICE 'У сотрудника нет начислений';
    END IF;
END;
$$;


-- Проверка четвертой функции
SELECT * FROM "fn_v6_NachisleniyaSotrudnika"(1);


-- ============================================================
-- 5. ИНДИВИДУАЛЬНОЕ ЗАДАНИЕ
-- Определяем сотрудника с наибольшим процентом льготы
-- ============================================================

CREATE FUNCTION "fn_v6_SotrudnikMaxLgota"()
RETURNS TABLE (
    "id_сотрудника" INTEGER,
    "ФИО" VARCHAR,
    "Процент_льготы" NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    SELECT
        s."id_сотрудника",
        s."ФИО"::VARCHAR,
        t."Процент_льготы"::NUMERIC
    FROM "Sotrudnik" s
    JOIN "TipOsvobozhdenia" t
        ON s."id_тип_освобождения" =
           t."id_тип_освобождения"
    WHERE t."Процент_льготы" = (
        SELECT MAX("Процент_льготы")
        FROM "TipOsvobozhdenia"
    );
END;
$$;


-- Проверка пятой функции
SELECT * FROM "fn_v6_SotrudnikMaxLgota"();


-- ============================================================
-- 6. ИНДИВИДУАЛЬНОЕ ЗАДАНИЕ
-- Определяем месяц, в котором выполнено больше всего работ
-- ============================================================

CREATE FUNCTION "fn_v6_MesyacMaxRabot"()
RETURNS TABLE (
    "Месяц" DATE,
    "Количество_работ" BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    WITH "KolichestvoRabot" AS (
        SELECT
            DATE_TRUNC(
                'month',
                n."Дата_начисления"
            )::DATE AS month_date,
            COUNT(DISTINCT n."id_работы") AS work_count
        FROM "Nachislenie" n
        GROUP BY DATE_TRUNC(
            'month',
            n."Дата_начисления"
        )::DATE
    )
    SELECT
        k.month_date,
        k.work_count
    FROM "KolichestvoRabot" k
    WHERE k.work_count = (
        SELECT MAX(k2.work_count)
        FROM "KolichestvoRabot" k2
    );
END;
$$;


-- Проверка шестой функции
SELECT * FROM "fn_v6_MesyacMaxRabot"();


-- ============================================================
-- 7. ИНДИВИДУАЛЬНОЕ ЗАДАНИЕ
-- Определяем среднюю зарплату за каждый месяц
-- Зарплата рассчитывается после вычета налога
-- Используется цикл FOR
-- ============================================================

CREATE FUNCTION "fn_v6_SrednyayaZPPoMesyacam"()
RETURNS TABLE (
    "Месяц" DATE,
    "Средняя_зарплата" NUMERIC
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_month DATE;
    v_has_data BOOLEAN := FALSE;
BEGIN
    -- Перебираем все месяцы, за которые есть начисления
    FOR v_month IN
        SELECT DISTINCT
            DATE_TRUNC(
                'month',
                n."Дата_начисления"
            )::DATE
        FROM "Nachislenie" n
        ORDER BY 1
    LOOP
        -- Рассчитываем среднюю зарплату за месяц
        RETURN QUERY
        SELECT
            v_month,
            COALESCE(AVG(employee_salary.net_salary), 0)
        FROM (
            SELECT
                n."id_сотрудника",
                SUM(
                    r."Сумма_выплаты" -
                    r."Сумма_налога"::NUMERIC
                ) AS net_salary
            FROM "Nachislenie" n
            JOIN "v4_RaschetOplaty" r
                ON r."id_начисления" = n."id_начисления"
            WHERE DATE_TRUNC(
                'month',
                n."Дата_начисления"
            )::DATE = v_month
            GROUP BY n."id_сотрудника"
        ) AS employee_salary;

        v_has_data := TRUE;
    END LOOP;

    IF NOT v_has_data THEN
        RAISE NOTICE 'Начислений в базе данных нет';
    END IF;
END;
$$;


-- Проверка седьмой функции
SELECT * FROM "fn_v6_SrednyayaZPPoMesyacam"();


-- ============================================================
-- 8. ИНДИВИДУАЛЬНОЕ ЗАДАНИЕ
-- Определяем виды работ с наименьшими выплатами в каждом месяце
-- ============================================================

CREATE FUNCTION "fn_v6_MinVyplatyPoVidam"()
RETURNS TABLE (
    "Месяц" DATE,
    "id_вид_работы" INTEGER,
    "Общая_сумма_выплат" NUMERIC
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    WITH "Vyplaty" AS (
        SELECT
            DATE_TRUNC(
                'month',
                n."Дата_начисления"
            )::DATE AS month_date,
            n."id_вид_работы" AS work_type_id,
            SUM(r."Сумма_выплаты") AS total_payment
        FROM "Nachislenie" n
        JOIN "v4_RaschetOplaty" r
            ON r."id_начисления" = n."id_начисления"
        GROUP BY
            DATE_TRUNC(
                'month',
                n."Дата_начисления"
            )::DATE,
            n."id_вид_работы"
    ),
    "Rejting" AS (
        SELECT
            v.month_date,
            v.work_type_id,
            v.total_payment,
            RANK() OVER (
                PARTITION BY v.month_date
                ORDER BY v.total_payment ASC
            ) AS payment_rank
        FROM "Vyplaty" v
    )
    SELECT
        r.month_date,
        r.work_type_id,
        r.total_payment
    FROM "Rejting" r
    WHERE r.payment_rank = 1;
END;
$$;


-- Проверка восьмой функции
SELECT * FROM "fn_v6_MinVyplatyPoVidam"();


-- ============================================================
-- 9. ИНДИВИДУАЛЬНОЕ ЗАДАНИЕ
-- Определяем сотрудников с наименьшим стажем по каждому виду работ
-- ============================================================

CREATE FUNCTION "fn_v6_MinStazhPoVidam"()
RETURNS TABLE (
    "id_вид_работы" INTEGER,
    "id_сотрудника" INTEGER,
    "ФИО" VARCHAR,
    "Дата_устройства" DATE,
    "Стаж" INTERVAL
)
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN QUERY
    WITH "Stazh" AS (
        SELECT DISTINCT
            n."id_вид_работы",
            s."id_сотрудника",
            s."ФИО"::VARCHAR AS employee_name,
            s."Дата_устройства"::DATE AS hire_date,
            AGE(CURRENT_DATE, s."Дата_устройства") AS work_experience,
            RANK() OVER (
                PARTITION BY n."id_вид_работы"
                ORDER BY s."Дата_устройства" DESC
            ) AS experience_rank
        FROM "Nachislenie" n
        JOIN "Sotrudnik" s
            ON n."id_сотрудника" = s."id_сотрудника"
    )
    SELECT
        st."id_вид_работы",
        st."id_сотрудника",
        st.employee_name,
        st.hire_date,
        st.work_experience
    FROM "Stazh" st
    WHERE st.experience_rank = 1;
END;
$$;


-- Проверка девятой функции
SELECT * FROM "fn_v6_MinStazhPoVidam"();


-- ============================================================
-- 10. СОЗДАНИЕ ПРОЦЕДУРЫ
-- Процедура выводит среднюю зарплату по месяцам
-- ============================================================

CREATE PROCEDURE "pr_v6_PokazatSrednyuyuZP"()
LANGUAGE plpgsql
AS $$
DECLARE
    v_row RECORD;
BEGIN
    -- Перебираем результат функции по средней зарплате
    FOR v_row IN
        SELECT *
        FROM "fn_v6_SrednyayaZPPoMesyacam"()
    LOOP
        RAISE NOTICE
            'Месяц: %, средняя зарплата после налога: %',
            v_row."Месяц",
            v_row."Средняя_зарплата";
    END LOOP;
END;
$$;


-- Проверка процедуры
CALL "pr_v6_PokazatSrednyuyuZP"();


-- ============================================================
-- 11. ПЕРЕИМЕНОВАНИЕ ФУНКЦИИ
-- ============================================================

ALTER FUNCTION "fn_v6_MaxLgotPercent"()
RENAME TO "fn_v6_MaxLgotPercentNew";


-- Проверка функции после переименования
SELECT "fn_v6_MaxLgotPercentNew"();


-- ============================================================
-- 12. УДАЛЕНИЕ ФУНКЦИИ
-- ============================================================

DROP FUNCTION "fn_v6_SotrudnikPoID"(INTEGER);


-- ============================================================
-- КОНЕЦ ЛАБОРАТОРНОЙ РАБОТЫ №6
-- ============================================================
