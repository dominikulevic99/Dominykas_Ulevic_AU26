-- task 1
WITH channel_sales AS(
    SELECT ct.country_region,
        t.calendar_year,
        ch.channel_desc,
        SUM(s.amount_sold) AS total_sales,
        (
            SUM(s.amount_sold) / SUM(SUM(s.amount_sold)) OVER (PARTITION BY ct.country_region, t.calendar_year) * 100
        ) AS channel_percentage
    FROM sh.products AS p
        JOIN sh.sales AS s ON s.prod_id = p.prod_id
        JOIN sh.channels AS ch ON ch.channel_id = s.channel_id
        JOIN sh.times AS t ON t.time_id = s.time_id
        JOIN sh.customers AS c ON c.cust_id = s.cust_id
        JOIN sh.countries AS ct ON ct.country_id = c.country_id
    WHERE t.calendar_year IN ('1999', '2000', '2001')
        AND ct.country_region IN ('Americas', 'Europe', 'Asia')
    GROUP BY ct.country_region,
        t.calendar_year,
        ch.channel_desc
    ORDER BY ct.country_region,
        t.calendar_year,
        ch.channel_desc
),
with_previous AS(
    SELECT *,
        LAG(channel_percentage) OVER(
            PARTITION BY country_region,
            channel_desc
            ORDER BY calendar_year
        ) AS previous_percentage
    FROM channel_sales
)
SELECT country_region,
    calendar_year,
    channel_desc,
    ROUND(total_sales, 2) AS amount_sold,
    ROUND(channel_percentage, 2) || '%' AS "% BY CHANNELS",
    ROUND(previous_percentage, 2) || '%' AS "% PREVIOUS PERIOD",
    ROUND(channel_percentage - previous_percentage, 2) || '%' AS "% DIFF"
FROM with_previous
ORDER BY country_region,
    calendar_year,
    channel_desc;
-- task 2
SELECT t.calendar_week_number,
    t.time_id,
    t.day_name,
    SUM(s.amount_sold) AS sales,
    SUM(SUM(s.amount_sold)) OVER(
        ORDER BY t.calendar_week_number,
            t.time_id ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cum_sum,
    CASE
        WHEN day_name = 'Monday' THEN ROUND(
            AVG(SUM(s.amount_sold)) OVER(
                ORDER BY t.calendar_week_number,
                    t.time_id ROWS BETWEEN 2 PRECEDING AND 2 FOLLOWING
            ),
            2
        )
        WHEN day_name = 'Friday' THEN ROUND(
            AVG(SUM(s.amount_sold)) OVER(
                ORDER BY t.time_id ROWS BETWEEN 1 PRECEDING AND 2 FOLLOWING
            ),
            2
        )
        ELSE ROUND(
            AVG(SUM(s.amount_sold)) OVER(
                ORDER BY t.time_id ROWS BETWEEN 1 PRECEDING AND 1 FOLLOWING
            ),
            2
        )
    END AS centered_3_days_avg
FROM sh.products AS p
    JOIN sh.sales AS s ON s.prod_id = p.prod_id
    JOIN sh.channels AS ch ON ch.channel_id = s.channel_id
    JOIN sh.times AS t ON t.time_id = s.time_id
    JOIN sh.customers AS c ON c.cust_id = s.cust_id
    JOIN sh.countries AS ct ON ct.country_id = c.country_id
WHERE t.calendar_week_number IN ('49', '50', '51')
    AND t.calendar_year = '1999'
GROUP BY t.calendar_week_number,
    t.time_id,
    t.day_name
ORDER BY t.calendar_week_number,
    t.time_id,
    t.day_name;
-- task 3
-- ROWS uses physical rows.
SELECT t.calendar_quarter_desc,
    SUM(s.amount_sold) AS quarterly_sales,
    ROUND(
        AVG(SUM(s.amount_sold)) OVER(
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) moving_sales -- ROWS fucntion in this case allows no calculate average of current and two previuos rows
SELECT
FROM sh.sales AS s
    JOIN sh.times AS t ON t.time_id = s.time_id
GROUP BY t.calendar_quarter_desc
ORDER BY t.calendar_quarter_desc;
-- GROUPS counts peer groups with equal ORDER BY values.
SELECT t.calendar_quarter_desc,
    SUM(s.amount_sold) AS quarterly_sales,
    ROUND(
        AVG(SUM(s.amount_sold)) OVER(
            ORDER BY SUM(s.amount_sold) GROUPS BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) moving_sales -- GROUPS fucntion in this case allows no calculate average of current and two previuos groups ordered by quarterly_sales
FROM sh.sales AS s
    JOIN sh.times AS t ON t.time_id = s.time_id
GROUP BY t.calendar_quarter_desc
ORDER BY t.calendar_quarter_desc;
-- RANGE uses value distance, not row count.
SELECT t.calendar_quarter_desc,
    SUM(s.amount_sold) AS quarterly_sales,
    ROUND(
        AVG(SUM(s.amount_sold)) OVER(
            ORDER BY SUM(s.amount_sold) RANGE BETWEEN 2 PRECEDING AND CURRENT ROW
        ),
        2
    ) moving_sales -- RANGE fucntion in this case allows no calculate average of current and two previuos values ordered by quarterly_sales
    -- We could notice that all values are spreaded widely so there is no perceding values near current that's why ther average is the same as quarterly_sales value
FROM sh.sales AS s
    JOIN sh.times AS t ON t.time_id = s.time_id
GROUP BY t.calendar_quarter_desc
ORDER BY t.calendar_quarter_desc;