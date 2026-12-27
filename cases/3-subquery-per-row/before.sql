select c.customer_id, c.name,
       (select count(*)          from orders o where o.customer_id = c.customer_id) as orders,
       (select sum(o.amount)     from orders o where o.customer_id = c.customer_id) as total,
       (select max(o.order_date) from orders o where o.customer_id = c.customer_id) as last_order
from customers c
where c.region = 'North'
