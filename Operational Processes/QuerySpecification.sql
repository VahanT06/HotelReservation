 --   REPORT 1: REVENUE PERFORMANCE BY HOTEL AND PERIOD
 --   Identifies the #1 hotel generating the most revenue from actual 
 --   room sales (best month) versus the #1 hotel based on estimated 
 --   monthly service catalog value.

   
-- WITH MonthlyRoomRevenue AS (
--     SELECT 
--         h.hotel_id, 
--         h.name, 
--         EXTRACT(MONTH FROM b.check_in_date) AS sales_month,
--         EXTRACT(YEAR FROM b.check_in_date) AS sales_year,
--         SUM(b.locked_price) AS actual_room_sales
--     FROM HOTEL h
--     JOIN ROOM_TYPE rt ON h.hotel_id = rt.hotel_id
--     JOIN ROOM r ON rt.type_id = r.type_id 
--     JOIN BOOKING_ROOM br ON r.type_id = br.type_id AND r.room_number = br.room_number
--     JOIN BOOKING b ON br.booking_id = b.booking_id
--     WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed')
--     GROUP BY h.hotel_id, h.name, sales_year, sales_month
-- ),
-- ServiceMenuValue AS (
--     SELECT 
--         h.hotel_id, 
--         h.name,
--         SUM(s.service_price) AS total_service_catalog_value
--     FROM HOTEL h
--     JOIN HOTEL_SERVICE hs ON h.hotel_id = hs.hotel_id
--     JOIN SERVICES s ON hs.service_id = s.service_id
--     GROUP BY h.hotel_id, h.name 
-- )

-- (SELECT 
--     'Top Room Revenue' AS revenue_category, 
--     name AS hotel_name, 
--     ROUND(actual_room_sales::numeric, 2) AS estimated_monthly_revenue
--  FROM MonthlyRoomRevenue 
--  ORDER BY estimated_monthly_revenue DESC 
--  LIMIT 1)

-- UNION ALL

-- (SELECT 
--     'Top Service Revenue' AS revenue_category, 
--     name AS hotel_name, 
--     ROUND((total_service_catalog_value / 12.0)::numeric, 2) AS estimated_monthly_revenue 
--  FROM ServiceMenuValue 
--  ORDER BY estimated_monthly_revenue DESC 
--  LIMIT 1);


 --   REPORT 2: OCCUPANCY AND TREND ANALYSIS
 --   Identifies the most frequently reserved room type within specific 
 --   seasonal periods. Compares total reservations to the current seasonal 
 --   multiplier to help managers adjust pricing for high-demand periods.


-- WITH SeasonalRoomCounts AS (
--     SELECT 
--         sp.start_date,
--         sp.end_date,
--         sp.rate_multiplier AS current_multiplier,
--         rt.name AS room_type_name,
--         COUNT(br.booking_id) AS total_reservations,
--         RANK() OVER(
--             PARTITION BY sp.start_date, sp.end_date 
--             ORDER BY COUNT(br.booking_id) DESC
--         ) as popularity_rank
--     FROM BOOKING b
--     JOIN BOOKING_ROOM br ON b.booking_id = br.booking_id
--     JOIN ROOM r ON br.type_id = r.type_id AND br.room_number = r.room_number -- Fixed Join
--     JOIN ROOM_TYPE rt ON r.type_id = rt.type_id
--     JOIN SEASONAL_PRICING sp 
--         ON b.check_in_date >= sp.start_date 
--         AND b.check_in_date <= sp.end_date
--     WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed', 'Pending')
--     GROUP BY 
--         sp.start_date, 
--         sp.end_date, 
--         sp.rate_multiplier, 
--         rt.name
-- )

-- SELECT 
--     start_date AS season_start,
--     end_date AS season_end,
--     room_type_name AS most_popular_room_type,
--     total_reservations AS times_booked,
--     current_multiplier
-- FROM SeasonalRoomCounts
-- WHERE popularity_rank = 1
-- ORDER BY season_start ASC;



--    REPORT 3: Customer loyalty tiering
--    Identifying top contributors—guests with the highest specific loyalty tier status—to 
--    generate customized promotional offers or "loyalty rewards" reports. 


-- SELECT u.first_name, u.last_name, u.email, 
--     u.phone_number, g.loyalty_points, g.loyalty_tier
-- FROM guest g
-- JOIN users u on g.guest_id = u.user_id
-- ORDER BY g.loyalty_points DESC
-- LIMIT 100;


--    REPORT 4: Review and quality control 
--    Generating a report of hotels receiving the lowest rating in review records. This allows 
--    the manager to target specific hotels for service improvements based on the feedback comment 
--    and see if they still have a high demand. 


-- WITH HotelScores AS (
--     SELECT 
--         h.hotel_id,
--         h.name,
--         ROUND(AVG(r.rating)::numeric, 2) AS mean_rating
--     FROM HOTEL h
--     JOIN REVIEW r ON h.hotel_id = r.hotel_id
--     GROUP BY h.hotel_id, h.name
-- ),
-- HotelDemand AS (
--     SELECT 
--         rt.hotel_id,
--         COUNT(br.booking_id) AS total_bookings
--     FROM ROOM_TYPE rt
--     JOIN ROOM r ON rt.type_id = r.type_id
--     JOIN BOOKING_ROOM br ON r.type_id = br.type_id AND r.room_number = br.room_number
--     JOIN BOOKING b ON br.booking_id = b.booking_id
--     WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed', 'Pending')
--     GROUP BY rt.hotel_id
-- )
-- SELECT 
--     hs.name AS hotel_name,
--     hs.mean_rating AS hotel_average_rating,
--     hd.total_bookings AS historical_demand,
--     r.rating AS specific_review_score,
--     r.comment AS improvement_feedback
-- FROM HotelScores hs
-- JOIN HotelDemand hd ON hs.hotel_id = hd.hotel_id
-- JOIN REVIEW r ON hs.hotel_id = r.hotel_id
-- WHERE r.rating <= 3 
-- ORDER BY hs.mean_rating ASC, r.rating ASC
-- LIMIT 100;


--    REPORT 5: Rooms never booked  
--    Identify the underused inventory by finding rooms that did not appear in any booking records. 


-- SELECT 
--     h.name AS hotel_name,
--     rt.name AS room_category,
--     r.room_number,
--     r.status AS current_physical_status
-- FROM ROOM r
-- JOIN ROOM_TYPE rt ON r.type_id = rt.type_id
-- JOIN HOTEL h ON rt.hotel_id = h.hotel_id
-- LEFT JOIN BOOKING_ROOM br 
--     ON r.type_id = br.type_id 
--     AND r.room_number = br.room_number
-- WHERE br.booking_id IS NULL
-- ORDER BY h.name, r.room_number;

-- JOIN Queries

-- 1. INNER JOIN 
-- SELECT u.first_name, u.last_name, h.name, r.room_number, b.booking_date, bl.payment_date
-- FROM guest g JOIN booking b
-- ON g.guest_id = b.guest_id
-- JOIN users u
-- ON u.user_id = g.guest_id
-- JOIN booking_room br 
-- ON b.booking_id = br.booking_id
-- JOIN room r 
-- ON r.type_id = br.type_id AND r.room_number = br.room_number
-- JOIN room_type rt
-- ON r.type_id = rt.type_id
-- JOIN hotel h
-- ON rt.hotel_id = h.hotel_id
-- JOIN invoice i 
-- ON i.booking_id = b.booking_id
-- JOIN billing bl
-- ON bl.billing_id = i.billing_id
-- WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed');

-- 2. LEFT JOIN
-- SELECT h.name, r.comment, r.rating
-- FROM hotel h
-- LEFT JOIN review r
-- ON h.hotel_id = r.hotel_id
-- ORDER BY h.name;

-- 3. RIGHT JOIN or FULL OUTER JOIN
-- SELECT 
--     rt.name AS room_type_name,
--     br.booking_id
-- FROM ROOM_TYPE rt
-- FULL OUTER JOIN BOOKING_ROOM br ON rt.type_id = br.type_id
-- WHERE rt.type_id IS NULL OR br.booking_id IS NULL;

-- 4. JOIN with aggregation 
-- WITH MonthlyRoomRevenue AS (
--     SELECT 
--         h.hotel_id, 
--         h.name, 
--         EXTRACT(MONTH FROM i.issue_date) AS sales_month,
--         EXTRACT(YEAR FROM i.issue_date) AS sales_year,
--         SUM(b.locked_price) AS actual_room_sales 
--     FROM HOTEL h
--     JOIN ROOM_TYPE rt ON h.hotel_id = rt.hotel_id
--     JOIN ROOM r ON rt.type_id = r.type_id
--     JOIN BOOKING_ROOM br ON r.type_id = br.type_id AND r.room_number = br.room_number
--     JOIN BOOKING b ON br.booking_id = b.booking_id
--     JOIN INVOICE i ON b.booking_id = i.booking_id 
--     WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed')
--     GROUP BY h.hotel_id, h.name, sales_year, sales_month
-- ),
-- ServiceRevenue AS (
--     SELECT 
--         h.hotel_id, 
--         SUM(s.service_price) AS total_service_catalog_value
--     FROM HOTEL h
--     JOIN HOTEL_SERVICE hs ON h.hotel_id = hs.hotel_id
--     JOIN SERVICES s ON hs.service_id = s.service_id
--     GROUP BY h.hotel_id
-- )

-- SELECT 
--     mr.hotel_id, 
--     mr.name, 
--     mr.sales_month, 
--     mr.sales_year, 
--     mr.actual_room_sales,
--     ROUND((mr.actual_room_sales + (sr.total_service_catalog_value / 12.0))::numeric, 2) AS total_revenue
-- FROM MonthlyRoomRevenue mr
-- JOIN ServiceRevenue sr ON mr.hotel_id = sr.hotel_id
-- ORDER BY mr.sales_year DESC, mr.sales_month DESC;

-- Subqueries

-- 1. Subquery in SELECT clause

--    SUBQUERY TYPE 1: IN SELECT CLAUSE (Market Benchmarking)
--    Requirement: Show hotels whose average rating is above the overall average.
--    Business Value: Helps identify hotels performing above the market average.

-- SELECT 
--     h.name AS hotel_name,
--     ROUND(AVG(r.rating)::numeric, 2) AS hotel_avg_rating,
--     (SELECT ROUND(AVG(rating)::numeric, 2) FROM REVIEW) AS market_overall_average
-- FROM HOTEL h
-- JOIN REVIEW r ON h.hotel_id = r.hotel_id
-- GROUP BY h.hotel_id, h.name
-- HAVING AVG(r.rating) > (SELECT AVG(rating) FROM REVIEW)
-- ORDER BY hotel_avg_rating DESC;

-- 2. In FROM clause
-- Business Value: Helps managers identify which specific room types are 
-- in high demand across the entire chain.

-- SELECT 
--     h.name AS hotel_name,
--     rt.name AS room_category,
--     popularity_data.total_stays
-- FROM HOTEL h
-- JOIN ROOM_TYPE rt ON h.hotel_id = rt.hotel_id
-- JOIN (
--     SELECT 
--         br.type_id, 
--         COUNT(br.booking_id) AS total_stays
--     FROM BOOKING_ROOM br
--     JOIN BOOKING b ON br.booking_id = b.booking_id
--     WHERE b.status IN ('Completed', 'Checked-In', 'Confirmed', 'Pending')
--     GROUP BY br.type_id
-- ) AS popularity_data ON rt.type_id = popularity_data.type_id
-- ORDER BY popularity_data.total_stays DESC;

-- 3. Correlated subquery
-- A correlated comparison to find services that are priced at least 50% higher than 
-- the average service price at that same hotel.
-- Business Value: Helps management identify "Premium" or "Luxury" service offerings that 
-- might require special marketing.

-- SELECT 
--     h.name AS hotel_name,
--     s.service_name,
--     s.service_price
-- FROM HOTEL h
-- JOIN HOTEL_SERVICE hs ON h.hotel_id = hs.hotel_id
-- JOIN SERVICES s ON hs.service_id = s.service_id
-- WHERE s.service_price > (
--     SELECT AVG(s2.service_price) * 1.5
--     FROM SERVICES s2
--     JOIN HOTEL_SERVICE hs2 ON s2.service_id = hs2.service_id
--     WHERE hs2.hotel_id = h.hotel_id
-- )
-- ORDER BY h.name, s.service_price DESC;


-- VIEW: vw_hotel_details
-- Logic: Satisfies Operational Process 9 by aggregating hotel information, 
--        room pricing ranges, and available amenities into a single readable format.

-- CREATE OR REPLACE VIEW vw_hotel_details AS
-- SELECT 
--     h.hotel_id,
--     h.name AS hotel_name,
--     h.city,
--     h.street,
--     h.star_rating,
--     h.avg_review_score AS average_rating,
--     -- Get lowest and highest room prices for the "Price Range"
--     (SELECT MIN(base_price) FROM ROOM_TYPE rt WHERE rt.hotel_id = h.hotel_id) AS starting_price,
--     (SELECT MAX(base_price) FROM ROOM_TYPE rt WHERE rt.hotel_id = h.hotel_id) AS max_price,
--     -- List all room types 
--     (SELECT STRING_AGG(DISTINCT rt.name, ', ') 
--      FROM ROOM_TYPE rt WHERE rt.hotel_id = h.hotel_id) AS room_types_available,
--     -- List all services 
--     (SELECT STRING_AGG(DISTINCT s.service_name, ', ') 
--      FROM HOTEL_SERVICE hs 
--      JOIN SERVICES s ON hs.service_id = s.service_id 
--      WHERE hs.hotel_id = h.hotel_id) AS amenities
-- FROM HOTEL h;

-- SELECT * FROM vw_hotel_details;



-- Availability Search with Dynamic Pricing
-- Logic: Guest searches for available rooms in a specific city for specific dates.
-- It applies the seasonal multiplier to show the exact dynamic price.

-- SELECT 
--     h.name AS hotel_name,
--     rt.name AS room_type,
--     r.room_number,
--     rt.base_price,
--     COALESCE(sp.rate_multiplier, 1.0) AS active_multiplier,
--     ROUND((rt.base_price * COALESCE(sp.rate_multiplier, 1.0))::numeric, 2) AS dynamic_daily_rate
-- FROM HOTEL h
-- JOIN ROOM_TYPE rt ON h.hotel_id = rt.hotel_id
-- JOIN ROOM r ON rt.type_id = r.type_id
-- LEFT JOIN SEASONAL_PRICING sp 
--     ON rt.type_id = sp.type_id 
--     AND '2025-06-15' BETWEEN sp.start_date AND sp.end_date
-- WHERE h.city = 'Leonberg' 
--   AND check_room_availability(r.type_id, r.room_number, '2025-06-15', '2025-06-20') = TRUE
-- ORDER BY dynamic_daily_rate ASC;

-- Dervied attributes

-- ALTER TABLE BOOKING
-- ADD COLUMN duration_of_stay INT GENERATED ALWAYS AS (check_out_date - check_in_date) STORED;

-- ALTER TABLE INVOICE
-- ADD COLUMN tax NUMERIC GENERATED ALWAYS AS (base_amount * 0.10) STORED,
-- ADD COLUMN total_due NUMERIC GENERATED ALWAYS AS (base_amount * 1.10) STORED;

-- CREATE OR REPLACE VIEW vw_manager_stats AS
-- SELECT 
--     m.man_id AS manager_id,
--     u.first_name,
--     u.last_name,
--     m.department,
--     h.hotel_id,
--     h.name AS hotel_name,
    
--     (
--         SELECT COUNT(DISTINCT ss.sg_id)
--         FROM staff_service ss
--         JOIN SERVICES s ON ss.service_id = s.service_id 
--         JOIN HOTEL_SERVICE hs ON s.service_id = hs.service_id
--         WHERE hs.hotel_id = h.hotel_id
--     ) AS total_service_givers_managed

-- FROM MANAGER m
-- JOIN USERS u ON m.man_id = u.user_id
-- JOIN HOTEL h ON m.man_id = h.man_id;

-- SELECT * FROM vw_manager_stats;