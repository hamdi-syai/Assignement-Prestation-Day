select count(*) from customer c;
select * from store s;
select * from address a;
select * from inventory;
select * from category c;

select count(*) from film f;

select distinct(c.name) as cat, count(f.film_id) from rental r
join inventory i on r.inventory_id  = i.inventory_id 
join film f on f.film_id = i.film_id 
join film_category fc on f.film_id = fc.film_id 
join category c on fc.category_id = c.category_id
group by cat;


select distinct c.store_id st, c.customer_id cus, count(c.customer_id )
from payment p 
join customer c on c.customer_id = p .customer_id 
join staff s on p.staff_id = s.staff_id 
join rental r on r.rental_id = p.rental_id 
group by st, cus

SELECT 
    c.store_id AS store,
    COUNT(DISTINCT c.customer_id) AS total_customers
FROM payment p 
JOIN customer c ON c.customer_id = p.customer_id 
JOIN staff s ON p.staff_id = s.staff_id 
JOIN rental r ON r.rental_id = p.rental_id 
GROUP BY c.store_id;


SELECT 
    c.store_id AS store,
    SUM(p.amount) AS total_revenue
FROM payment p
JOIN customer c ON c.customer_id = p.customer_id
WHERE c.store_id IN (1, 2)
GROUP BY c.store_id;


SELECT 
    c.store_id AS store,
    c.customer_id AS customer,
    SUM(p.amount) AS revenue_per_customer
FROM payment p
JOIN customer c ON c.customer_id = p.customer_id
JOIN staff s ON s.staff_id = p.staff_id
JOIN rental r ON r.rental_id = p.rental_id
WHERE c.store_id IN (1, 2)
GROUP BY 
    c.store_id,
    c.customer_id
ORDER BY 
    c.store_id,
    revenue_per_customer DESC;

select * from payment p 
order by p.payment_date  asc