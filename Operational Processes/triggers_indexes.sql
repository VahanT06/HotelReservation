-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- Trigger 1. After successful payment, confirm booking 
-- Table: BILLING after INSERT 
-- Logic: When a payment is inserted successfully, update the related booking status 
-- from Pending to Confirmed. 
-- Business value: Automates confirmation and reduces manual steps.

-- CREATE OR REPLACE FUNCTION trg_confirm_booking_after_payment()
-- RETURNS TRIGGER AS $$
-- DECLARE
--     v_booking_id INT;
-- BEGIN
--     -- We need to find which booking this billing belongs to.
--     SELECT booking_id INTO v_booking_id
--     FROM INVOICE
--     WHERE billing_ID = NEW.billing_ID;

--     -- Update the status
--     UPDATE BOOKING
--     SET status = 'Confirmed'
--     WHERE booking_id = v_booking_id
--       AND status = 'Pending';

--     RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;


-- CREATE TRIGGER after_billing_insert_confirm_booking
-- AFTER INSERT ON BILLING
-- FOR EACH ROW
-- EXECUTE FUNCTION trg_confirm_booking_after_payment();


-- Trigger 2. On booking cancellation, free room availability 
-- Table: BOOKING after UPDATE 
-- Logic: If booking status changes to Cancelled, the related room becomes available for future 
-- search results. 
-- Business value: Prevents stale reservations from blocking inventory. 

-- CREATE OR REPLACE FUNCTION cancellation_to_available()
-- RETURNS trigger AS $$
-- BEGIN
-- 	IF NEW.status = 'Cancelled' AND OLD.status <> 'Cancelled' THEN
-- 		UPDATE room
-- 		SET status = 'Available'
-- 		WHERE (type_id, room_number) IN (
-- 				SELECT type_id, room_number
-- 				FROM booking_room 
-- 				WHERE booking_id = NEW.booking_id
-- 		);

-- 		RAISE NOTICE 'Booking % cancelled. Associated rooms successfully marked as Available.', NEW.booking_id;
-- 		END IF;

-- 		RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER after_cancellation_free_room
-- AFTER UPDATE ON booking
-- FOR EACH ROW
-- EXECUTE FUNCTION cancellation_to_available();


-- Trigger 3. After inserting a review, update hotel rating 
-- Table: REVIEW after INSERT 
-- Logic: Recalculate or refresh the hotel’s average rating. 
-- Business value: Ensures hotel ratings remain current.

-- CREATE OR REPLACE FUNCTION update_hotel_rating()
-- RETURNS trigger AS $$
-- DECLARE
-- 		new_avg numeric(3, 2);
-- BEGIN
-- 	SELECT ROUND(AVG(rating)::numeric, 2) INTO new_avg
-- 	FROM review
-- 	WHERE hotel_id = NEW.hotel_id; 

-- 	UPDATE hotel 
-- 	SET avg_review_score = COALESCE(new_avg, 0)
-- 	WHERE hotel_id = NEW.hotel_id;

-- 	RAISE NOTICE 'Success: Hotel % average rating updated to % .', NEW.hotel_id, COALESCE(new_avg, 0);

-- 	RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER new_avg_hotel_rating
-- AFTER INSERT ON review
-- FOR EACH ROW
-- EXECUTE FUNCTION update_hotel_rating();
	

-- Trigger 4. Prevent invalid review creation 
-- Table: REVIEW before INSERT 
-- Logic: Reject review insertion if the guest has no completed booking at that hotel. 
-- Business value: Prevents fake reviews.

-- CREATE OR REPLACE FUNCTION prevent_invalid_review()
-- RETURNS TRIGGER AS $$
-- DECLARE
-- 		v_completed_stays INT;
-- BEGIN
-- 	SELECT COUNT(*) INTO v_completed_stays
-- 	FROM booking b
-- 	JOIN BOOKING_ROOM br ON b.booking_id = br.booking_id
--     JOIN ROOM_TYPE rt ON br.type_id = rt.type_id
--     WHERE b.guest_id = NEW.guest_id 
--       AND rt.hotel_id = NEW.hotel_id
--       AND b.status = 'Completed';
	  
-- 	IF v_completed_stays = 0 THEN
-- 		RAISE EXCEPTION 'The guest % cannot review Hotel % because they have no Completed stays there.', NEW.guest_id, NEW.hotel_id;
-- 	END IF;

-- 	RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER invalide_rev
-- BEFORE INSERT ON review
-- FOR EACH ROW
-- EXECUTE FUNCTION prevent_invalid_review();


-- Trigger 5. Handle Multiple Room Pricing
-- Table: BOOKING_ROOM after INSERT 
-- Logic: Every time a room is added to a booking, calculate its price 
--        and add it to the Booking's total locked_price.

-- CREATE OR REPLACE FUNCTION add_room_price_to_total()
-- RETURNS TRIGGER AS $$
-- DECLARE
--     v_room_price DECIMAL(10,2);
--     v_multiplier DECIMAL(4,2);
--     v_check_in DATE;
--     v_check_out DATE;
--     v_days INT;
-- BEGIN
--     -- Get the dates and duration from the parent Booking
--     SELECT check_in_date, check_out_date, 
--            GREATEST(check_out_date - check_in_date, 1)
--     INTO v_check_in, v_check_out, v_days
--     FROM BOOKING WHERE booking_id = NEW.booking_id;

--     -- Get the base price for this specific room type
--     SELECT base_price INTO v_room_price 
--     FROM ROOM_TYPE WHERE type_id = NEW.type_id;

--     -- Get the multiplier for this room type on the check-in date
--     SELECT COALESCE(rate_multiplier, 1.0) INTO v_multiplier
--     FROM SEASONAL_PRICING
--     WHERE type_id = NEW.type_id
--       AND v_check_in BETWEEN start_date AND end_date
--     LIMIT 1;

--     -- UPDATE the BOOKING table: 
--     UPDATE BOOKING
--     SET locked_price = locked_price + (v_days * v_room_price * COALESCE(v_multiplier, 1.0))
--     WHERE booking_id = NEW.booking_id;

--     RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER update_total_locked_price
-- AFTER INSERT ON BOOKING_ROOM
-- FOR EACH ROW
-- EXECUTE FUNCTION add_room_price_to_total();
	

-- Trigger 6A. Preventing wrong booking (Dates)
-- Table: BOOKING before INSERT OR UPDATE 
-- Logic: Validate that the check_in_date is strictly before the check_out_date. 

-- CREATE OR REPLACE FUNCTION validate_booking_dates()
-- RETURNS trigger AS $$
-- BEGIN

-- 	IF NEW.check_in_date >= NEW.check_out_date THEN
-- 		RAISE EXCEPTION 'Invalid Dates: Check-out date (%) must be strictly after Check-in date (%).', NEW.check_out_date, NEW.check_in_date;
-- 	END IF;

-- 	RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER prev_wrong_booking_dates
-- BEFORE INSERT OR UPDATE ON booking
-- FOR EACH ROW 
-- EXECUTE FUNCTION validate_booking_dates();


-- Trigger 6B. Preventing double booking (Availability)
-- Table: BOOKING_ROOM before INSERT 
-- Logic: Validate that the requested room is not already flagged as 'Occupied' 
--        for those specific dates.

-- CREATE OR REPLACE FUNCTION validate_room_availability()
-- RETURNS TRIGGER AS $$
-- DECLARE
--     v_is_occupied BOOLEAN;
--     v_check_in DATE;
--     v_check_out DATE;
-- BEGIN
--     SELECT check_in_date, check_out_date INTO v_check_in, v_check_out
--     FROM BOOKING WHERE booking_id = NEW.booking_id;

--     SELECT EXISTS (
--         SELECT 1 FROM BOOKING_ROOM br
--         JOIN BOOKING b ON br.booking_id = b.booking_id
--         WHERE br.type_id = NEW.type_id 
--           AND br.room_number = NEW.room_number
--           AND b.status NOT IN ('Cancelled', 'No-Show', 'Completed') 
--           AND v_check_in < b.check_out_date  
--           AND v_check_out > b.check_in_date
--     ) INTO v_is_occupied;

--     IF v_is_occupied THEN
--         RAISE EXCEPTION 'Room % is already booked for those dates. Please select another room.', NEW.room_number;
--     END IF;

--     RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER prev_double_booking
-- BEFORE INSERT ON BOOKING_ROOM
-- FOR EACH ROW 
-- EXECUTE FUNCTION validate_room_availability();


-- Trigger 7. Loyalty tier 
-- Table: INVOICE after UPDATE 
-- Logic:  When an invoice status is updated to 'Paid', this trigger will automatically calculate a 
-- loyalty tier for the associated GUEST profile based on the total amount spent.  
-- Business value: This helps build customer relationships.  

-- CREATE OR REPLACE FUNCTION calc_loyalty_tier()
-- RETURNS trigger AS $$
-- DECLARE
-- 	c_g_id INT;
-- 	current_tier VARCHAR(50);
-- 	current_points INT;
-- 	current_total numeric;
-- BEGIN

-- 	IF NEW.inv_status = 'Paid' AND OLD.inv_status <> 'Paid' THEN 
	
-- 		SELECT g.guest_id, g.loyalty_tier, COALESCE(g.loyalty_points, 0) 
-- 		INTO c_g_id, current_tier, current_points
-- 		FROM booking b
-- 		JOIN guest g ON b.guest_id = g.guest_id
-- 		WHERE b.booking_id = NEW.booking_id;

-- 		current_total := NEW.base_amount;
		
-- 		IF current_total >= 4000 THEN
--             current_points := current_points + 300;
--         ELSIF current_total >= 1500 THEN
--             current_points := current_points + 150;
--         ELSIF current_total >= 500 THEN
--             current_points := current_points + 100;
--         ELSE
--             current_points := current_points + 50;
--         END IF;

-- 		IF current_points >= 8000 THEN
--             current_tier := 'Platinum';
--         ELSIF current_points >= 5000 THEN
--             current_tier := 'Gold';
--         ELSIF current_points >= 2000 THEN
--             current_tier := 'Silver';
--         ELSE
--             current_tier := 'Bronze';
--         END IF;

-- 		UPDATE guest 
-- 		SET loyalty_tier = current_tier, loyalty_points = current_points
-- 		WHERE guest_id = c_g_id;

-- 		RAISE NOTICE 'Guest % upgraded to % tier with % points!', c_g_id, current_tier, current_points;

-- 	END IF;

	
-- 	RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER update_loy_tier
-- AFTER UPDATE ON invoice
-- FOR EACH ROW
-- EXECUTE FUNCTION calc_loyalty_tier();


-- Trigger 8. Checkout 
-- Table: BOOKING after UPDATE 
-- Logic: When a booking status changes to 'Checked Out', this trigger will automatically update 
-- the ROOM status from 'Occupied' to 'Maintenance' to alert the housekeeping staff.  
-- Business value: This helps in hotel management. 

-- CREATE OR REPLACE FUNCTION perf_checkout()
-- RETURNS trigger AS $$
-- BEGIN
-- 	IF NEW.status = 'Completed' AND OLD.status <> 'Completed' THEN
        
--         -- Update ALL rooms associated with this booking
--         UPDATE room
--         SET status = 'Maintenance'
--         WHERE (type_id, room_number) IN (
--             SELECT type_id, room_number
--             FROM booking_room
--             WHERE booking_id = NEW.booking_id
--         );

--         RAISE NOTICE 'Booking % checked out. Associated rooms updated to Cleaning.', NEW.booking_id;
--     END IF;

--     RETURN NEW;
-- END;
-- $$ LANGUAGE plpgsql;

-- CREATE TRIGGER room_management
-- AFTER UPDATE ON booking
-- FOR EACH ROW
-- EXECUTE FUNCTION perf_checkout();


-- =====================================================================
-- INDEXES
-- =====================================================================

-- Index 1: Index 1. Index on booking dates
-- CREATE INDEX idx_booking_dates 
-- ON booking (check_in_date, check_out_date);

-- Auxiliary index for faster room lookups during searches
-- CREATE INDEX idx_booking_room_search 
-- ON booking_room (type_id, room_number);

-- Index 2: Index on hotel city
-- CREATE INDEX idx_hotel_city 
-- ON hotel (city);

-- Index 3. Index on review hotel_id
-- CREATE INDEX idx_review_hotel 
-- ON review (hotel_id);

-- Index 4. Index on billing/payment date
-- CREATE INDEX idx_billing_payment_date 
-- ON billing (payment_date);

-- Index 5. Index on room type
-- NOTE: type_id is the PRIMARY KEY of the room_type table. 
-- PostgreSQL automatically creates a unique B-tree index for primary keys.
-- CREATE INDEX idx_roomtype_id 
-- ON room_type (type_id);

-- Index 6. Index on user email
-- NOTE: The email column has a UNIQUE constraint. 
-- PostgreSQL automatically creates a unique index to enforce this constraint natively.
-- CREATE INDEX idx_users_email 
-- ON users (email);

-- Index 7. Index on seasonal pricing dates
-- CREATE INDEX idx_seasonal_dates 
-- ON seasonal_pricing (start_date, end_date);