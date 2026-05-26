-- Stored Functions and Procedures 

-- Function 1. Calculate total booking cost 
-- Input: booking dates, room base price, seasonal multiplier 
-- Output: final booking amount 
-- Business logic: Computes price based on stay duration and pricing rules. 

-- CREATE OR REPLACE FUNCTION total_booking_cost(p_booking_id INT)
-- RETURNS NUMERIC AS $$
-- DECLARE
-- 	v_duration INTEGER;
--     v_total_calculated_price NUMERIC;
-- BEGIN
--     -- 1. Determine Duration
--     SELECT GREATEST(check_out_date - check_in_date, 1)
--     INTO v_duration
--     FROM BOOKING
--     WHERE booking_id = p_booking_id;

--     -- 2. Calculate the price for all rooms in the booking
--     -- This joins BOOKING_ROOM to get all rooms, then ROOM_TYPE for prices,
--     -- and SEASONAL_PRICING to find the multiplier active on the check-in date.
--     SELECT SUM(rt.base_price * COALESCE(sp.rate_multiplier, 1.0))
--     INTO v_total_calculated_price
--     FROM BOOKING b
--     JOIN BOOKING_ROOM br ON b.booking_id = br.booking_id
--     JOIN ROOM_TYPE rt ON br.type_id = rt.type_id
--     LEFT JOIN SEASONAL_PRICING sp ON rt.type_id = sp.type_id 
--         AND b.check_in_date BETWEEN sp.start_date AND sp.end_date
--     WHERE b.booking_id = p_booking_id;

--     -- 3. Return (Daily Sum * Duration) rounded to 2 decimals
--     RETURN ROUND((v_total_calculated_price * v_duration), 2);
-- END;
-- $$ LANGUAGE plpgsql;


-- SELECT total_booking_cost(54) AS test_calculation;
-- SELECT * FROM booking b

-- Function 2. Calculate average rating of a hotel 
-- Input: hotel_id 
-- Output: average rating 
-- Business logic: Used in hotel listing pages and manager reports.

-- CREATE OR REPLACE FUNCTION avg_hotel_rating(h_id INT)
-- RETURNS numeric AS $$
-- DECLARE
-- 		avg_rating numeric;
-- BEGIN
-- 		SELECT COALESCE(ROUND(AVG(r.rating):: numeric, 2), 0.00) INTO avg_rating
-- 		FROM review r
-- 		WHERE r.hotel_id = h_id;

-- 		RETURN avg_rating;
-- END;
-- $$ LANGUAGE plpgsql;

-- SELECT avg_hotel_rating(20) as ahr
-- SELECT h.hotel_id, ROUND(AVG(r.rating), 2) 
-- FROM review r
-- JOIN hotel h
-- ON r.hotel_id = h.hotel_id
-- GROUP BY h.hotel_id
-- ORDER BY h.hotel_id ASC;



 -- FUNCTION 3: check_room_availability
 -- Inputs: p_type_id, p_room_num, p_start_date, p_end_date
 -- Output: BOOLEAN (TRUE if room is free, FALSE if occupied)
 -- Business Logic: Ignores 'Cancelled' and 'No-Show' status to release inventory.


-- CREATE OR REPLACE FUNCTION check_room_availability(
--     p_type_id INT, 
--     p_room_num VARCHAR, 
--     p_start_date DATE, 
--     p_end_date DATE
-- )
-- RETURNS BOOLEAN AS $$
-- DECLARE
--     v_is_occupied BOOLEAN;
-- BEGIN
--     SELECT EXISTS (
--         SELECT 1 
--         FROM BOOKING_ROOM br
--         JOIN BOOKING b ON br.booking_id = b.booking_id
--         WHERE br.type_id = p_type_id 
--           AND br.room_number = p_room_num
--           -- Only count bookings that are actually using the room
--           AND b.status NOT IN ('Cancelled', 'No-Show', 'Completed') 
--           -- The Overlap Logic:
--           AND p_start_date < b.check_out_date 
--           AND p_end_date > b.check_in_date
--     ) INTO v_is_occupied;

--     -- If the overlap exists, the room is NOT available.
--     RETURN NOT v_is_occupied;
-- END;
-- $$ LANGUAGE plpgsql;

-- SELECT type_id, room_number, check_in_date, check_out_date, status
-- FROM BOOKING b
-- JOIN BOOKING_ROOM br ON b.booking_id = br.booking_id
-- WHERE b.status = 'Checked-In'
-- LIMIT 1;

-- SELECT check_room_availability(33, '650', '2026-04-29', '2026-04-30') AS is_available;



--    PROCEDURE 1: confirm_booking_after_payment
--    Input: p_booking_id, p_amount_paid, p_payment_method
--    Action: Updates booking status, inserts billing record, generates invoice


-- CREATE OR REPLACE PROCEDURE confirm_booking_after_payment(
--     p_booking_id INT,
--     p_amount_paid NUMERIC,
--     p_payment_method VARCHAR
-- )
-- LANGUAGE plpgsql
-- AS $$
-- DECLARE
--     v_current_status VARCHAR;
--     v_new_billing_id INT;
--     v_new_invoice_id INT;
-- BEGIN
--     -- 1. Check current status
--     SELECT status INTO v_current_status
--     FROM BOOKING
--     WHERE booking_id = p_booking_id;

--     IF v_current_status IS NULL THEN
--         RAISE EXCEPTION 'Booking ID % does not exist.', p_booking_id;
--     ELSIF v_current_status IN ('Completed', 'Cancelled') THEN
--         RAISE EXCEPTION 'Cannot process payment. Booking % is already %.', p_booking_id, v_current_status;
--     END IF;

--     -- 2. Generate Next IDs (Since you are not using SERIAL)
--     SELECT COALESCE(MAX(billing_ID), 0) + 1 INTO v_new_billing_id FROM BILLING;
--     SELECT COALESCE(MAX(invoice_id), 0) + 1 INTO v_new_invoice_id FROM INVOICE;

--     -- 3. Insert Billing
--     INSERT INTO BILLING (billing_ID, payment_date, amount_paid, payment_method)
--     VALUES (v_new_billing_id, CURRENT_DATE, p_amount_paid, p_payment_method);

--     -- 4. Update Booking Status (if it hasn't checked in yet)
--     IF v_current_status = 'Pending' THEN
--         UPDATE BOOKING SET status = 'Confirmed' WHERE booking_id = p_booking_id;
--     END IF;

--     -- 5. Generate Invoice
--     INSERT INTO INVOICE (invoice_id, booking_id, billing_ID, issue_date, inv_status, base_amount)
--     VALUES (v_new_invoice_id, p_booking_id, v_new_billing_id, CURRENT_DATE, 'Paid', p_amount_paid);

--     RAISE NOTICE 'Payment processed. Booking % Confirmed.', p_booking_id;
-- END;
-- $$;

-- CALL confirm_booking_after_payment(1, 21490.77, 'Debit Card');


--    PROCEDURE 2: cancel_expired_pending_bookings
--    Input: p_current_date (allows testing future dates)
--    Action: Finds pending bookings past payment deadline and marks them cancelled.

-- CREATE OR REPLACE PROCEDURE cancel_expired_pending_bookings(
--     p_current_date DATE
-- )
-- LANGUAGE plpgsql
-- AS $$
-- DECLARE
--     v_cancelled_count INT;
-- BEGIN
--     -- Cancel Pending bookings that are older than 2 days OR where check-in is today
--     WITH updated_bookings AS (
--         UPDATE BOOKING
--         SET status = 'Cancelled'
--         WHERE status = 'Pending' 
--           AND (booking_date < p_current_date - INTERVAL '2 days' 
--                OR check_in_date <= p_current_date)
--         RETURNING booking_id
--     )
--     SELECT COUNT(*) INTO v_cancelled_count FROM updated_bookings;

--     RAISE NOTICE 'Cleanup Complete: % expired pending bookings were marked as Cancelled.', v_cancelled_count;
-- END;
-- $$;

-- CALL cancel_expired_pending_bookings(CURRENT_DATE);

-- ALTER TABLE HOTEL ADD COLUMN IF NOT EXISTS avg_review_score NUMERIC(3, 2);


--    PROCEDURE 3: update_hotel_rating_summary
--    Input: p_hotel_id
--    Action: Recalculates hotel’s average rating and updates the summary column

-- CREATE OR REPLACE PROCEDURE update_hotel_rating_summary(
--     p_hotel_id INT
-- )
-- LANGUAGE plpgsql
-- AS $$
-- DECLARE
--     v_new_avg NUMERIC(3, 2);
-- BEGIN
--     -- 1. Calculate the fresh average from the REVIEW table
--     SELECT ROUND(AVG(rating)::numeric, 2) INTO v_new_avg
--     FROM REVIEW
--     WHERE hotel_id = p_hotel_id;

--     -- 2. Update the HOTEL table (if no reviews exist yet, default to 0)
--     UPDATE HOTEL
--     SET avg_review_score = COALESCE(v_new_avg, 0)
--     WHERE hotel_id = p_hotel_id;

--     RAISE NOTICE 'Success: Hotel % average rating updated to %.', p_hotel_id, COALESCE(v_new_avg, 0);
-- END;
-- $$;
-- CALL update_hotel_rating_summary(20);



--    PROCEDURE 4: User registration and contact management

-- CREATE OR REPLACE PROCEDURE sp_register_guest(
--     p_user_id INT, p_first VARCHAR, p_last VARCHAR, 
--     p_email VARCHAR, p_phone VARCHAR, p_country VARCHAR,
-- 	p_city VARCHAR, p_street VARCHAR
-- )
-- LANGUAGE plpgsql
-- AS $$
-- BEGIN
--     INSERT INTO USERS (user_id, first_name, last_name, email, phone_number, country, city, street)
--     VALUES (p_user_id, p_first, p_last, p_email, p_phone, p_country, p_city, p_street);
    
--     INSERT INTO GUEST (guest_id, loyalty_points, loyalty_tier)
--     VALUES (p_user_id, 0, 'Bronze');
    
--     RAISE NOTICE 'Guest % % successfully registered.', p_first, p_last;
-- END;
-- $$;


--    PROCEDURE 5: Adding service to bill

-- CREATE OR REPLACE PROCEDURE sp_add_service_to_bill(
--     p_invoice_id INT, p_service_id INT, p_quantity INT
-- )
-- LANGUAGE plpgsql
-- AS $$
-- DECLARE
--     v_service_price NUMERIC;
-- BEGIN
--     SELECT service_price INTO v_service_price FROM SERVICES WHERE service_id = p_service_id;
    
--     UPDATE INVOICE 
--     SET base_amount = base_amount + (v_service_price * p_quantity)
--     WHERE invoice_id = p_invoice_id;
    
--     RAISE NOTICE 'Added % units of service % to Invoice %', p_quantity, p_service_id, p_invoice_id;
-- END;
-- $$;


--    PROCEDURE 6: Employee registration

-- CREATE OR REPLACE PROCEDURE sp_register_employee(
--     p_user_id INT, 
--     p_first VARCHAR, 
--     p_last VARCHAR, 
--     p_email VARCHAR, 
--     p_phone VARCHAR, 
--     p_country VARCHAR,
--     p_city VARCHAR, 
--     p_street VARCHAR,
--     p_salary NUMERIC,
-- 	p_access_lvl INT,
-- 	p_position VARCHAR,
-- 	p_department VARCHAR
-- )
-- LANGUAGE plpgsql
-- AS $$
-- BEGIN
--     INSERT INTO USERS (user_id, first_name, last_name, email, phone_number, country, city, street)
--     VALUES (p_user_id, p_first, p_last, p_email, p_phone, p_country, p_city, p_street);
    
--     INSERT INTO EMPLOYEE (employee_id,  hire_date, salary, access_lvl)
--     VALUES (p_user_id, CURRENT_DATE, p_salary, p_access_lvl);

-- 	IF p_position = 'Manager' THEN
-- 		 INSERT INTO MANAGER (man_id, department)
--     	 VALUES (p_user_id, p_department);
-- 	ELSEIF p_position = 'Service_Giver' THEN
-- 		 INSERT INTO SERVICE_GIVERS (sg_id)
--     	 VALUES (p_user_id);
-- 	ELSE
-- 		 INSERT INTO ADMIN (admin_id, last_login_tms)
--     	 VALUES (p_user_id, CURRENT_TIMESTAMP);
-- 	END IF;
    
--     RAISE NOTICE 'Employee % % successfully registered as %.', p_first, p_last, p_position;
-- END;
-- $$;


--    PROCEDURE 7: Update Employee Role
--    Logic: Moves an existing employee between subtype tables (MANAGER, 
--           SERVICE_GIVERS, ADMIN) to reflect a promotion or role change.

-- CREATE OR REPLACE PROCEDURE sp_update_employee_role(
--     p_employee_id INT,
--     p_new_position VARCHAR,
--     p_new_department VARCHAR DEFAULT NULL
-- )
-- LANGUAGE plpgsql
-- AS $$
-- DECLARE
--     v_exists BOOLEAN;
-- BEGIN
--     -- Verify the employee actually exists in the base system
--     SELECT EXISTS(SELECT 1 FROM EMPLOYEE WHERE employee_id = p_employee_id) INTO v_exists;
--     IF NOT v_exists THEN
--         RAISE EXCEPTION 'Employee ID % does not exist.', p_employee_id;
--     END IF;

--     IF p_new_position NOT IN ('Manager', 'Service_Giver', 'Admin') THEN
--         RAISE EXCEPTION 'Invalid role. Must be Manager, Service_Giver, or Admin.';
--     END IF;

--     IF p_new_position = 'Manager' AND p_new_department IS NULL THEN
--         RAISE EXCEPTION 'A department must be provided when assigning the Manager role.';
--     END IF;

--     DELETE FROM MANAGER WHERE man_id = p_employee_id;
--     DELETE FROM SERVICE_GIVERS WHERE sg_id = p_employee_id;
--     DELETE FROM ADMIN WHERE admin_id = p_employee_id;

--     IF p_new_position = 'Manager' THEN
--          INSERT INTO MANAGER (man_id, department)
--          VALUES (p_employee_id, p_new_department);        
--     ELSIF p_new_position = 'Service_Giver' THEN
--          INSERT INTO SERVICE_GIVERS (sg_id)
--          VALUES (p_employee_id);       
--     ELSIF p_new_position = 'Admin' THEN
--          INSERT INTO ADMIN (admin_id, last_login_tms)
--          VALUES (p_employee_id, CURRENT_TIMESTAMP);
--     END IF;
    
--     RAISE NOTICE 'Success: Employee % role has been updated to %.', p_employee_id, p_new_position;
-- END;
-- $$;