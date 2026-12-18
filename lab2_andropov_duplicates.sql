-- ПОДГОТОВКА ДАННЫХ ДЛЯ ПРОВЕРКИ
-- Добавляем записи для демонстрации запросов

INSERT INTO track_occupancy
(depot_no, track_no, arrival_time,
 departure_time, tram_no, additional_info)
VALUES
(1, 2, '2026-10-30 07:00', '2026-10-30 08:00',
 201, 'Утренний выезд'),
(2, 1, '2026-08-01 10:00', '2026-09-15 10:00',
 202, 'Длительная стоянка'),
(1, 3, '2026-10-24 09:00', '2026-10-24 15:00',
 203, 'Ремонт в субботу'),
(2, 2, '2026-10-25 10:00', '2026-10-25 16:00',
 204, 'Ремонт в воскресенье')

ON CONFLICT (depot_no, track_no, arrival_time)
DO NOTHING;


-- 1. Вывести информацию обо всех путях,
-- задействованных сегодня для выезда трамваев.

SELECT DISTINCT t.*
FROM tracks t
JOIN track_occupancy o
ON t.depot_no = o.depot_no
AND t.track_no = o.track_no
WHERE o.departure_time::date = CURRENT_DATE;


-- Объяснение:
-- SELECT выбирает данные
-- JOIN соединяет две таблицы
-- CURRENT_DATE возвращает сегодняшнюю дату


-- 2. Вывести номера трамваев,
-- занимавших электрифицированные пути
-- больше 1 месяца непрерывно в текущем году

SELECT DISTINCT o.tram_no
FROM track_occupancy o

JOIN tracks t
ON o.depot_no = t.depot_no
AND o.track_no = t.track_no

WHERE t.is_electrified = TRUE

AND COALESCE(o.departure_time, CURRENT_TIMESTAMP)
    > o.arrival_time + INTERVAL '1 month'

AND EXTRACT(YEAR FROM o.arrival_time)
    = EXTRACT(YEAR FROM CURRENT_DATE);

-- Объяснение:
-- INTERVAL задаёт временной промежуток
-- EXTRACT извлекает год из даты
-- DISTINCT убирает повторения
-- COALESCE учитывает незавершённую стоянку


-- ЗАДАНИЕ №2. СОЗДАНИЕ ТАБЛИЦЫ

-- 3. Создать таблицу, содержащую данные
-- 1 запроса с указанием даты и времени
-- выезда трамваев.

-- Удаляем старую результирующую таблицу
DROP TABLE IF EXISTS tracks_result_29;

-- Создаём новую таблицу через SELECT INTO
SELECT
    t.*,
    o.arrival_time,
    o.departure_time,
    o.tram_no

INTO tracks_result_29

FROM tracks t

JOIN track_occupancy o
ON t.depot_no = o.depot_no
AND t.track_no = o.track_no

WHERE o.departure_time::date = CURRENT_DATE;

-- Объяснение:
-- SELECT INTO создаёт новую таблицу
-- и записывает результат выборки


-- Проверка создания таблицы.

SELECT *
FROM tracks_result_29;



-- ЗАДАНИЕ №3. ДОБАВЛЕНИЕ ДАННЫХ


-- 4. Добавить в созданную таблицу пути
-- для ремонта, занимавшиеся по выходным

INSERT INTO tracks_result_29

SELECT
    t.*,
    o.arrival_time,
    o.departure_time,
    o.tram_no

FROM tracks t

JOIN track_occupancy o
ON t.depot_no = o.depot_no
AND t.track_no = o.track_no

WHERE t.purpose ILIKE '%ремонт%'

AND EXTRACT(ISODOW FROM o.arrival_time)
IN (6, 7)
AND NOT EXISTS (
    SELECT 1 FROM tracks_result_29 r
    WHERE r.depot_no = o.depot_no
    AND r.track_no = o.track_no
    AND r.arrival_time = o.arrival_time
);

-- Объяснение:
-- INSERT INTO SELECT добавляет выбранные данные
-- ILIKE ищет текст без учёта регистра
-- ISODOW определяет день недели
-- 6 — суббота, 7 — воскресенье
-- NOT EXISTS не добавляет уже существующие записи о заездах


-- Проверка добавления.
SELECT *
FROM tracks_result_29;

-- Проверка на дубликаты.
SELECT depot_no, track_no, arrival_time, COUNT(*)
FROM tracks_result_29
GROUP BY depot_no, track_no, arrival_time
HAVING COUNT(*) > 1;
-- Если результат пустой, дубликатов нет.


-- ============================================
-- ЗАДАНИЕ №4. ИЗМЕНЕНИЕ ДАННЫХ
-- ============================================


-- 5. В созданной таблице освободить
-- все электрифицированные пути

UPDATE tracks_result_29

SET is_free = TRUE

WHERE is_electrified = TRUE

RETURNING *;

-- Объяснение:
-- UPDATE изменяет данные
-- SET задаёт новое значение
-- WHERE определяет изменяемые строки
-- RETURNING выводит изменённые записи


-- Проверка изменения

SELECT *
FROM tracks_result_29
WHERE is_electrified = TRUE;



-- ЗАДАНИЕ №5. УДАЛЕНИЕ ДАННЫХ


-- 6. Удалить из созданной таблицы все пути,
-- длина которых содержит больше двух цифр
-- в дробной части.


-- Подготовка
-- Увеличиваем точность длины пути

ALTER TABLE tracks_result_29

ALTER COLUMN track_length
TYPE NUMERIC(8,3);


-- Добавляем тестовую запись,
-- содержащую три цифры после запятой.

INSERT INTO tracks_result_29
(
    depot_no,
    track_no,
    purpose,
    track_length,
    is_free,
    is_electrified,
    arrival_time,
    departure_time,
    tram_no
)
VALUES
(
    99,
    99,
    'Тест',
    123.456,
    TRUE,
    FALSE,
    CURRENT_TIMESTAMP,
    NULL,
    999
);


-- Проверка перед удалением.

SELECT *
FROM tracks_result_29

WHERE track_length <> ROUND(track_length, 2);


-- Удаление записей.

DELETE FROM tracks_result_29

WHERE track_length <> ROUND(track_length, 2)

RETURNING *;

-- Объяснение:
-- DELETE удаляет записи.
-- ROUND округляет число до двух знаков.
-- RETURNING показывает удалённые записи.


-- Проверка после удаления.

SELECT *
FROM tracks_result_29

WHERE track_length <> ROUND(track_length, 2);


-- ============================================
-- ЗАДАНИЕ №6. ГРУППОВОЙ ЗАПРОС
-- ============================================


-- 7. Посчитать среднее время занятости
-- каждого пути в текущем году.

SELECT
    depot_no,
    track_no,

    AVG(departure_time - arrival_time)
        AS average_occupancy

FROM track_occupancy

WHERE EXTRACT(YEAR FROM arrival_time)
    = EXTRACT(YEAR FROM CURRENT_DATE)

AND departure_time IS NOT NULL

GROUP BY depot_no, track_no

ORDER BY depot_no, track_no;

-- Объяснение:
-- AVG вычисляет среднее значение.
-- GROUP BY группирует записи.
-- EXTRACT определяет год.
-- ORDER BY сортирует результаты.



-- ДОПОЛНИТЕЛЬНЫЙ ЗАПРОС
-- АГРЕГАТНЫЕ ФУНКЦИИ



SELECT
    depot_no,

    COUNT(*) AS total_tracks,

    SUM(track_length) AS total_length,

    AVG(track_length) AS average_length,

    MIN(track_length) AS min_length,

    MAX(track_length) AS max_length

FROM tracks

GROUP BY depot_no;

-- Объяснение:
-- COUNT — количество
-- SUM — сумма
-- AVG — среднее значение
-- MIN — минимум
-- MAX — максимум
