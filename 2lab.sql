CREATE TABLE &quot;StavkaZaChas&quot; (
&quot;id_ставки&quot; INTEGER NOT NULL,
&quot;Нижняя_граница&quot; FLOAT(53) NOT NULL,
&quot;Верхняя_граница&quot; FLOAT(53) NOT NULL,
PRIMARY KEY (&quot;id_ставки&quot;)
);

CREATE TABLE &quot;TipOsvobozhdenia&quot; (
&quot;id_тип_освобождения&quot; INTEGER NOT NULL,
&quot;Название&quot; VARCHAR(255) NOT NULL,
&quot;Процент_льготы&quot; FLOAT(53) NOT NULL,
&quot;Тип_льготы&quot; VARCHAR(255) NOT NULL,
PRIMARY KEY (&quot;id_тип_освобождения&quot;)
);

CREATE TABLE &quot;Dolzhnost&quot; (
&quot;id_должности&quot; INTEGER NOT NULL,
&quot;Наименование&quot; VARCHAR(255) NOT NULL,
PRIMARY KEY (&quot;id_должности&quot;)
);

CREATE TABLE &quot;Sotrudnik&quot; (
&quot;id_сотрудника&quot; INTEGER NOT NULL,
&quot;id_должности&quot; INTEGER NOT NULL,
&quot;id_тип_освобождения&quot; INTEGER NOT NULL,
&quot;ФИО&quot; VARCHAR(255) NOT NULL,
&quot;Адрес&quot; VARCHAR(255) NOT NULL,
&quot;Телефон&quot; VARCHAR(255) NOT NULL,
&quot;Дата_рождения&quot; DATE NOT NULL,
&quot;Дата_устройства&quot; DATE NOT NULL,
PRIMARY KEY (&quot;id_сотрудника&quot;)
);

CREATE TABLE &quot;CompletedWork&quot; (
&quot;id_работы&quot; INTEGER NOT NULL,
&quot;Отчет&quot; VARCHAR(255) NOT NULL,
&quot;Анализ_данных&quot; VARCHAR(255) NOT NULL,
PRIMARY KEY (&quot;id_работы&quot;)
);

CREATE TABLE &quot;WorkType&quot; (
&quot;id_вид_работы&quot; INTEGER NOT NULL,
&quot;id_ставки&quot; INTEGER NOT NULL,
&quot;Описание&quot; VARCHAR(255) NOT NULL,
PRIMARY KEY (&quot;id_вид_работы&quot;)
);

CREATE TABLE &quot;Nachislenie&quot; (
&quot;id_начисления&quot; INTEGER NOT NULL,
&quot;id_сотрудника&quot; INTEGER NOT NULL,
&quot;id_вид_работы&quot; INTEGER NOT NULL,
&quot;id_работы&quot; INTEGER NOT NULL,
&quot;Дата_начисления&quot; DATE NOT NULL,
&quot;Количество_часов&quot; FLOAT(53) NOT NULL,
&quot;Налог&quot; FLOAT(53) NOT NULL,
PRIMARY KEY (&quot;id_начисления&quot;)
);

-- Внешние ключи
ALTER TABLE &quot;WorkType&quot;
ADD CONSTRAINT &quot;worktype_id_ставки_foreign&quot;
FOREIGN KEY (&quot;id_ставки&quot;)
REFERENCES &quot;StavkaZaChas&quot; (&quot;id_ставки&quot;);

ALTER TABLE &quot;Sotrudnik&quot;
ADD CONSTRAINT &quot;sotrudnik_id_должности_foreign&quot;
FOREIGN KEY (&quot;id_должности&quot;)
REFERENCES &quot;Dolzhnost&quot; (&quot;id_должности&quot;);

ALTER TABLE &quot;Sotrudnik&quot;
ADD CONSTRAINT &quot;sotrudnik_id_тип_освобождения_foreign&quot;
FOREIGN KEY (&quot;id_тип_освобождения&quot;)
REFERENCES &quot;TipOsvobozhdenia&quot; (&quot;id_тип_освобождения&quot;);

ALTER TABLE &quot;Nachislenie&quot;
ADD CONSTRAINT &quot;nachislenie_id_сотрудника_foreign&quot;
FOREIGN KEY (&quot;id_сотрудника&quot;)
REFERENCES &quot;Sotrudnik&quot; (&quot;id_сотрудника&quot;);

ALTER TABLE &quot;Nachislenie&quot;
ADD CONSTRAINT &quot;nachislenie_id_вид_работы_foreign&quot;
FOREIGN KEY (&quot;id_вид_работы&quot;)
REFERENCES &quot;WorkType&quot; (&quot;id_вид_работы&quot;);

ALTER TABLE &quot;Nachislenie&quot;
ADD CONSTRAINT &quot;nachislenie_id_работы_foreign&quot;
FOREIGN KEY (&quot;id_работы&quot;)
REFERENCES &quot;CompletedWork&quot; (&quot;id_работы&quot;);

-- Доп ограничения
-- NOT NULL
ALTER TABLE &quot;Sotrudnik&quot;
ALTER COLUMN &quot;ФИО&quot; SET NOT NULL;

ALTER TABLE &quot;Sotrudnik&quot;
ALTER COLUMN &quot;Телефон&quot; SET NOT NULL;

ALTER TABLE &quot;Nachislenie&quot;
ALTER COLUMN &quot;Количество_часов&quot; SET NOT NULL;

ALTER TABLE &quot;Nachislenie&quot;
ALTER COLUMN &quot;Налог&quot; SET NOT NULL;

-- UNIQUE
ALTER TABLE &quot;Sotrudnik&quot;
ADD CONSTRAINT &quot;uq_sotrudnik_telefon&quot;
UNIQUE (&quot;Телефон&quot;);

ALTER TABLE &quot;Dolzhnost&quot;
ADD CONSTRAINT &quot;uq_dolzhnost_naimenovanie&quot;
UNIQUE (&quot;Наименование&quot;);

-- CHECK
ALTER TABLE &quot;StavkaZaChas&quot;
ADD CONSTRAINT &quot;chk_stavka_granitsy&quot;
CHECK (
&quot;Нижняя_граница&quot; &gt;= 0
AND &quot;Верхняя_граница&quot; &gt; &quot;Нижняя_граница&quot;
);

ALTER TABLE &quot;TipOsvobozhdenia&quot;
ADD CONSTRAINT &quot;chk_procent_lgoty&quot;
CHECK (
&quot;Процент_льготы&quot; &gt;= 0
AND &quot;Процент_льготы&quot; &lt;= 100
);

ALTER TABLE &quot;Nachislenie&quot;

ADD CONSTRAINT &quot;chk_kolichestvo_chasov&quot;
CHECK (&quot;Количество_часов&quot; &gt; 0);

ALTER TABLE &quot;Nachislenie&quot;
ADD CONSTRAINT &quot;chk_nalog&quot;
CHECK (&quot;Налог&quot; &gt;= 0);

-- DEFAULT
ALTER TABLE &quot;TipOsvobozhdenia&quot;
ALTER COLUMN &quot;Процент_льготы&quot; SET DEFAULT 0;

ALTER TABLE &quot;Nachislenie&quot;
ALTER COLUMN &quot;Налог&quot; SET DEFAULT 0;

ALTER TABLE &quot;Nachislenie&quot;
ALTER COLUMN &quot;Дата_начисления&quot; SET DEFAULT CURRENT_DATE;

-- ALTER TABLE
-- Добавление нового столбца
ALTER TABLE &quot;Sotrudnik&quot;
ADD COLUMN &quot;Email&quot; VARCHAR(255);

-- Изменение типа столбца
ALTER TABLE &quot;Nachislenie&quot;
ALTER COLUMN &quot;Количество_часов&quot; TYPE NUMERIC(6,2);

-- Переименование столбца
ALTER TABLE &quot;Sotrudnik&quot;
RENAME COLUMN &quot;Адрес&quot; TO &quot;Адрес_проживания&quot;;

-- Удаление ограничения
ALTER TABLE &quot;Sotrudnik&quot;

DROP CONSTRAINT &quot;uq_sotrudnik_telefon&quot;;

-- Создание новой таблицы

CREATE TABLE &quot;Proekt&quot; (
&quot;id_проекта&quot; SERIAL PRIMARY KEY,
&quot;Название_проекта&quot; VARCHAR(255) NOT NULL UNIQUE,
&quot;Дата_начала&quot; DATE NOT NULL,
&quot;Бюджет&quot; NUMERIC(12,2) NOT NULL DEFAULT 0,
CONSTRAINT &quot;chk_budget&quot;
CHECK (&quot;Бюджет&quot; &gt;= 0)
);

-- Добавление нового столбца

ALTER TABLE &quot;Proekt&quot;
ADD COLUMN &quot;Описание&quot; TEXT;

-- Удаление нового столбца

ALTER TABLE &quot;Proekt&quot;
DROP CONSTRAINT &quot;Proekt_Название_проекта_key&quot;;

ALTER TABLE &quot;Proekt&quot;
DROP COLUMN &quot;Название_проекта&quot;;

-- Удаление всей таблицы

DROP TABLE &quot;Proekt&quot;;
