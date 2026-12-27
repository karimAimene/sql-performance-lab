-- Run as SQLLAB. 20,000 customers and 400,000 orders over two years.
whenever sqlerror exit failure
create table customers (
  customer_id number primary key,
  name        varchar2(60) not null,
  region      varchar2(20) not null
);
create table orders (
  order_id    number primary key,
  order_ref   varchar2(12) not null, -- digits, but stored as text
  customer_id number not null references customers,
  order_date  date not null,
  amount      number(10,2) not null,
  note        varchar2(100)
);

insert into customers
select level, 'Customer ' || level,
       case mod(level, 4) when 0 then 'North' when 1 then 'South' when 2 then 'East' else 'West' end
from dual connect by level <= 20000;

-- ora_hash gives values that look random but are the same on every run
insert into orders
select n, to_char(1000000 + n), 1 + ora_hash(n, 19999, 1),
       date '2024-01-01' + ora_hash(n, 730 * 86400 - 1, 2) / 86400,
       10 + ora_hash(n, 99000, 3) / 100, rpad('note ', 80, 'x')
from (select (a.n - 1) * 1000 + b.n as n
      from (select level n from dual connect by level <= 400) a,
           (select level n from dual connect by level <= 1000) b);
commit;

create unique index orders_ref_ix on orders (order_ref);
create index orders_date_ix on orders (order_date);
create index orders_customer_ix on orders (customer_id);

exec dbms_stats.gather_schema_stats(user)
