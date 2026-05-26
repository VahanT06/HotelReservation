import random
from faker import Faker
from datetime import datetime, timedelta

fake = Faker()

NUM_USERS = 2000
NUM_GUESTS = 1500
NUM_HOTELS = 20
NUM_SERVICES_PER_HOTEL = 15
NUM_SERVICES = NUM_HOTELS * NUM_SERVICES_PER_HOTEL
NUM_ROOM_TYPES = 100
NUM_ROOMS = 1200
NUM_BOOKINGS = 4000
NUM_REVIEWS = 2000

room_type_to_hotel = {}
room_schedules = {}
completed_stays = []
generated_rooms = []
room_type_prices = {}
currently_occupied_rooms = []
guest_schedules = {i: [] for i in range(1, NUM_GUESTS + 1)}
room_type_seasons = {i: [] for i in range(1, NUM_ROOM_TYPES + 1)}
hotel_stars = {}

with open('HotelReservation_10000_records.sql', 'w', encoding='utf-8') as f:
    f.write("-- ========================================================\n")
    f.write("-- Logic Enforced via Python Generation\n")
    f.write("-- ========================================================\n\n")

    print("Generating Foundational Tables...")

    # --- 1. PRE-GENERATE DEMOGRAPHICS TO SYNC USERS AND GUESTS ---
    country_language_map = {
        # North & Central America
        'United States': ['English', 'Spanish'],
        'Canada': ['English', 'French'],
        'Mexico': ['Spanish', 'English'],
        'Jamaica': ['English'],
        'Costa Rica': ['Spanish', 'English'],
        'Cuba': ['Spanish', 'English'],
        'Panama': ['Spanish', 'English'],

        # South America
        'Brazil': ['English', 'Spanish', 'Portuguese'],
        'Argentina': ['Spanish', 'English'],
        'Colombia': ['Spanish', 'English'],
        'Chile': ['Spanish', 'English'],
        'Peru': ['Spanish', 'English'],
        'Venezuela': ['Spanish', 'English'],
        'Uruguay': ['Spanish', 'English'],

        # Europe (High English proficiency for international travel)
        'United Kingdom': ['English'],
        'Ireland': ['English'],
        'France': ['French', 'English'],
        'Belgium': ['French', 'English'],
        'Switzerland': ['French', 'German', 'English'],
        'Spain': ['Spanish', 'English'],
        'Portugal': ['English', 'Spanish', 'Portuguese'],
        'Germany': ['German', 'English'],
        'Austria': ['German', 'English'],
        'Italy': ['Italian', 'English'],
        'Netherlands': ['English'],
        'Sweden': ['English'],
        'Norway': ['English'],
        'Denmark': ['English'],
        'Finland': ['English'],
        'Poland': ['English', 'German'],
        'Czech Republic': ['English', 'German'],
        'Hungary': ['English', 'German'],
        'Greece': ['English', 'French'],
        'Ukraine': ['English', 'Russian'],
        'Romania': ['English', 'French'],

        # Asia
        'China': ['Mandarin', 'English'],
        'Taiwan': ['Mandarin', 'English'],
        'Singapore': ['English', 'Mandarin'],
        'Japan': ['English', 'Japanese'],
        'South Korea': ['English', 'Korean'],
        'India': ['English', 'Hindi'],
        'Vietnam': ['English', 'French'],
        'Thailand': ['English'],
        'Philippines': ['English', 'Spanish'],
        'Indonesia': ['English'],
        'Malaysia': ['English', 'Mandarin'],
        'Mongolia': ['English', 'Russian'],

        # Middle East & Africa
        'Egypt': ['Arabic', 'English', 'French'],
        'United Arab Emirates': ['English', 'Arabic'],
        'Saudi Arabia': ['Arabic', 'English'],
        'Jordan': ['Arabic', 'English'],
        'Morocco': ['French', 'Arabic', 'English'],
        'South Africa': ['English'],
        'Nigeria': ['English'],
        'Kenya': ['English', 'Swahili'],
        'Ethiopia': ['English'],

        # Oceania
        'Australia': ['English'],
        'New Zealand': ['English'],
        'Fiji': ['English']
    }

    country_list = list(country_language_map.keys())

    # Store demographics so ID 1 in USERS matches ID 1 in GUEST
    user_demographics = {}
    for i in range(1, NUM_USERS + 1):
        c = random.choice(country_list)
        pref_lang = random.choice(country_language_map[c])

        user_demographics[i] = {
            'country': c,
            'language': pref_lang
        }

    # USERS
    f.write("-- 1. USERS\n")
    for i in range(1, NUM_USERS + 1):
        fname, lname = fake.first_name().replace("'", "''"), fake.last_name().replace("'", "''")

        # Pull the synced country from our dictionary
        country = user_demographics[i]['country']

        f.write(
            f"INSERT INTO USERS (user_ID, first_name, last_name, email, password_hash, phone_number, country, city, street) VALUES ({i}, '{fname}', '{lname}', '{fname.lower()}.{lname.lower()}{i}@example.com', 'hashed_pw_{i}', '{fake.numerify('###-###-####')}', '{country}', '{fake.city().replace("'", "''")}', '{fake.street_address().replace("'", "''")}');\n")

    # --- 2. SERVICES (REFINED LOGIC) ---
    f.write("\n-- 2. SERVICES\n")

    service_categories = {
        'Spa': {
            'names': ['Deep Tissue Massage', 'Signature Facial', 'Hot Stone Therapy', 'Full Body Scrub',
                        'Manicure & Pedicure'],
            'price_range': (80.0, 250.0)
            },
        'Food': {
            'names': ['Room Service Breakfast', 'Gourmet Dinner Set', 'Minibar Premium Selection',
                        'Afternoon Tea Service', 'Wine Tasting Flight'],
            'price_range': (25.0, 150.0)
        },
        'Transport': {
            'names': ['Airport VIP Transfer', 'City Sightseeing Shuttle', 'Private Chauffeur (4h)',
                        'Luxury Car Rental', 'Valet Parking Weekly'],
            'price_range': (40.0, 400.0)
        },
        'Cleaning': {
            'names': ['Express Dry Cleaning', 'Shoe Shine Service', 'Suit Pressing', 'Deep Room Sanitization',
                        'Laundry Bag (Large)'],
            'price_range': (15.0, 80.0)
        }
    }

    category_list = list(service_categories.keys())

    # This loop generates the 200 unique service records
    for i in range(1, NUM_SERVICES + 1):
        # Pick a category and name as you did before
        cat = random.choice(category_list)
        s_name = random.choice(service_categories[cat]['names'])

        # Add the hotel context to the name if you want to be 100% sure in the logs
        # h_id_context = ((i - 1) // NUM_SERVICES_PER_HOTEL) + 1
        # s_name = f"{s_name} (H{h_id_context})"

        min_p, max_p = service_categories[cat]['price_range']
        s_price = round(random.uniform(min_p, max_p), 2)

        f.write(
            f"INSERT INTO SERVICES (service_id, service_name, service_type, service_price) "
            f"VALUES ({i}, '{s_name}', '{cat}', {s_price});\n"
        )
    print("Generating Subtypes...")
    # --- 3. SUBTYPES (GUEST) ---
    f.write("\n-- 3. SUBTYPES\n")
    for i in range(1, NUM_GUESTS + 1):
        points = random.randint(0, 10000)

        if points < 2000:
            tier = 'Bronze'
        elif points < 5000:
            tier = 'Silver'
        elif points < 8000:
            tier = 'Gold'
        else:
            tier = 'Platinum'

        accessibility = random.choices(['TRUE', 'FALSE'], weights=[5, 95])[0]

        # Pull the EXACT SAME country and its matching language for the Guest record
        guest_country = user_demographics[i]['country']
        guest_language = user_demographics[i]['language']

        f.write(
            f"INSERT INTO GUEST (guest_id, document_type, nationality, preferred_language, loyalty_tier, loyalty_points, accessibility_req) VALUES ({i}, '{random.choice(['Passport', 'Driver License', 'National ID'])}', '{guest_country}', '{guest_language}', '{tier}', {points}, {accessibility});\n")

    # Define exact ID ranges for the roles
    emp_start = NUM_GUESTS + 1
    managers_ids = list(range(emp_start, emp_start + 40))
    admins_ids = list(range(emp_start + 40, emp_start + 50))
    service_givers_ids = list(range(emp_start + 50, NUM_USERS + 1))

    # 1. Distribute Managers to Hotels (Multiple managers per hotel for different departments)
    hotel_manager_pools = {h: [] for h in range(1, NUM_HOTELS + 1)}
    # Master Plan modification for safety:
    for i, m_id in enumerate(managers_ids):
        h_id = (i % NUM_HOTELS) + 1
        hotel_manager_pools[h_id].append(m_id)

    # Check for empty pools (if NUM_HOTELS > NUM_MANAGERS)
    for h_id, pool in hotel_manager_pools.items():
        if not pool:
            # assign a random manager if the pool is empty
            pool.append(random.choice(managers_ids))

    # 2. Assign Service Givers to Hotels (Creating a "Staff" of ~20 people per hotel)
    # This ensures a Service Giver is only part of ONE hotel's staff.
    sg_to_hotel = {sg: (i % NUM_HOTELS) + 1 for i, sg in enumerate(service_givers_ids)}

    # EMPLOYEE PARENT TABLE
    for i in range(emp_start, NUM_USERS + 1):
        # Apply hierarchical logic based on who this ID will become
        if i in admins_ids:
            salary = round(random.uniform(90000, 150000), 2)
            access_lvl = 'Level_5'
        elif i in managers_ids:
            salary = round(random.uniform(60000, 89999), 2)
            access_lvl = random.choice(['Level_3', 'Level_4'])
        else:  # Service Givers
            salary = round(random.uniform(30000, 59999), 2)
            access_lvl = random.choice(['Level_1', 'Level_2'])

        f.write(
            f"INSERT INTO EMPLOYEE (emp_id, hire_date, salary, access_lvl) VALUES ({i}, '{fake.date_this_decade()}', {salary}, '{access_lvl}');\n")

    # --- EMPLOYEE SUBTYPES ---
    for m in managers_ids:
        f.write(
            f"INSERT INTO MANAGER (man_id, department) VALUES ({m}, '{random.choice(['Operations', 'HR', 'Finance', 'Guest Services'])}');\n")

    for a in admins_ids:
        f.write(f"INSERT INTO ADMIN (admin_id, last_login_tms) VALUES ({a}, '{fake.date_time_this_month()}');\n")

    for sg in service_givers_ids:
        f.write(
            f"INSERT INTO SERVICE_GIVERS (sg_id, shift_type, job_title) VALUES ({sg}, '{random.choice(['Morning', 'Evening', 'Night'])}', '{random.choice(['Housekeeper', 'Valet', 'Concierge', 'Maintenance', 'Bellhop'])}');\n")

    print("Generating Hotels & Rooms...")

    # 4. HOTELS, ROOM_TYPE, BED_TYPE, SEASONAL_PRICING
    f.write("\n-- 4. HOTEL INFRASTRUCTURE\n")
    for i in range(1, NUM_HOTELS + 1):
        lead_manager = hotel_manager_pools[i][0]
        desc_options = [
            'A luxury beachfront resort with world-class amenities and dining.',
            'An affordable urban stay located in the heart of the bustling downtown.',
            'A charming boutique hotel offering a quiet, historic atmosphere.',
            'A modern business hotel with state-of-the-art conference facilities.',
            'A cozy, family-friendly inn surrounded by beautiful nature trails.',
            'An eco-friendly resort focused on sustainability and wellness.',
            fake.paragraph(nb_sentences=2).replace("'", "''")
        ]
        description = random.choice(desc_options)

        star = random.randint(3, 5)
        hotel_stars[i] = star

        f.write(
            f"INSERT INTO HOTEL (hotel_id, man_ID, name, star_rating, street, city, country, description) VALUES ({i}, {lead_manager}, '{fake.company().replace("'", "''")} Hotel', {star}, '{fake.street_address().replace("'", "''")}', '{fake.city().replace("'", "''")}', '{fake.country()[:90].replace("'", "''")}', '{description}');\n")

    for i in range(1, NUM_ROOM_TYPES + 1):
        h_id = random.randint(1, NUM_HOTELS)
        room_type_to_hotel[i] = h_id
        hotel_star = hotel_stars[h_id]

        rt_name = random.choice(
            ['Standard', 'Deluxe', 'Suite', 'Penthouse', 'Superior', 'Executive', 'Junior', 'Presidential'])

        # 1. Realistic base prices applied here
        if rt_name in ['Penthouse', 'Presidential', 'Suite']:
            base_price = round(random.uniform(400, 1200), 2)
        else:
            base_price = round(random.uniform(50, 300), 2)

        if hotel_star == 4:
            base_price *= 1.2
        elif hotel_star == 5:
            base_price *= 1.7

        base_price = round(base_price, 2)

        room_type_prices[i] = base_price

        peak_start = fake.date_between(start_date='-1y', end_date='+1y')
        peak_end = peak_start + timedelta(days=random.randint(14, 90))
        multiplier = round(random.uniform(1.10, 2.50), 2)

        room_type_seasons[i].append((peak_start, peak_end, multiplier))

        f.write(
            f"INSERT INTO ROOM_TYPE (type_id, hotel_id, name, capacity, base_price) VALUES ({i}, {h_id}, '{rt_name}', {random.randint(1, 4)}, {base_price});\n")

        f.write(
            f"INSERT INTO SEASONAL_PRICING (type_id, start_date, end_date, rate_multiplier) VALUES ({i}, '{peak_start}', '{peak_end}', {multiplier});\n")
        # Bed Type (Guaranteed Unique to prevent PK constraint violations)
        num_beds = 2 if random.random() > 0.7 else 1
        chosen_beds = random.sample(['King', 'Queen', 'Twin', 'Full'], num_beds)

        for bed in chosen_beds:
            f.write(f"INSERT INTO BED_TYPE (bed_type, type_id) VALUES ('{bed}', {i});\n")


    # 5. ROOMS
    f.write("\n-- 5. ROOMS\n")
    hotel_rooms_tracker = {h: [] for h in range(1, NUM_HOTELS + 1)}
    rooms_created = 0

    while rooms_created < NUM_ROOMS:
        t_id = random.randint(1, NUM_ROOM_TYPES)
        h_id = room_type_to_hotel[t_id]
        floor = random.randint(1, 20)
        room_num = f"{floor}{random.randint(10, 99)}"

        if room_num not in hotel_rooms_tracker[h_id]:
            hotel_rooms_tracker[h_id].append(room_num)
            generated_rooms.append((t_id, room_num))
            room_schedules[(t_id, room_num)] = []

            # Rooms start as Available so we don't conflict with Bookings
            room_status = 'Maintenance' if random.random() < 0.05 else 'Available'
            f.write(
                f"INSERT INTO ROOM (type_id, room_number, floor, status) VALUES ({t_id}, '{room_num}', {floor}, '{room_status}');\n")
            rooms_created += 1

    print("Generating Verified Bookings & Financials...")
    # 6. BOOKING, BILLING, INVOICE, BOOKING_ROOM
    f.write("\n-- 6. TRANSACTIONS & BOOKING JUNCTIONS\n")
    successful_bookings = 0
    billing_id = 1
    today = datetime.now().date()

    while successful_bookings < NUM_BOOKINGS:
        g_id = random.randint(1, NUM_GUESTS)
        in_date = fake.date_between(start_date='-1y', end_date='+6m')
        out_date = in_date + timedelta(days=random.randint(1, 14))

        b_date = in_date - timedelta(days=random.randint(1, 60))
        if b_date > today:
            b_date = today

        target_hotel = random.randint(1, NUM_HOTELS)
        hotel_specific_rooms = [(t, r) for t, r in generated_rooms if room_type_to_hotel[t] == target_hotel]

        num_rooms = 1 if random.random() > 0.2 else 2

        # If the randomly chosen hotel doesn't have enough rooms generated yet, skip and try again
        if len(hotel_specific_rooms) < num_rooms:
            continue

        picked_rooms = random.sample(hotel_specific_rooms, num_rooms)

        overlap = False

        # CHECK 1: Is the Guest already somewhere else?
        for exist_in, exist_out in guest_schedules[g_id]:
            if not (out_date <= exist_in or in_date >= exist_out):
                overlap = True
                break

        if overlap: continue  # Skip if guest is busy

        # CHECK 2: Is the Room already taken?
        for t_id, room_num in picked_rooms:
            for exist_in, exist_out in room_schedules[(t_id, room_num)]:
                if not (out_date <= exist_in or in_date >= exist_out):
                    overlap = True
                    break
            if overlap: break

        if not overlap:
            b_id = successful_bookings + 1

            guest_schedules[g_id].append((in_date, out_date))

            stay_duration = (out_date - in_date).days
            if stay_duration == 0:
                stay_duration = 1

            total_price = 0
            # A guest might book 1 or 2 rooms, so we sum the cost of all picked rooms
            for pt_id, proom_num in picked_rooms:
                actual_base_price = room_type_prices[pt_id]

                # Check the "time of booking" against the seasonal tracker
                applied_multiplier = 1.0  # Default to 1.0 if no season applies
                for s_start, s_end, s_mult in room_type_seasons[pt_id]:
                    if s_start <= in_date <= s_end:
                        applied_multiplier = s_mult
                        break

                # Add this room's cost to the total booking price
                total_price += (actual_base_price * applied_multiplier) * stay_duration

            # Finalize the price variable so the SQL inserts don't break
            price = round(total_price, 2)

            # Status Logic
            if out_date < today:
                status = random.choices(['Completed', 'Cancelled', 'No-Show'], weights=[85, 10, 5])[0]
            elif in_date > today:
                status = random.choices(['Confirmed', 'Pending', 'Cancelled'], weights=[60, 25, 15])[0]
            else:
                status = 'Checked-In'
                for t_id, room_num in picked_rooms:
                    currently_occupied_rooms.append((t_id, room_num))

            f.write(
                f"INSERT INTO BOOKING (booking_id, guest_id, check_in_date, check_out_date, booking_date, status, locked_price) VALUES ({b_id}, {g_id}, '{in_date}', '{out_date}', '{b_date}', '{status}', {price});\n")

            for t_id, room_num in picked_rooms:
                if status != 'Cancelled':
                    room_schedules[(t_id, room_num)].append((in_date, out_date))
                f.write(
                    f"INSERT INTO BOOKING_ROOM (booking_id, type_id, room_number) VALUES ({b_id}, {t_id}, '{room_num}');\n")

                if status == 'Completed':
                    completed_stays.append({'guest_id': g_id, 'hotel_id': target_hotel, 'checkout': out_date})

            if status != 'Pending':
                inv_status = 'Paid' if status in ['Completed', 'Checked-In', 'Confirmed', 'No-Show'] else 'Refunded'

                f.write(
                    f"INSERT INTO BILLING (billing_ID, payment_date, amount_paid, payment_method) VALUES ({billing_id}, '{in_date}', {price}, '{random.choice(['Credit Card', 'Cash', 'Debit Card'])}');\n")
                f.write(
                    f"INSERT INTO INVOICE (invoice_id, booking_id, billing_ID, issue_date, inv_status, base_amount) VALUES ({b_id}, {b_id}, {billing_id}, '{out_date}', '{inv_status}', {price});\n")

                billing_id += 1

            successful_bookings += 1

    print("Generating Authentic Reviews & Junctions...")
    # 7. REVIEWS & STAFF/HOTEL JUNCTIONS
    f.write("\n-- 7. REVIEWS & JUNCTIONS\n")

    random.shuffle(completed_stays)
    review_id = 1

    actual_reviews = min(NUM_REVIEWS, len(completed_stays))

    for stay in completed_stays[:actual_reviews]:
        review_date = stay['checkout'] + timedelta(days=random.randint(1, 30))

        if review_date > today:
            review_date = today

        rating = random.randint(1, 5)

        if rating >= 4:
            comment = random.choice(
                ['Absolutely wonderful stay! Highly recommend.', 'Great service, very clean rooms.'])
        elif rating == 3:
            comment = random.choice(['It was okay, nothing special.', 'Decent stay for the price.'])
        else:
            comment = random.choice(
                ['Terrible experience. Would not recommend.', 'The room was noisy. Very disappointed.'])

        f.write(
            f"INSERT INTO REVIEW (review_id, guest_id, hotel_id, rating, comment, review_date) VALUES ({review_id}, {stay['guest_id']}, {stay['hotel_id']}, {rating}, '{comment}', '{review_date}');\n")
        review_id += 1

    # 1. Track and Insert Hotel Services (Scoped uniquely)
    hotel_services_tracker = {h: [] for h in range(1, NUM_HOTELS + 1)}

    current_service_id = 1
    for h_id in range(1, NUM_HOTELS + 1):
        # Hotel 1 gets 1-15, Hotel 2 gets 16-30, etc.
        my_services = list(range(current_service_id, current_service_id + NUM_SERVICES_PER_HOTEL))
        hotel_services_tracker[h_id] = my_services

        for s_id in my_services:
            f.write(f"INSERT INTO HOTEL_SERVICE (hotel_id, service_id) VALUES ({h_id}, {s_id});\n")

        current_service_id += NUM_SERVICES_PER_HOTEL  # Moves to the next block

    # 2. Link Staff to the same UNIQUE Hotel Services
    for sg_id in service_givers_ids:
        assigned_hotel = sg_to_hotel[sg_id]  # Look up which hotel this staff belongs to
        local_services = hotel_services_tracker[assigned_hotel]  # Get THAT hotel's IDs

        # Staff picks 3 services ONLY from their hotel's private list
        for s_id in random.sample(local_services, 3):
            f.write(f"INSERT INTO STAFF_SERVICE (sg_id, service_id) VALUES ({sg_id}, {s_id});\n")
            
    # 8. STATE RECONCILIATION (Syncing Room Status with Real-Time Bookings)
    f.write("\n-- 8. STATE RECONCILIATION\n")
    # Using a set to avoid duplicate updates if a room had multiple check-ins (though schedules prevent this)
    for t_id, r_num in set(currently_occupied_rooms):
        f.write(f"UPDATE ROOM SET status = 'Occupied' WHERE type_id = {t_id} AND room_number = '{r_num}';\n")

    print("Generation complete! Check 'HotelReservation_10000_records.sql'")