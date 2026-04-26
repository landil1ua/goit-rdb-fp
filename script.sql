-- 1.1 Створення схеми
create schema pandemic;

-- 1.2. Використання створенної схеми за замовчуванням
use pandemic;

-- 1.3 імпорт даних за допомогою Wizard

-- 1.4. Огляд даних
	-- Кількість рядків у таблиці
	select count(*) from infectious_cases;
    
	-- 10 рандомних рядків з таблиці
	select * from infectious_cases
	order by rand()
	limit 10
	;

-- 2 Нормалізація до 3-ї форми (прибираємо надлишковість даних у полях Entity та Code)
	
    -- довідник країн
	create table entities (
		id int auto_increment primary key,
		entity_name varchar(100) not null,
		code varchar(10)
	);

	-- нормалізована таблиця даних
	create table infectious_cases_norm (
		id            int auto_increment primary key,
		entity_id     int not null,
		year          int,
		number_yaws         double,
		polio_cases         double,
		cases_guinea_worm   double,
		number_rabies       double,
		number_malaria      double,
		number_hiv          double,
		number_tuberculosis double,
		number_smallpox     double,
		number_cholera_cases double,
		foreign key (entity_id) references entities(id)
	);

	-- наповнення довідника унікальними країнами (комбінація Entity та Code) 
	insert into entities (entity_name, code)
	select distinct Entity, Code from infectious_cases
	;

	-- наповнення нормалізованої таблиці з прив'язкою до entity_id
	insert into infectious_cases_norm (
		entity_id, year,
		number_yaws, polio_cases, cases_guinea_worm,
		number_rabies, number_malaria, number_hiv,
		number_tuberculosis, number_smallpox, number_cholera_cases
	)
	SELECT 
		e.id,
		ic.Year,
		ic.Number_yaws,
		ic.polio_cases,
		ic.cases_guinea_worm,
		ic.Number_rabies,
		ic.Number_malaria,
		ic.Number_hiv,
		ic.Number_tuberculosis,
		ic.Number_smallpox,
		ic.Number_cholera_cases
	FROM infectious_cases ic
	JOIN entities e 
		ON ic.Entity = e.entity_name 
		AND ic.Code  = e.code;

-- кількість унікальних країн у довіднику
SELECT COUNT(*) FROM entities;

-- кількість записів у нормалізованій таблиці
SELECT COUNT(*) FROM infectious_cases_norm;

-- 3. Аналіз даних 
select 
	t2.id as id, 
    t2.entity_name as entity_name,
    t2.code as code,
    avg(t1.number_rabies) as avg_num_rabies, 
	min(t1.number_rabies) as min_num_rabies,
	max(t1.number_rabies) as max_num_rabies, 
    sum(t1.number_rabies) as sum_num_rabies
from infectious_cases_norm t1
join entities t2
	on t1.entity_id = t2.id
where number_rabies is not null
group by id, entity_name, code
order by avg_num_rabies desc
limit 10
;


-- 4. Розрахунок різниці у роках між поточною датою та датою (роком) у таблиці
select 
*,
TIMESTAMPDIFF(YEAR, STR_TO_DATE(concat(`year`, '-01-01'), '%Y-%m-%d'), curdate()) years_diff
from infectious_cases_norm
;



-- 5.1. Створення функції, яка розраховує різницю у роках (дублює логіку п.4)
DELIMITER //

create function get_years_diff(`year` int)
returns int
deterministic
no sql
begin
	declare result int;
    set result = TIMESTAMPDIFF(YEAR, STR_TO_DATE(concat(`year`, '-01-01'), '%Y-%m-%d'), curdate());
    return result;
end //

DELIMITER ;

-- результат роботи функції
select *, 
get_years_diff(`year`) as years_diff
from infectious_cases_norm;


-- 5.2. Створення функції, яка рахує кількість захворювань за період
DELIMITER //

create function get_num_diseases_period(num_diseases_year double, period double)
returns double
deterministic
no sql
begin
	declare result double;
    set result = num_diseases_year / period;
    return result;
end //

DELIMITER ;


-- результат
select *, 
get_num_diseases_period(number_hiv, 4) as hiv_num_quart,
get_num_diseases_period(number_hiv, 12) as hiv_num_mon,
get_num_diseases_period(number_hiv, 2) as hiv_num_halfyear
from infectious_cases_norm
where number_hiv is not null;
