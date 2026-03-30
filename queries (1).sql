-- use the database
use walmart_dw;

-- q1: top revenue products
select p.product_name, d.month_name,
    case when d.is_weekend = 1 then 'Weekend' else 'Weekday' end as day_type,
    sum(f.total_amount) as revenue
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
group by p.product_name, d.month_name, day_type
order by revenue desc limit 5;

-- q2: customer demographics
select c.gender, c.age_group, c.city_category, sum(f.total_amount) as total_purchase
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
group by c.gender, c.age_group, c.city_category;

-- q3: product category sales by occupation
select p.product_category, c.occupation, sum(f.total_amount) as total_sales
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_customer c on f.customer_id = c.customer_id
group by p.product_category, c.occupation;

-- q4: quarterly trend by gender/age
select c.gender, c.age_group, d.year, d.quarter, sum(f.total_amount) as total_sales
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_date d on f.date_id = d.date_id
group by c.gender, c.age_group, d.year, d.quarter;

-- q5: top occupations by category
select p.product_category, c.occupation, sum(f.total_amount) as sales
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_customer c on f.customer_id = c.customer_id
group by p.product_category, c.occupation
order by p.product_category, sales desc;

-- q6: city performance by marital status
select c.city_category, c.marital_status, d.month_name, sum(f.total_amount) as purchase_amount
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_date d on f.date_id = d.date_id
group by c.city_category, c.marital_status, d.month_name;

-- q7: avg purchase by stay duration
select c.stay_in_current_city_years, c.gender, avg(f.total_amount) as avg_purchase
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
group by c.stay_in_current_city_years, c.gender;

-- q8: top 5 cities by product category
select c.city_category, p.product_category, sum(f.total_amount) as revenue
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_product p on f.product_id = p.product_id
group by c.city_category, p.product_category
order by revenue desc limit 5;

-- q9: monthly sales growth
with monthlysales as (
    select p.product_category, d.month_num, sum(f.total_amount) as sales
    from fact_sales f
    join dim_product p on f.product_id = p.product_id
    join dim_date d on f.date_id = d.date_id
    where d.year = 2025
    group by p.product_category, d.month_num
)
select product_category, month_num, sales,
    lag(sales) over (partition by product_category order by month_num) as prev_month_sales,
    (sales - lag(sales) over (partition by product_category order by month_num)) / lag(sales) over (partition by product_category order by month_num) * 100 as growth_pct
from monthlysales;

-- q10: weekend vs weekday by age
select c.age_group,
    case when d.is_weekend = 1 then 'Weekend' else 'Weekday' end as day_type,
    sum(f.total_amount) as total_sales
from fact_sales f
join dim_customer c on f.customer_id = c.customer_id
join dim_date d on f.date_id = d.date_id
group by c.age_group, day_type;

-- q11: top 5 products 2025 (weekend/weekday)
select p.product_name, d.month_name,
    case when d.is_weekend = 1 then 'Weekend' else 'Weekday' end as day_type,
    sum(f.total_amount) as revenue
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
where d.year = 2025
group by p.product_name, d.month_name, day_type
order by revenue desc limit 5;

-- q12: store revenue growth rate (quarterly 2017)
with quarterlysales as (
    select s.store_name, d.year, d.quarter, sum(f.total_amount) as sales
    from fact_sales f
    join dim_store s on f.store_id = s.store_id
    join dim_date d on f.date_id = d.date_id
    where d.year = 2017
    group by s.store_name, d.year, d.quarter
)
select store_name, quarter, sales,
    ((sales - lag(sales) over (partition by store_name order by quarter)) / lag(sales) over (partition by store_name order by quarter)) * 100 as growth_rate
from quarterlysales;

-- q13: supplier contribution
select st.store_name, sup.supplier_name, p.product_name, sum(f.total_amount) as contribution
from fact_sales f
join dim_store st on f.store_id = st.store_id
join dim_supplier sup on f.supplier_id = sup.supplier_id
join dim_product p on f.product_id = p.product_id
group by st.store_name, sup.supplier_name, p.product_name;

-- q14: seasonal analysis
select p.product_name, d.season, sum(f.total_amount) as total_sales
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
group by p.product_name, d.season;

-- q15: store/supplier volatility
with monthlyrev as (
    select st.store_name, sup.supplier_name, d.month_num, sum(f.total_amount) as revenue
    from fact_sales f
    join dim_store st on f.store_id = st.store_id
    join dim_supplier sup on f.supplier_id = sup.supplier_id
    join dim_date d on f.date_id = d.date_id
    group by st.store_name, sup.supplier_name, d.month_num
)
select store_name, supplier_name, month_num, revenue,
    (revenue - lag(revenue) over (partition by store_name, supplier_name order by month_num)) / lag(revenue) over (partition by store_name, supplier_name order by month_num) * 100 as volatility_pct
from monthlyrev;

-- q16: product affinity
select f1.product_id as prod_a, f2.product_id as prod_b, count(*) as frequency
from fact_sales f1
join fact_sales f2 on f1.order_id = f2.order_id and f1.product_id < f2.product_id
group by f1.product_id, f2.product_id
order by frequency desc limit 5;

-- q17: yearly trends (rollup)
select st.store_name, sup.supplier_name, p.product_name, d.year, sum(f.total_amount) as total_revenue
from fact_sales f
join dim_store st on f.store_id = st.store_id
join dim_supplier sup on f.supplier_id = sup.supplier_id
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
group by st.store_name, sup.supplier_name, p.product_name, d.year with rollup;

-- q18: h1 vs h2 revenue
select p.product_name,
    sum(case when d.month_num <= 6 then f.total_amount else 0 end) as h1_revenue,
    sum(case when d.month_num > 6 then f.total_amount else 0 end) as h2_revenue,
    sum(f.total_amount) as yearly_total
from fact_sales f
join dim_product p on f.product_id = p.product_id
join dim_date d on f.date_id = d.date_id
group by p.product_name;

-- q19: high revenue spikes
with dailystats as (
    select product_id, avg(total_amount) as avg_daily_sales from fact_sales group by product_id
)
select f.date_id, p.product_name, f.total_amount, s.avg_daily_sales
from fact_sales f
join dailystats s on f.product_id = s.product_id
join dim_product p on f.product_id = p.product_id
where f.total_amount > (2 * s.avg_daily_sales);

-- q20: view usage
select * from store_quarterly_sales;