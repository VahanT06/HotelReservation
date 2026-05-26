-- ==============================================================================
-- DDL 
-- Created based on our ERD\EERD with respect to defined relationships, hierarchy, etc.
-- ==============================================================================
DROP TABLE IF EXISTS BED_TYPE CASCADE;
DROP TABLE IF EXISTS STAFF_SERVICE CASCADE;
DROP TABLE IF EXISTS HOTEL_SERVICE CASCADE;
DROP TABLE IF EXISTS BOOKING_ROOM CASCADE;
DROP TABLE IF EXISTS SEASONAL_PRICING CASCADE;
DROP TABLE IF EXISTS ROOM CASCADE;
DROP TABLE IF EXISTS REVIEW CASCADE;
DROP TABLE IF EXISTS ROOM_TYPE CASCADE;
DROP TABLE IF EXISTS HOTEL CASCADE;
DROP TABLE IF EXISTS INVOICE CASCADE;
DROP TABLE IF EXISTS BOOKING CASCADE;
DROP TABLE IF EXISTS ADMIN CASCADE;
DROP TABLE IF EXISTS SERVICE_GIVERS CASCADE;
DROP TABLE IF EXISTS MANAGER CASCADE;
DROP TABLE IF EXISTS GUEST CASCADE;
DROP TABLE IF EXISTS EMPLOYEE CASCADE;
DROP TABLE IF EXISTS BILLING CASCADE;
DROP TABLE IF EXISTS SERVICES CASCADE;
DROP TABLE IF EXISTS USERS CASCADE;


CREATE TABLE USERS (
	user_ID INT PRIMARY KEY,
	first_name VARCHAR(100) NOT NULL,
	last_name VARCHAR(100) NOT NULL,
	email VARCHAR(255) UNIQUE NOT NULL,
	password_hash VARCHAR(255) NOT NULL,
	phone_number VARCHAR(20),
	country VARCHAR(100),
	city VARCHAR(100),
	street VARCHAR(255)
	
);

CREATE TABLE SERVICES (
    service_id INT PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL,
    service_type VARCHAR(50),
    service_price DECIMAL(10, 2) NOT NULL
);

CREATE TABLE BILLING (
    billing_ID INT PRIMARY KEY,
    payment_date DATE NOT NULL,
    amount_paid DECIMAL(10, 2) NOT NULL,
    payment_method VARCHAR(50)
);

CREATE TABLE EMPLOYEE (
    emp_id INT PRIMARY KEY,
    hire_date DATE NOT NULL,
    salary DECIMAL(10, 2) NOT NULL,
    access_lvl VARCHAR(50),
    FOREIGN KEY (emp_id) REFERENCES USERS(user_ID) ON DELETE CASCADE
);

CREATE TABLE GUEST (
    guest_id INT PRIMARY KEY,
    document_type VARCHAR(50),
    nationality VARCHAR(100),
    preferred_language VARCHAR(50),
    loyalty_tier VARCHAR(50),
    loyalty_points INT DEFAULT 0,
    accessibility_req BOOLEAN,
    FOREIGN KEY (guest_id) REFERENCES USERS(user_ID) ON DELETE CASCADE
);

CREATE TABLE MANAGER (
    man_id INT PRIMARY KEY,
    department VARCHAR(100),
    FOREIGN KEY (man_id) REFERENCES EMPLOYEE(emp_id) ON DELETE CASCADE
);

CREATE TABLE SERVICE_GIVERS (
    sg_id INT PRIMARY KEY,
    shift_type VARCHAR(50),
    job_title VARCHAR(100),
    FOREIGN KEY (sg_id) REFERENCES EMPLOYEE(emp_id) ON DELETE CASCADE
);

CREATE TABLE ADMIN (
    admin_id INT PRIMARY KEY,
    last_login_tms TIMESTAMP,
    FOREIGN KEY (admin_id) REFERENCES EMPLOYEE(emp_id) ON DELETE CASCADE
);

CREATE TABLE BOOKING (
    booking_id INT PRIMARY KEY,
    guest_id INT NOT NULL,
    check_in_date DATE NOT NULL,
    check_out_date DATE NOT NULL,
    booking_date DATE NOT NULL,
    status VARCHAR(50) NOT NULL,
    locked_price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (guest_id) REFERENCES GUEST(guest_id) ON DELETE CASCADE
);

CREATE TABLE INVOICE (
    invoice_id INT PRIMARY KEY,
	booking_id INT NOT NULL,
    billing_ID INT,
    issue_date DATE NOT NULL,
    inv_status VARCHAR(50) NOT NULL,
    base_amount DECIMAL(10, 2) NOT NULL,
	FOREIGN KEY (booking_id) REFERENCES BOOKING(booking_id) ON DELETE CASCADE,
    FOREIGN KEY (billing_ID) REFERENCES BILLING(billing_ID) ON DELETE SET NULL
);


CREATE TABLE HOTEL (
    hotel_id INT PRIMARY KEY,
    man_ID INT,
    name VARCHAR(255) NOT NULL,
    star_rating INT,
    street VARCHAR(255),
    city VARCHAR(100),
    country VARCHAR(100),
	description TEXT, 
    FOREIGN KEY (man_ID) REFERENCES MANAGER(man_id) ON DELETE SET NULL
);

CREATE TABLE ROOM_TYPE (
    type_id INT PRIMARY KEY,
    hotel_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    capacity INT NOT NULL,
    base_price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (hotel_id) REFERENCES HOTEL(hotel_id) ON DELETE CASCADE
);

CREATE TABLE REVIEW (
    review_id INT PRIMARY KEY,
    guest_id INT NOT NULL,
    hotel_id INT NOT NULL,
    rating INT CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    review_date DATE NOT NULL,
    FOREIGN KEY (guest_id) REFERENCES GUEST(guest_id) ON DELETE CASCADE,
    FOREIGN KEY (hotel_id) REFERENCES HOTEL(hotel_id) ON DELETE CASCADE
);

CREATE TABLE ROOM (
    type_id INT,
    room_number VARCHAR(20),
    floor INT,
    status VARCHAR(50) NOT NULL,
    PRIMARY KEY (type_id, room_number),
    FOREIGN KEY (type_id) REFERENCES ROOM_TYPE(type_id) ON DELETE CASCADE
);

CREATE TABLE SEASONAL_PRICING (
    type_id INT,
    start_date DATE,
    end_date DATE,
    rate_multiplier DECIMAL(4, 2) NOT NULL,
    PRIMARY KEY (type_id, start_date, end_date),
    FOREIGN KEY (type_id) REFERENCES ROOM_TYPE(type_id) ON DELETE CASCADE
);

CREATE TABLE BOOKING_ROOM (
    booking_id INT,
    type_id INT,
    room_number VARCHAR(20),
    PRIMARY KEY (booking_id, type_id, room_number),
    FOREIGN KEY (booking_id) REFERENCES BOOKING(booking_id) ON DELETE CASCADE,
    FOREIGN KEY (type_id, room_number) REFERENCES ROOM(type_id, room_number) ON DELETE CASCADE
);

CREATE TABLE HOTEL_SERVICE (
    hotel_id INT,
    service_id INT,
    PRIMARY KEY (hotel_id, service_id),
    FOREIGN KEY (hotel_id) REFERENCES HOTEL(hotel_id) ON DELETE CASCADE,
    FOREIGN KEY (service_id) REFERENCES SERVICES(service_id) ON DELETE CASCADE
);

CREATE TABLE STAFF_SERVICE (
    sg_id INT,
    service_id INT,
    PRIMARY KEY (sg_id, service_id),
    FOREIGN KEY (sg_id) REFERENCES SERVICE_GIVERS(sg_id) ON DELETE CASCADE,
    FOREIGN KEY (service_id) REFERENCES SERVICES(service_id) ON DELETE CASCADE
);

CREATE TABLE BED_TYPE (
	bed_type VARCHAR(20) NOT NULL,
	type_id INT,
	PRIMARY KEY (bed_type, type_id),
	FOREIGN KEY (type_id) REFERENCES ROOM_TYPE(type_id) ON DELETE CASCADE
);