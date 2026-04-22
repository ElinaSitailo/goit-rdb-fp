CREATE SCHEMA `pandemic` ;

USE pandemic;

DROP TABLE IF EXISTS `infectious_cases_raw`;

CREATE TABLE `infectious_cases_raw` (
  `Entity` text,
  `Code` text,
  `Year` int DEFAULT NULL,
  `Number_yaws` text,
  `polio_cases` text,
  `cases_guinea_worm` text,
  `Number_rabies` text,
  `Number_malaria` text,
  `Number_hiv` text,
  `Number_tuberculosis` text,
  `Number_smallpox` text,
  `Number_cholera_cases` text
);

select count(*) from infectious_cases_raw;

-- 1) Довідник сутностей
CREATE TABLE IF NOT EXISTS entities (
    entity_id INT AUTO_INCREMENT PRIMARY KEY,
    entity_name VARCHAR(255) NOT NULL,
    code VARCHAR(50) NULL,
    UNIQUE KEY uq_entities (entity_name, code)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 2) Таблиця фактів
CREATE TABLE IF NOT EXISTS infectious_cases (
    case_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    entity_id INT NOT NULL,
    year_value INT NOT NULL,

    Number_yaws DECIMAL(18,4) NULL,
    polio_cases DECIMAL(18,4) NULL,
    cases_guinea_worm DECIMAL(18,4) NULL,
    Number_rabies DECIMAL(18,4) NULL,
    Number_malaria DECIMAL(18,4) NULL,
    Number_hiv DECIMAL(18,4) NULL,
    Number_tuberculosis DECIMAL(18,4) NULL,
    Number_smallpox DECIMAL(18,4) NULL,
    Number_cholera_cases DECIMAL(18,4) NULL,

    CONSTRAINT fk_infectious_cases_entity
        FOREIGN KEY (entity_id) REFERENCES entities(entity_id),

    UNIQUE KEY uq_infectious_cases (entity_id, year_value),
    INDEX idx_infectious_cases_year (year_value)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- 3) Заповнення довідника сутностей
INSERT INTO entities (entity_name, code)
SELECT DISTINCT
    r.Entity,
    NULLIF(r.Code, '')
FROM infectious_cases_raw r
WHERE r.Entity IS NOT NULL
ON DUPLICATE KEY UPDATE
    code = VALUES(code);

-- 4) Заповнення таблиці фактів
INSERT INTO infectious_cases (
    entity_id,
    year_value,
    Number_yaws,
    polio_cases,
    cases_guinea_worm,
    Number_rabies,
    Number_malaria,
    Number_hiv,
    Number_tuberculosis,
    Number_smallpox,
    Number_cholera_cases
)
SELECT
    e.entity_id,
    CAST(r.`Year` AS SIGNED) AS year_value,

    CASE
        WHEN TRIM(r.Number_yaws) = '' THEN NULL
        ELSE CAST(r.Number_yaws AS DECIMAL(18,4))
    END AS Number_yaws,

    CASE
        WHEN TRIM(r.polio_cases) = '' THEN NULL
        ELSE CAST(r.polio_cases AS DECIMAL(18,4))
    END AS polio_cases,

    CASE
        WHEN TRIM(r.cases_guinea_worm) = '' THEN NULL
        ELSE CAST(r.cases_guinea_worm AS DECIMAL(18,4))
    END AS cases_guinea_worm,

    CASE
        WHEN TRIM(r.Number_rabies) = '' THEN NULL
        ELSE CAST(r.Number_rabies AS DECIMAL(18,4))
    END AS Number_rabies,

    CASE
        WHEN TRIM(r.Number_malaria) = '' THEN NULL
        ELSE CAST(r.Number_malaria AS DECIMAL(18,4))
    END AS Number_malaria,

    CASE
        WHEN TRIM(r.Number_hiv) = '' THEN NULL
        ELSE CAST(r.Number_hiv AS DECIMAL(18,4))
    END AS Number_hiv,

    CASE
        WHEN TRIM(r.Number_tuberculosis) = '' THEN NULL
        ELSE CAST(r.Number_tuberculosis AS DECIMAL(18,4))
    END AS Number_tuberculosis,

    CASE
        WHEN TRIM(r.Number_smallpox) = '' THEN NULL
        ELSE CAST(r.Number_smallpox AS DECIMAL(18,4))
    END AS Number_smallpox,

    CASE
        WHEN TRIM(r.Number_cholera_cases) = '' THEN NULL
        ELSE CAST(r.Number_cholera_cases AS DECIMAL(18,4))
    END AS Number_cholera_cases
FROM infectious_cases_raw r
JOIN entities e
    ON e.entity_name = r.Entity
   AND (e.code <=> NULLIF(r.Code, ''))
ON DUPLICATE KEY UPDATE
    Number_yaws = VALUES(Number_yaws),
    polio_cases = VALUES(polio_cases),
    cases_guinea_worm = VALUES(cases_guinea_worm),
    Number_rabies = VALUES(Number_rabies),
    Number_malaria = VALUES(Number_malaria),
    Number_hiv = VALUES(Number_hiv),
    Number_tuberculosis = VALUES(Number_tuberculosis),
    Number_smallpox = VALUES(Number_smallpox),
    Number_cholera_cases = VALUES(Number_cholera_cases);


select count(*) from infectious_cases; # 10521
select count(*) from entities; #1245

/*
3. Для кожної унікальної комбінації Entity та Code порахуйте
середнє, мінімальне, максимальне значення та суму для атрибута Number_rabies.

Результат відсортуйте за порахованим середнім значенням у порядку спадання.
Оберіть тільки 10 рядків для виведення на екран.
*/

select e.entity_name AS Entity,
    e.code AS Code,
    AVG(c.Number_rabies) AS avg_number_rabies,
    MIN(c.Number_rabies) AS min_number_rabies,
    MAX(c.Number_rabies) AS max_number_rabies,
    SUM(c.Number_rabies) AS sum_number_rabies
FROM infectious_cases c
JOIN entities e
    ON e.entity_id = c.entity_id
WHERE c.Number_rabies IS NOT NULL
GROUP BY e.entity_id, e.code
ORDER BY AVG(c.Number_rabies) desc
LIMIT 10;

/*
 4. Побудуйте колонку різниці в роках.
Для оригінальної або нормованої таблиці для колонки Year побудуйте з використанням вбудованих SQL-функцій:
атрибут, що створює дату першого січня відповідного року,
атрибут, що дорівнює поточній даті,
атрибут, що дорівнює різниці в роках двох вищезгаданих колонок.
 */


ALTER TABLE infectious_cases
    ADD COLUMN year_start_date DATE
        GENERATED ALWAYS AS (STR_TO_DATE(CONCAT(year_value, '-01-01'), '%Y-%m-%d')) STORED,
    ADD COLUMN current_date_value DATE NULL,
    ADD COLUMN years_difference INT NULL;

UPDATE infectious_cases
SET current_date_value = CURRENT_DATE,
    years_difference = TIMESTAMPDIFF(YEAR, year_start_date, CURRENT_DATE);

select case_id, year_value, year_start_date, current_date_value, years_difference
from infectious_cases
limit 10;

/*
 5. Створіть і використайте функцію, що будує такий же атрибут, як і в попередньому завданні:
 функція має приймати на вхід значення року,
 а повертати різницю в роках між поточною датою та датою,
 створеною з атрибута року (1996 рік → ‘1996-01-01’) */

DROP FUNCTION IF EXISTS years_diff_from_year;

DELIMITER //

CREATE FUNCTION years_diff_from_year(p_year INT)
RETURNS INT
DETERMINISTIC
BEGIN
    IF p_year IS NULL THEN
        RETURN NULL;
    END IF;

    RETURN TIMESTAMPDIFF(
        YEAR,
        STR_TO_DATE(CONCAT(p_year, '-01-01'), '%Y-%m-%d'),
        CURDATE()
    );
END//

DELIMITER ;

select case_id,
       year_value,
       years_diff_from_year(year_value)
from infectious_cases
limit 10;









