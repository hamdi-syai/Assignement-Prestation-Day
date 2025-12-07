

--payments.csv
SELECT 
    p.payment_id,
    p.customer_id,
    p.staff_id,
    p.rental_id,
    p.amount,
    p.payment_date,
    EXTRACT(YEAR FROM p.payment_date) AS year,
    EXTRACT(MONTH FROM p.payment_date) AS month,
    TO_CHAR(p.payment_date, 'Month') AS month_name,
    EXTRACT(QUARTER FROM p.payment_date) AS quarter,
    TO_CHAR(p.payment_date, 'Day') AS day_of_week,
    r.rental_date,
    r.inventory_id,
    i.film_id,
    i.store_id
FROM payment p
LEFT JOIN rental r ON p.rental_id = r.rental_id
LEFT JOIN inventory i ON r.inventory_id = i.inventory_id
ORDER BY p.payment_date, p.payment_id;


--customers.csv
SELECT 
    c.customer_id,
    c.store_id,
    c.first_name,
    c.last_name,
    c.email,
    c.address_id,
    a.city_id,
    a.district,
    ci.city,
    ci.country_id,
    co.country,
    COALESCE(customer_stats.total_revenue, 0) AS total_revenue,
    COALESCE(customer_stats.avg_transaction, 0) AS avg_transaction,
    COALESCE(customer_stats.transaction_count, 0) AS transaction_count,
    customer_stats.first_purchase,
    customer_stats.last_purchase,
    CONCAT(c.first_name, ' ', c.last_name) AS full_name
FROM customer c
LEFT JOIN address a ON c.address_id = a.address_id
LEFT JOIN city ci ON a.city_id = ci.city_id
LEFT JOIN country co ON ci.country_id = co.country_id
LEFT JOIN (
    SELECT 
        customer_id,
        SUM(amount) AS total_revenue,
        AVG(amount) AS avg_transaction,
        COUNT(*) AS transaction_count,
        MIN(payment_date) AS first_purchase,
        MAX(payment_date) AS last_purchase
    FROM payment
    GROUP BY customer_id
) customer_stats ON c.customer_id = customer_stats.customer_id

ORDER BY c.customer_id;


--films.csv
SELECT 
    f.film_id,
    f.title,
    f.description,
    f.release_year,
    f.language_id,
    f.rental_duration,
    f.rental_rate,
    f.length,
    f.replacement_cost,
    f.rating,
    c.name AS category,
    COALESCE(film_rentals.rental_count, 0) AS rental_count

FROM film f
LEFT JOIN film_category fc ON f.film_id = fc.film_id
LEFT JOIN category c ON fc.category_id = c.category_id
LEFT JOIN (
    SELECT 
        i.film_id,
        COUNT(r.rental_id) AS rental_count
    FROM rental r
    JOIN inventory i ON r.inventory_id = i.inventory_id
    GROUP BY i.film_id
) film_rentals ON f.film_id = film_rentals.film_id

ORDER BY f.film_id;


--categories.csv
SELECT 
    c.category_id,
    c.name,
    c.name AS category_name,
    COUNT(DISTINCT f.film_id) AS film_count,
    ROUND(AVG(f.rental_rate)::numeric, 2) AS avg_rental_rate,
    ROUND(AVG(f.length)::numeric, 2) AS avg_length,
    ROUND(AVG(f.replacement_cost)::numeric, 2) AS avg_replacement_cost,
    COALESCE(cat_rentals.total_rentals, 0) AS total_rentals

FROM category c
LEFT JOIN film_category fc ON c.category_id = fc.category_id
LEFT JOIN film f ON fc.film_id = f.film_id
LEFT JOIN (
    SELECT 
        c2.category_id,
        COUNT(r.rental_id) AS total_rentals
    FROM rental r
    JOIN inventory i ON r.inventory_id = i.inventory_id
    JOIN film_category fc2 ON i.film_id = fc2.film_id
    JOIN category c2 ON fc2.category_id = c2.category_id
    GROUP BY c2.category_id
) cat_rentals ON c.category_id = cat_rentals.category_id

GROUP BY c.category_id, c.name, cat_rentals.total_rentals
ORDER BY c.name;

--actors.csv
SELECT 
    a.actor_id,
    a.first_name,
    a.last_name,
    CONCAT(a.first_name, ' ', a.last_name) AS full_name,
    COUNT(fa.film_id) AS film_count

FROM actor a
LEFT JOIN film_actor fa ON a.actor_id = fa.actor_id

GROUP BY a.actor_id, a.first_name, a.last_name
ORDER BY film_count DESC, a.last_name, a.first_name;


--film_actor.csv
SELECT 
    actor_id,
    film_id
FROM film_actor
ORDER BY film_id, actor_id;

--summary.csv
SELECT 
    EXTRACT(YEAR FROM p.payment_date) AS year,
    EXTRACT(MONTH FROM p.payment_date) AS month,
    TO_CHAR(p.payment_date, 'Month') AS month_name,
    SUM(p.amount) AS total_revenue,
    AVG(p.amount) AS avg_transaction,
    COUNT(p.payment_id) AS transaction_count,
    COUNT(DISTINCT p.customer_id) AS unique_customers,
    COUNT(p.payment_id) AS payment_count

FROM payment p

GROUP BY 
    EXTRACT(YEAR FROM p.payment_date),
    EXTRACT(MONTH FROM p.payment_date),
    TO_CHAR(p.payment_date, 'Month')

ORDER BY year, month;


--geographic_summary.csv
SELECT 
    co.country,
    ci.city,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    COALESCE(SUM(customer_rev.total_revenue), 0) AS total_revenue,
    COALESCE(AVG(customer_rev.avg_transaction), 0) AS avg_transaction,
    COALESCE(SUM(customer_rev.transaction_count), 0) AS total_transactions
FROM country co
JOIN city ci ON co.country_id = ci.country_id
JOIN address a ON ci.city_id = a.city_id
JOIN customer c ON a.address_id = c.address_id
LEFT JOIN (
    SELECT 
        customer_id,
        SUM(amount) AS total_revenue,
        AVG(amount) AS avg_transaction,
        COUNT(*) AS transaction_count
    FROM payment
    GROUP BY customer_id
) customer_rev ON c.customer_id = customer_rev.customer_id

GROUP BY co.country, ci.city
ORDER BY total_revenue DESC;

--store_summary.csv
SELECT 
    c.store_id,
    COUNT(DISTINCT c.customer_id) AS customer_count,
    COALESCE(SUM(customer_rev.total_revenue), 0) AS total_revenue,
    COALESCE(AVG(customer_rev.avg_transaction), 0) AS avg_transaction,
    COALESCE(SUM(customer_rev.transaction_count), 0) AS total_transactions,
    CASE 
        WHEN COUNT(DISTINCT c.customer_id) > 0 
        THEN COALESCE(SUM(customer_rev.total_revenue), 0) / COUNT(DISTINCT c.customer_id)
        ELSE 0 
    END AS revenue_per_customer

FROM customer c
LEFT JOIN (
    SELECT 
        customer_id,
        SUM(amount) AS total_revenue,
        AVG(amount) AS avg_transaction,
        COUNT(*) AS transaction_count
    FROM payment
    GROUP BY customer_id
) customer_rev ON c.customer_id = customer_rev.customer_id

GROUP BY c.store_id
ORDER BY c.store_id;


--top_customers.csv
SELECT 
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name) AS full_name,
    c.email,
    co.country,
    ci.city,
    SUM(p.amount) AS total_revenue,
    AVG(p.amount) AS avg_transaction,
    COUNT(p.payment_id) AS transaction_count

FROM customer c
JOIN address a ON c.address_id = a.address_id
JOIN city ci ON a.city_id = ci.city_id
JOIN country co ON ci.country_id = co.country_id
JOIN payment p ON c.customer_id = p.customer_id

GROUP BY 
    c.customer_id, 
    c.first_name, 
    c.last_name, 
    c.email, 
    co.country, 
    ci.city

ORDER BY total_revenue DESC
LIMIT 50;


--top_films.csv
SELECT 
    f.film_id,
    f.title,
    c.name AS category,
    f.rating,
    f.rental_rate,
    f.length,
    
    COUNT(r.rental_id) AS rental_count

FROM film f
LEFT JOIN film_category fc ON f.film_id = fc.film_id
LEFT JOIN category c ON fc.category_id = c.category_id
LEFT JOIN inventory i ON f.film_id = i.film_id
LEFT JOIN rental r ON i.inventory_id = r.inventory_id

GROUP BY 
    f.film_id, 
    f.title, 
    c.name, 
    f.rating, 
    f.rental_rate, 
    f.length

ORDER BY rental_count DESC
LIMIT 50;











SELECT 'Fact Payments' AS table_name, COUNT(*) AS row_count FROM payment
UNION ALL
SELECT 'Dim Customers', COUNT(*) FROM customer
UNION ALL
SELECT 'Dim Films', COUNT(*) FROM film
UNION ALL
SELECT 'Dim Categories', COUNT(*) FROM category
UNION ALL
SELECT 'Dim Actors', COUNT(*) FROM actor
UNION ALL
SELECT 'Bridge Film-Actor', COUNT(*) FROM film_actor;


SELECT 
    'Missing customer_id in payments' AS check_name,
    COUNT(*) AS issue_count
FROM payment
WHERE customer_id IS NULL

UNION ALL

SELECT 
    'Missing film_id in inventory',
    COUNT(*)
FROM inventory
WHERE film_id IS NULL

UNION ALL

SELECT 
    'Customers without country',
    COUNT(*)
FROM customer c
LEFT JOIN address a ON c.address_id = a.address_id
LEFT JOIN city ci ON a.city_id = ci.city_id
LEFT JOIN country co ON ci.country_id = co.country_id
WHERE co.country IS NULL;
