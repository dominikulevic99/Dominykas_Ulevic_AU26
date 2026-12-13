-- first task
-- CTE for sales by channel
WITH customer_channel_sales AS (
    SELECT ch.channel_id,
        ch.channel_desc,
        c.cust_id,
        c.cust_last_name,
        c.cust_first_name,
        SUM(s.amount_sold) AS total_sales
    FROM sh.sales AS s
        JOIN sh.customers AS c ON c.cust_id = s.cust_id
        JOIN sh.channels AS ch ON ch.channel_id = s.channel_id
    GROUP BY ch.channel_id,
        ch.channel_desc,
        c.cust_id,
        c.cust_last_name,
        c.cust_first_name
),
ranked_sales AS (
    SELECT channel_desc,
        cust_last_name,
        cust_first_name,
        total_sales,
        total_sales / NULLIF(
            SUM(total_sales) OVER(PARTITION BY channel_id),
            0
        ) * 100 AS sales_percentage,
        -- window function per each channel
        DENSE_RANK() OVER(
            PARTITION BY channel_id
            ORDER BY total_sales DESC
        ) AS sales_rank -- ranking sales_percentage in order to extract top 5
    FROM customer_channel_sales
)
SELECT channel_desc,
    cust_last_name,
    cust_first_name,
    total_sales,
    TO_CHAR(sales_percentage, 'FM99990.0000%') AS sales_percentage -- formating
FROM ranked_sales
WHERE sales_rank <= 5 -- selecting top 5
ORDER BY channel_desc,
    total_sales DESC;
-- task 2
CREATE EXTENSION IF NOT EXISTS tablefunc;
SELECT product_name,
    ROUND(COALESCE(q1, 0), 2) AS q1,
    ROUND(COALESCE(q2, 0), 2) AS q2,
    ROUND(COALESCE(q3, 0), 2) AS q3,
    ROUND(COALESCE(q4, 0), 2) AS q4,
    ROUND(
        COALESCE(q1, 0) + COALESCE(q2, 0) + COALESCE(q3, 0) + COALESCE(q4, 0),
        2
    ) AS year_sum
FROM crosstab(
        $$
        SELECT p.prod_name AS product_name,
            'q' || t.calendar_quarter_number AS quarter,
            SUM(s.amount_sold) AS sales_amount
        FROM sh.sales AS s
            JOIN sh.products AS p ON p.prod_id = s.prod_id
            JOIN sh.times AS t ON t.time_id = s.time_id
            JOIN sh.customers AS c ON c.cust_id = s.cust_id
            JOIN sh.countries AS co ON co.country_id = c.country_id
        WHERE p.prod_category = 'Photo'
            AND co.country_region = 'Asia'
            AND t.calendar_year = 2000
        GROUP BY p.prod_name,
            t.calendar_quarter_number
        ORDER BY p.prod_name,
            t.calendar_quarter_number $$,
            $$
        VALUES ('q1'),
            ('q2'),
            ('q3'),
            ('q4') $$
    ) AS result (
        product_name TEXT,
        q1 NUMERIC,
        q2 NUMERIC,
        q3 NUMERIC,
        q4 NUMERIC
    )
ORDER BY year_sum DESC;
-- task 3
WITH ranked_customers AS(
    SELECT ch.channel_desc,
        c.cust_id,
        c.cust_last_name,
        c.cust_first_name,
        SUM(s.amount_sold) AS amount_sold,
        DENSE_RANK() OVER(
            PARTITION BY channel_desc
            ORDER BY SUM(s.amount_sold) DESC
        ) AS ranked_customers
    FROM sh.customers c
        JOIN sh.sales AS s ON s.cust_id = c.cust_id
        JOIN sh.channels AS ch ON ch.channel_id = s.channel_id
        JOIN sh.times AS t ON t.time_id = s.time_id
    WHERE t.calendar_year IN ('1998', '1999', '2001')
    GROUP BY ch.channel_desc,
        c.cust_id,
        c.cust_last_name,
        c.cust_first_name
)
SELECT channel_desc,
    cust_id,
    cust_last_name,
    cust_first_name,
    ROUND(amount_sold, 2) AS amount_sold
FROM ranked_customers
WHERE ranked_customers <= 300
ORDER BY channel_desc,
    amount_sold;
--task 4 
CREATE EXTENSION IF NOT EXISTS tablefunc;
SELECT split_part(row_key, '|', 1) AS calendar_month_desc,
    split_part(row_key, '|', 2) AS prod_category,
    ROUND(COALESCE(americas_sales, 0), 2) AS "Americas SALES",
    ROUND(COALESCE(europe_sales, 0), 2) AS "Europe SALES"
FROM crosstab(
        $$
        SELECT t.calendar_month_desc || '|' || p.prod_category AS row_key,
            co.country_region AS region,
            SUM(s.amount_sold) AS sales_amount
        FROM sh.sales AS s
            JOIN sh.products AS p ON p.prod_id = s.prod_id
            JOIN sh.times AS t ON t.time_id = s.time_id
            JOIN sh.customers AS c ON c.cust_id = s.cust_id
            JOIN sh.countries AS co ON co.country_id = c.country_id
        WHERE co.country_region IN ('Americas', 'Europe')
            AND t.calendar_year = 2000
            AND t.calendar_month_number IN (1, 2, 3)
        GROUP BY t.calendar_month_desc,
            p.prod_category,
            co.country_region
        ORDER BY row_key,
            region $$,
            $$
        VALUES ('Americas'),
            ('Europe') $$
    ) AS result (
        row_key TEXT,
        americas_sales NUMERIC,
        europe_sales NUMERIC
    )
ORDER BY calendar_month_desc,
    prod_category;