-- ==========================================
-- 1. Створення схеми та завантаження даних
-- ==========================================

-- Створюємо схему
CREATE SCHEMA IF NOT EXISTS pandemic;
USE pandemic;

-- ПРИМІТКА: Передбачається, що таблиця 'infectious_cases' вже імпортована 
-- через Import Wizard, як зазначено в умові.

-- Перевірка кількості завантажених записів
SELECT COUNT(*) AS total_records FROM infectious_cases;


-- ==========================================
-- 2. Нормалізація таблиці (3NF)
-- ==========================================

-- Створюємо довідник країн (Entity та Code)
CREATE TABLE IF NOT EXISTS countries (
    id INT AUTO_INCREMENT PRIMARY KEY,
    entity VARCHAR(255) NOT NULL,
    code VARCHAR(10),
    UNIQUE(entity, code)
);

-- Наповнюємо таблицю унікальними країнами
INSERT IGNORE INTO countries (entity, code)
SELECT DISTINCT Entity, Code 
FROM infectious_cases;

-- Створюємо основну таблицю з даними про захворювання
CREATE TABLE IF NOT EXISTS cases_data (
    id INT AUTO_INCREMENT PRIMARY KEY,
    country_id INT,
    year INT NOT NULL,
    number_yaws DOUBLE,
    polio_cases INT,
    cases_guinea_worm INT,
    number_rabies DOUBLE,
    number_malaria DOUBLE,
    number_hiv DOUBLE,
    number_tuberculosis DOUBLE,
    number_smallpox DOUBLE,
    number_cholera_cases INT,
    FOREIGN KEY (country_id) REFERENCES countries(id)
);

-- Переносимо дані в нову структуру
INSERT INTO cases_data (
    country_id, year, number_yaws, polio_cases, cases_guinea_worm, 
    number_rabies, number_malaria, number_hiv, 
    number_tuberculosis, number_smallpox, number_cholera_cases
)
SELECT 
    c.id, 
    ic.Year, 
    NULLIF(ic.Number_yaws, ''), 
    NULLIF(ic.polio_cases, ''), 
    NULLIF(ic.cases_guinea_worm, ''), 
    NULLIF(ic.Number_rabies, ''), 
    NULLIF(ic.Number_malaria, ''), 
    NULLIF(ic.Number_hiv, ''), 
    NULLIF(ic.Number_tuberculosis, ''), 
    NULLIF(ic.Number_smallpox, ''), 
    NULLIF(ic.Number_cholera_cases, '')
FROM infectious_cases ic
JOIN countries c ON ic.Entity = c.entity AND (ic.Code = c.code OR (ic.Code IS NULL AND c.code IS NULL));


-- ==========================================
-- 3. Аналіз даних (Rabies)
-- ==========================================

SELECT 
    c.entity,
    c.code,
    AVG(cd.number_rabies) AS avg_rabies,
    MIN(cd.number_rabies) AS min_rabies,
    MAX(cd.number_rabies) AS max_rabies,
    SUM(cd.number_rabies) AS sum_rabies
FROM cases_data cd
JOIN countries c ON cd.country_id = c.id
WHERE cd.number_rabies IS NOT NULL -- Відфільтровуємо порожні значення
GROUP BY c.id, c.entity, c.code
ORDER BY avg_rabies DESC
LIMIT 10;


-- ==========================================
-- 4. Побудова колонок різниці в роках
-- ==========================================

SELECT 
    year,
    STR_TO_DATE(CONCAT(year, '-01-01'), '%Y-%m-%d') AS start_of_year,
    CURDATE() AS current_date_val,
    TIMESTAMPDIFF(YEAR, STR_TO_DATE(CONCAT(year, '-01-01'), '%Y-%m-%d'), CURDATE()) AS year_difference
FROM cases_data
GROUP BY year; -- Групуємо для наочності


-- ==========================================
-- 5. Побудова власної функції
-- ==========================================

DROP FUNCTION IF EXISTS GetYearDiff;

DELIMITER //

CREATE FUNCTION GetYearDiff(input_year INT) 
RETURNS INT
DETERMINISTIC
BEGIN
    DECLARE diff INT;
    DECLARE year_date DATE;
    
    SET year_date = STR_TO_DATE(CONCAT(input_year, '-01-01'), '%Y-%m-%d');
    SET diff = TIMESTAMPDIFF(YEAR, year_date, CURDATE());
    
    RETURN diff;
END //

DELIMITER ;

-- Використання функції
SELECT 
    year, 
    GetYearDiff(year) AS diff_from_function 
FROM (SELECT DISTINCT year FROM cases_data) AS years;