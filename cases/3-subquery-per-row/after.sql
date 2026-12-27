select c.customer_id, c.name,
       count(o.order_id) as orders, sum(o.amount) as total, max(o.order_date) as last_order
from customers c
left join orders o on o.customer_id = c.customer_id
where c.region = 'North'
group by c.customer_id, c.name
