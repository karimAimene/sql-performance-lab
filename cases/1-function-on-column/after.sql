select order_id, customer_id, amount
from orders
where order_date >= date '2025-03-15'
  and order_date <  date '2025-03-16'
