# Hotel Management Database System

A PostgreSQL database backend designed to manage 
comprehensive hotel operations. This system utilizes advanced structural 
modeling, automated data integrity mechanisms, and targeted query 
optimizations to process high-volume transactions while enforcing 
complex business rules directly within the data layer.

---

## Technical Architecture

### 1. Relational Schema & Inheritance Strategy
The schema implements a highly normalized relational structure. 
The core organizational staff model uses a disjoint **Supertype/Subtype 
Hierarchy**:
`USERS` ➔ `EMPLOYEE` ➔ `MANAGER` / `SERVICE_GIVERS` / `ADMIN`

Instead of  PostgreSQL's native `INHERITS` feature, this architecture implements **Standard Class Table Inheritance (Regular Conversion)** via explicit foreign key relationships. This design choice provides several distinct advantages:
* Enforces primary key uniqueness across the entire hierarchy, preventing identity duplication.
* Preserves foreign key constraints from child tables to separate operational entities.
* Accommodates seamless role-migration operations (e.g., promoting a Service Giver to a Manager via the `sp_update_employee_role` procedure) without altering historical booking logs or cascading table rewrites.

### 2. Procedural Automation (PL/pgSQL Triggers & Functions)
The database layer functions as an active runtime engine to enforce business workflows safely and atomically:
* The `total_booking_cost` function computes live reservation totals by matching chronological booking spans against active `SEASONAL_PRICING` multipliers.
* Multi-layered transactional checks in the `check_room_availability` function isolate overlapping reservation intervals during concurrent booking sessions.
* State machines handle operational shifts automatically. For example, updating a reservation status immediately triggers downstream updates to dependent tables, such as setting room availability metrics or switching rooms to 'Maintenance'/'Cleaning' states upon customer checkout.
* Row-level transformations handle deterministic calculations using `GENERATED ALWAYS AS` storage structures for attributes like `duration_of_stay`, `tax`, and `total_due`. Decoupled database triggers process asynchronous tasks, such as auto-evaluating and promoting customer loyalty profiles based on accumulated invoicing targets.

---

## Performance Tuning & Query Optimization

Database bottlenecks are audited using PostgreSQL's query execution planner (`EXPLAIN ANALYZE`). Strategic B-Tree indexes are applied to heavy join pathways, foreign key relationships, and range filters:

| Index Name | Target Column Allocation | Structural Justification |
| :--- | :--- | :--- |
| `idx_hotel_city` | `HOTEL (city)` | Eliminates sequential table scans during localized geographic property searches. |
| `idx_booking_dates` | `BOOKING (check_in_date, check_out_date)` | Accelerates date-range comparison filters inside reservation availability scans. |
| `idx_booking_room_search` | `BOOKING_ROOM (type_id, room_number)` | Optimizes multi-column matching throughput on high-growth associative tables. |
| `idx_review_hotel` | `REVIEW (hotel_id)` | Speeds up real-time mathematical aggregation loops for on-the-fly rating evaluations. |
| `idx_billing_payment_date` | `BILLING (payment_date)` | Accelerates sequential indexing for time-series accounting constraints and audits. |
| `idx_seasonal_dates` | `SEASONAL_PRICING (start_date, end_date)` | Speeds up dynamic, real-time rate multiplier matching logic. |

---

## Directory Structure

```text
├── DDL&DML/
│   ├── FakerGeneration.py  
│   ├── HotelReservation_records_DML.sql       
│   └── HotelReservationDDL.sql            
│
├── Explain_Analyze/
│   ├── explain_analyze.sql                
│   ├── billing_1.png              
│   ├── billing_2.pg       
│   └── ...       
│
├── Operational Processes/
│   ├── Procedures.sql                      
│   ├── QueriesSpecifications.pdf
│   ├── QuerySpecification.sql
│   └── triggers_indexes.sql
│
├── HotelReservation.drawio
├── HotelReservation.drawio (1).png
├── README.md
└── Reflective_Report.pdf
```

## Credits
- The project was done in the scope of Database Systems course at AUA