select order_id, customer_id, order_date, amount
from (select order_id, customer_id, order_date, amount,
             rank() over (partition by customer_id order by order_date desc) as position
      from orders)
where position = 1
