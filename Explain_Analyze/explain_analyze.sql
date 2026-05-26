-- 1. idx_hotel_city on HOTEL (city)
-- The most common action a user takes is searching 
-- for a hotel in a specific destination. 
-- This index prevents the database from scanning every hotel in the world 
-- to find ones in a single city, drastically reducing website load times for search results.
-- DROP INDEX IF EXISTS idx_hotel_city;

-- EXPLAIN ANALYZE 
-- SELECT h.name AS hotel_name, rt.name AS room_type, r.room_number, rt.base_price
-- FROM HOTEL h
-- JOIN ROOM_TYPE rt ON h.hotel_id = rt.hotel_id
-- JOIN ROOM r ON rt.type_id = r.type_id
-- WHERE h.city = 'Leonberg';

-- 2. idx_booking_dates on BOOKING (check_in_date, check_out_date)

-- Room availability queries and financial reports 
-- heavily rely on date range filtering. This composite 
-- B-Tree index speeds up the check_room_availability function 
-- by quickly isolating overlapping date ranges.
-- DROP INDEX IF EXISTS idx_booking_dates;

-- EXPLAIN ANALYZE 
-- SELECT 1 
-- FROM BOOKING b
-- WHERE b.status NOT IN ('Cancelled', 'No-Show', 'Completed') 
--   AND '2025-06-15' < b.check_out_date 
--   AND '2025-06-20' > b.check_in_date;

-- 3. idx_booking_room_search on BOOKING_ROOM (type_id, room_number)

-- This associative table will grow massive as 
-- bookings are made. Filtering by room composite 
-- keys is required constantly to check room status. This 
-- composite index speeds up those specific multi-column joins.
-- DROP INDEX IF EXISTS idx_booking_room_search;

-- EXPLAIN ANALYZE 
-- SELECT * FROM BOOKING_ROOM br
-- JOIN BOOKING b ON br.booking_id = b.booking_id
-- WHERE br.type_id = 33 
--   AND br.room_number = '650';

-- 4. idx_review_hotel on REVIEW (hotel_id)

-- Whenever a user clicks on a hotel, the system runs
-- an aggregate query to calculate the average review 
-- score (Report 4 / Procedure 3). Indexing the foreign 
-- key speeds up this aggregation so the hotel page loads instantly.
-- DROP INDEX IF EXISTS idx_review_hotel;

-- EXPLAIN ANALYZE 
-- SELECT ROUND(AVG(rating)::numeric, 2) 
-- FROM REVIEW
-- WHERE hotel_id = 20;

-- 5. idx_billing_payment_date on BILLING (payment_date)

-- Accounting and revenue reports (Report 1) filter by financial 
-- quarters or months. Indexing the payment date ensures that generating 
-- end-of-month financial statements does not lag the system.
-- DROP INDEX IF EXISTS idx_billing_payment_date;

-- EXPLAIN ANALYZE 
-- SELECT billing_ID, payment_date, amount_paid 
-- FROM BILLING
-- WHERE payment_date BETWEEN '2025-01-01' AND '2025-01-31';

-- 6. idx_seasonal_dates on SEASONAL_PRICING (start_date, end_date)
-- Dynamic pricing is calculated in real-time every single 
-- time a customer searches for a room (which is the most 
-- common action on a hotel booking site). If the system 
-- lags while trying to figure out the correct price for 
-- a specific date, the customer experiences a slow website 
-- and may abandon their booking. This index ensures that 
-- exact price calculations appear instantly.
-- DROP INDEX IF EXISTS idx_seasonal_dates;

-- EXPLAIN ANALYZE 
-- SELECT rate_multiplier 
-- FROM SEASONAL_PRICING
-- WHERE type_id = 33 
--   AND '2025-06-15' BETWEEN start_date AND end_date;