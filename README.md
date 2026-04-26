# Фінальний проєкт: Аналіз інфекційних захворювань (MySQL)

## Опис

Проєкт виконано в рамках курсу з баз даних. Використовується датасет інфекційних захворювань по країнах світу. Середовище виконання — MySQL Workbench 8.0.

## Структура репозиторію

```
├── infectious_cases.csv   # вихідні дані
├── script.sql             # увесь SQL-код проєкту
├── README.md
└── screenshots/
    ├── 1_3.png            # імпорт даних через Table Data Import Wizard
    ├── 1_4_1.png          # кількість завантажених рядків (10521)
    ├── 1_4_2.png          # 10 випадкових рядків таблиці
    ├── 2_1.png            # кількість унікальних країн у довіднику
    ├── 2_2.png            # нормалізована таблиця infectious_cases_norm
    ├── 3.png              # топ-10 країн за середньою кількістю випадків сказу
    ├── 4.png              # розрахунок різниці у роках
    ├── 5_1.png            # функція get_years_diff
    └── 5_2.png            # функція get_num_diseases_period
    └── schema_result.png  # результат роботи з схемою (створення таблиць, функцій)
```

## Завдання та результати

### 1. Завантаження даних

- Створено схему `pandemic`
- Дані імпортовано через **Table Data Import Wizard** (`1_3.png`)
- Завантажено **10521 рядків** (`1_4_1.png`)

```sql
CREATE SCHEMA pandemic;
USE pandemic;
SELECT COUNT(*) FROM infectious_cases;
```

### 2. Нормалізація до 3-ї нормальної форми

Оригінальна таблиця містила надлишковість: поля `Entity` та `Code` повторювались у кожному рядку. Таблицю розбито на дві:

- **`entities`** — довідник унікальних країн (id, entity_name, code)
- **`infectious_cases_norm`** — нормалізована таблиця фактів з зовнішнім ключем `entity_id`

Кількість унікальних країн у довіднику (`2_1.png`) та нормалізована таблиця (`2_2.png`).

### 3. Аналіз даних: топ-10 країн за кількістю випадків сказу

Для кожної країни розраховано `AVG`, `MIN`, `MAX`, `SUM` по полю `number_rabies`. Відфільтровано `NULL`-значення, результат відсортовано за середнім у порядку спадання, виведено топ-10 (`3.png`).

```sql
SELECT
    t2.id, t2.entity_name, t2.code,
    AVG(t1.number_rabies)  AS avg_num_rabies,
    MIN(t1.number_rabies)  AS min_num_rabies,
    MAX(t1.number_rabies)  AS max_num_rabies,
    SUM(t1.number_rabies)  AS sum_num_rabies
FROM infectious_cases_norm t1
JOIN entities t2 ON t1.entity_id = t2.id
WHERE t1.number_rabies IS NOT NULL
GROUP BY t2.id, t2.entity_name, t2.code
ORDER BY avg_num_rabies DESC
LIMIT 10;
```

### 4. Розрахунок різниці у роках

Для кожного рядка побудовано три атрибути (`4.png`):
- дата першого січня відповідного року (`STR_TO_DATE`)
    - додаткова функція `CONCAT` для формування рядка виду `{year}-01-01`
- поточна дата (`CURDATE()`)
- різниця у роках між ними (`TIMESTAMPDIFF`)

```sql
SELECT *,
    STR_TO_DATE(CONCAT(`year`, '-01-01'), '%Y-%m-%d') AS start_of_year,
    CURDATE()                                          AS cur_date,
    TIMESTAMPDIFF(YEAR, STR_TO_DATE(CONCAT(`year`, '-01-01'), '%Y-%m-%d'), CURDATE()) AS years_diff
FROM infectious_cases_norm;
```

### 5. Власні функції

#### 5.1. `get_years_diff(year INT) → INT`

Приймає рік, повертає різницю у роках між поточною датою та датою `{year}-01-01` (`5_1.png`).

```sql
SELECT *, get_years_diff(`year`) AS years_diff
FROM infectious_cases_norm;
```

#### 5.2. `get_num_diseases_period(num_diseases_year DOUBLE, period DOUBLE) → DOUBLE`

Приймає кількість захворювань на рік та дільник, повертає середню кількість за відповідний період (`5_2.png`):
- `period = 12` → середня кількість на місяць
- `period = 4`  → на квартал
- `period = 2`  → на півріччя

```sql
SELECT *,
    get_num_diseases_period(number_hiv, 4)  AS hiv_num_quart,
    get_num_diseases_period(number_hiv, 12) AS hiv_num_mon,
    get_num_diseases_period(number_hiv, 2)  AS hiv_num_halfyear
FROM infectious_cases_norm
WHERE number_hiv IS NOT NULL;
```
