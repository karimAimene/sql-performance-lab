select order_id, customer_id, amount
from orders
where to_char(order_date, 'YYYY-MM-DD') = '2025-03-15'
