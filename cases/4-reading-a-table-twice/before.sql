select o.order_id, o.customer_id, o.order_date, o.amount
from orders o
where o.order_date = (select max(x.order_date)
                      from orders x
                      where x.customer_id = o.customer_id)
