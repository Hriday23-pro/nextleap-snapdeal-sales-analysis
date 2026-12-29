-- Snapdeal - Sales, Customers and Products
-- Hriday Pratim Barman | PostgreSQL (pgAdmin)
-- Tables: order_list (500 orders), order_details (1,500 order lines), sales_target (36 rows)
-- Orders run from 1 Apr 2018 to 31 Mar 2019 (one Indian financial year)


------------------------------------------------------------
-- STEP 0: Make the tables
------------------------------------------------------------

-- run this line on its own first,
-- then open a new query window connected to snapdeal and run everything below
create database snapdeal;

drop table if exists order_details, order_list, sales_target;

-- order id looks like 'B-25601', so it is text, not a number
create table order_list (
    order_id text primary key,
    order_date date,
    customer_name text,
    state text,
    city text
);

create table order_details (
    order_id text references order_list(order_id),
    amount numeric(10,2),
    profit numeric(10,2),
    quantity int,
    category text,
    sub_category text
);

create table sales_target (
    month_of_order_date date,
    category text,
    target numeric(10,2)
);

-- load the csv files (pgAdmin: right click table > Import/Export > csv, header on)
-- \copy order_list    from 'order_list.csv'    with (format csv, header true);
-- \copy order_details from 'order_details.csv' with (format csv, header true);
-- \copy sales_target  from 'sales_target.csv'  with (format csv, header true);


------------------------------------------------------------
-- STEP 1: Check the data
------------------------------------------------------------

-- how many orders, order lines, customers, and which dates
-- there is no customer id, and the same first name shows up in many cities
-- (for example 5 different Shreyas in 5 states), so a customer = name + city
select
    (select count(*) from order_list) as orders,
    (select count(distinct order_id) from order_list) as unique_orders,
    (select count(*) from order_details) as order_lines,
    (select count(distinct customer_name) from order_list) as customer_names,
    (select count(distinct (customer_name, city)) from order_list) as customers,
    (select min(order_date) from order_list) as first_order,
    (select max(order_date) from order_list) as last_order;

-- total sales and profit for the whole year
select
    sum(amount) as total_sales,
    sum(profit) as total_profit,
    round(100.0 * sum(profit) / sum(amount), 2) as profit_margin_pct
from order_details;


------------------------------------------------------------
-- STEP 2: Add a region
-- The data has state but no region.
-- I group states the way India's Zonal Councils do.
------------------------------------------------------------

alter table order_list add column region text;

update order_list
set region = case
    when state in ('Punjab', 'Delhi', 'Haryana', 'Himachal Pradesh',
                   'Jammu and Kashmir', 'Rajasthan') then 'North'
    when state in ('Uttar Pradesh', 'Madhya Pradesh') then 'Central'
    when state in ('Bihar', 'West Bengal') then 'East'
    when state in ('Maharashtra', 'Gujarat', 'Goa') then 'West'
    when state in ('Karnataka', 'Kerala', 'Andhra Pradesh', 'Tamil Nadu') then 'South'
    when state in ('Nagaland', 'Sikkim') then 'North East'
end;

-- check: every order got a region, and sales in each region
select
    o.region,
    count(distinct o.order_id) as orders,
    sum(d.amount) as total_sales
from order_list o
join order_details d on d.order_id = o.order_id
group by o.region
order by total_sales desc;


------------------------------------------------------------
-- Q1: Top 3 customers in each region by total sales
-- rank() gives the same rank when two customers have the same sales
-- customer = name + city
------------------------------------------------------------

with customer_sales as (
    select
        o.customer_name,
        o.city,
        o.region,
        sum(d.amount) as total_sales
    from order_list o
    join order_details d on d.order_id = o.order_id
    group by o.customer_name, o.city, o.region
),
ranked as (
    select
        customer_name,
        city,
        region,
        total_sales,
        rank() over (partition by region order by total_sales desc) as sales_rank
    from customer_sales
)
select customer_name, city, region, total_sales, sales_rank
from ranked
where sales_rank <= 3
order by region, sales_rank;


------------------------------------------------------------
-- Q2: Products that sell less than the average of their category
-- product = sub category
------------------------------------------------------------

with product_sales as (
    select
        category,
        sub_category,
        sum(amount) as product_sales
    from order_details
    group by category, sub_category
),
with_average as (
    select
        sub_category,
        category,
        product_sales,
        round(avg(product_sales) over (partition by category), 2) as avg_category_sales
    from product_sales
)
select
    sub_category,
    category,
    product_sales,
    avg_category_sales,
    product_sales - avg_category_sales as sales_difference
from with_average
order by category, sales_difference;

-- only the products below their category average
with product_sales as (
    select
        category,
        sub_category,
        sum(amount) as product_sales
    from order_details
    group by category, sub_category
),
with_average as (
    select
        sub_category,
        category,
        product_sales,
        round(avg(product_sales) over (partition by category), 2) as avg_category_sales
    from product_sales
)
select
    sub_category,
    category,
    product_sales,
    avg_category_sales,
    product_sales - avg_category_sales as sales_difference
from with_average
where product_sales < avg_category_sales
order by sales_difference;


------------------------------------------------------------
-- Q3: Sales of each product in each quarter, and the change from the quarter before
-- Quarters follow the Indian financial year:
-- Q1 = Apr-Jun 2018, Q2 = Jul-Sep 2018, Q3 = Oct-Dec 2018, Q4 = Jan-Mar 2019
------------------------------------------------------------

with quarterly as (
    select
        d.sub_category,
        case
            when extract(month from o.order_date) in (4, 5, 6) then 'Q1'
            when extract(month from o.order_date) in (7, 8, 9) then 'Q2'
            when extract(month from o.order_date) in (10, 11, 12) then 'Q3'
            else 'Q4'
        end as quarter,
        sum(d.amount) as total_sales
    from order_list o
    join order_details d on d.order_id = o.order_id
    group by d.sub_category, quarter
)
select
    sub_category,
    quarter,
    total_sales,
    total_sales - lag(total_sales) over (partition by sub_category order by quarter) as sales_change
from quarterly
order by sub_category, quarter;

-- extra: total sales in each quarter for the whole company
select
    case
        when extract(month from o.order_date) in (4, 5, 6) then 'Q1'
        when extract(month from o.order_date) in (7, 8, 9) then 'Q2'
        when extract(month from o.order_date) in (10, 11, 12) then 'Q3'
        else 'Q4'
    end as quarter,
    sum(d.amount) as total_sales,
    sum(d.profit) as total_profit
from order_list o
join order_details d on d.order_id = o.order_id
group by quarter
order by quarter;


------------------------------------------------------------
-- Q4: How often each customer orders in each year, and the top 5
-- year = calendar year (2018 has Apr-Dec, 2019 has Jan-Mar)
-- customer = name + city
------------------------------------------------------------

with customer_orders as (
    select
        customer_name,
        city,
        extract(year from order_date)::int as year,
        count(distinct order_id) as total_orders
    from order_list
    group by customer_name, city, extract(year from order_date)
),
ranked as (
    select
        customer_name,
        city,
        year,
        total_orders,
        rank() over (partition by year order by total_orders desc) as order_rank
    from customer_orders
)
select customer_name, city, year, total_orders, order_rank
from ranked
where order_rank <= 5
order by year, order_rank, customer_name;


-- extra: the full financial year (Apr 2018 - Mar 2019) in one go
with customer_orders as (
    select
        customer_name,
        city,
        count(distinct order_id) as total_orders
    from order_list
    group by customer_name, city
),
ranked as (
    select
        customer_name,
        city,
        total_orders,
        rank() over (order by total_orders desc) as order_rank
    from customer_orders
)
select customer_name, city, total_orders, order_rank
from ranked
where order_rank <= 5
order by order_rank, customer_name;

-- extra: how many customers ordered once, twice, three times and so on
select
    total_orders,
    count(*) as customers
from (
    select customer_name, city, count(distinct order_id) as total_orders
    from order_list
    group by customer_name, city
) t
group by total_orders
order by total_orders;


------------------------------------------------------------
-- Q5: Best selling products in each region
------------------------------------------------------------

with region_sales as (
    select
        d.sub_category,
        o.region,
        sum(d.amount) as total_sales
    from order_list o
    join order_details d on d.order_id = o.order_id
    group by d.sub_category, o.region
)
select
    sub_category,
    region,
    total_sales,
    rank() over (partition by region order by total_sales desc) as sales_rank
from region_sales
order by region, sales_rank;

-- top 3 products in each region, with their profit in that region
-- a big seller is not always a profitable one
with region_sales as (
    select
        d.sub_category,
        o.region,
        sum(d.amount) as total_sales,
        sum(d.profit) as total_profit
    from order_list o
    join order_details d on d.order_id = o.order_id
    group by d.sub_category, o.region
),
ranked as (
    select
        sub_category,
        region,
        total_sales,
        total_profit,
        rank() over (partition by region order by total_sales desc) as sales_rank
    from region_sales
)
select
    region,
    sales_rank,
    sub_category,
    total_sales,
    total_profit,
    round(100.0 * total_profit / total_sales, 1) as profit_margin_pct
from ranked
where sales_rank <= 3
order by region, sales_rank;


------------------------------------------------------------
-- EXTRA: Products that sell a lot but make little or no profit
------------------------------------------------------------

select
    category,
    sub_category,
    sum(amount) as total_sales,
    sum(profit) as total_profit,
    round(100.0 * sum(profit) / sum(amount), 2) as profit_margin_pct
from order_details
group by category, sub_category
order by total_sales desc;
