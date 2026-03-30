
create database walmart_dw;
use walmart_dw;

create table dim_customer (
    customer_id varchar(20) primary key,
    gender varchar(10),
    age_group varchar(10),
    occupation int,
    city_category varchar(5),
    stay_in_current_city_years varchar(5),
    marital_status int
);

create table dim_product (
    product_id varchar(20) primary key,
    product_category varchar(50),
    product_name varchar(255)
);

create table dim_store (
    store_id int primary key,
    store_name varchar(100)
);

create table dim_supplier (
    supplier_id int primary key,
    supplier_name varchar(100)
);

create table dim_date (
    date_id date primary key,
    day_name varchar(10),
    month_name varchar(10),
    month_num int,
    quarter int,
    year int,
    is_weekend boolean,
    season varchar(10)
);

create table fact_sales (
    transaction_id int auto_increment primary key,
    customer_id varchar(20),
    product_id varchar(20),
    store_id int,
    supplier_id int,
    date_id date,
    order_id int,
    quantity int,
    price_per_unit decimal(10, 2),
    total_amount decimal(12, 2),
    
    -- define foreign keys for star schema
    foreign key (customer_id) references dim_customer(customer_id),
    foreign key (product_id) references dim_product(product_id),
    foreign key (store_id) references dim_store(store_id),
    foreign key (supplier_id) references dim_supplier(supplier_id),
    foreign key (date_id) references dim_date(date_id)
);

create view store_quarterly_sales as
select s.store_name, d.year, d.quarter, sum(f.total_amount) as total_sales
from fact_sales f
join dim_store s on f.store_id = s.store_id
join dim_date d on f.date_id = d.date_id
group by s.store_name, d.year, d.quarter
order by s.store_name, d.year, d.quarter;


create index idx_fs_prod on fact_sales (product_id);
create index idx_fs_cust on fact_sales (customer_id);
create index idx_fs_store on fact_sales (store_id);
create index idx_fs_supp on fact_sales (supplier_id);
create index idx_fs_date on fact_sales (date_id);