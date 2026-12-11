-- 1. Вывести информацию обо всех отправителях корреспонденции весом больше 300 граммов (без дублирования отправителей).
SELECT DISTINCT s.* 
FROM public."Senders" s 
JOIN public."Correspondence" c ON s."Sender_id" = c."Sender_id" 
WHERE c."Weight" > 300;

-- 2. Вывести трек-номера корреспонденции от отправителей с неизвестным контактным телефоном.
SELECT DISTINCT c."Track_number" 
FROM public."Correspondence" c 
JOIN public."Senders" s ON c."Sender_id" = s."Sender_id" 
WHERE s."Phone" IS NULL OR TRIM(s."Phone") = '';

-- 3. Создать таблицу, содержащую данные второго запроса (с уникальным ключом для защиты от повторений записей).
DROP TABLE IF EXISTS public."Correspondence_Report";

SELECT DISTINCT
    c."Track_number", 
    c."Correspondence_type_id", 
    c."Weight", 
    c."Length", 
    c."Width", 
    c."Height", 
    c."Stamps_amount", 
    s."Sender_id", 
    s."Last_name", 
    s."First_name", 
    s."Middle_name", 
    s."Address", 
    s."Passport_data", 
    s."Phone" 
INTO public."Correspondence_Report" 
FROM public."Correspondence" c 
JOIN public."Senders" s ON c."Sender_id" = s."Sender_id" 
WHERE s."Phone" IS NULL OR TRIM(s."Phone") = '';

-- Запрещаем дублирование записей по трек-номеру в созданной таблице
ALTER TABLE public."Correspondence_Report" ADD PRIMARY KEY ("Track_number");

-- 4. Добавить в созданную таблицу всю корреспонденцию от отправителей, адреса которых содержат две улицы (игнорируя уже добавленные).
INSERT INTO public."Correspondence_Report" 
SELECT DISTINCT
    c."Track_number", 
    c."Correspondence_type_id", 
    c."Weight", 
    c."Length", 
    c."Width", 
    c."Height", 
    c."Stamps_amount", 
    s."Sender_id", 
    s."Last_name", 
    s."First_name", 
    s."Middle_name", 
    s."Address", 
    s."Passport_data", 
    s."Phone" 
FROM public."Correspondence" c 
JOIN public."Senders" s ON c."Sender_id" = s."Sender_id" 
WHERE s."Address" ~* '(ул\.|улица).*?(ул\.|улица)'
ON CONFLICT ("Track_number") DO NOTHING;

-- 5. В созданной таблице убрать все пробелы и спецсимволы из трек-номеров отправлений.
UPDATE public."Correspondence_Report" 
SET "Track_number" = REGEXP_REPLACE("Track_number", '[^a-zA-Zа-яА-Я0-9]', '', 'g');

-- 6. Удалить всю корреспонденцию от отправителей с номером телефона, начинающимся и заканчивающимся на одинаковые цифры в части после кода.
DELETE FROM public."Correspondence_Report" 
WHERE "Phone" IS NOT NULL 
  AND TRIM("Phone") <> '' 
  AND LEFT(RIGHT(REGEXP_REPLACE("Phone", '\D', '', 'g'), 7), 1) = RIGHT(REGEXP_REPLACE("Phone", '\D', '', 'g'), 1);

-- 7. Посчитать средний вес и максимальные по объему параметры корреспонденции для каждого отправителя.
SELECT 
    s."Sender_id", 
    s."Last_name", 
    s."First_name", 
    ROUND(AVG(c."Weight"), 2) AS avg_weight, 
    MAX(c."Length" * c."Width" * c."Height") AS max_volume 
FROM public."Senders" s 
LEFT JOIN public."Correspondence" c ON s."Sender_id" = c."Sender_id" 
GROUP BY s."Sender_id", s."Last_name", s."First_name" 
ORDER BY s."Sender_id";
