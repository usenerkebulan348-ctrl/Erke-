-- =====================================================================
-- Laboratory Work 9: Stored Procedures (PostgreSQL, PL/pgSQL)
-- DataGrip үшін жазылған скрипт.
--   * psql командалары (\df, \sf) DataGrip-те жұмыс істемейді,
--     сондықтан олардың орнына pg_proc сұраулары қолданылған.
--   * Әдейі қате беретін сұраулар (4.3, 5.3, 5.4, 6.1, 6.3, 3.4)
--     комментарийге алынған — скрипт таза базада басынан аяғына
--     дейін тоқтамай орындалады. Қатені көру үшін сол жолды
--     комментарийден шығарып, жеке орындаңыз (Ctrl+Enter).
-- =====================================================================


-- =====================================================================
-- PART 1: Database setup
-- =====================================================================

-- Қайта іске қосқанда ескі функциялар кедергі болмауы үшін
DROP FUNCTION IF EXISTS inc(INTEGER);
DROP FUNCTION IF EXISTS rental_days(INT);
DROP FUNCTION IF EXISTS member_rental_count(INT);
DROP FUNCTION IF EXISTS station_city(INT);
DROP FUNCTION IF EXISTS fee_with_discount(NUMERIC, NUMERIC);
DROP FUNCTION IF EXISTS member_stats(INT);
DROP FUNCTION IF EXISTS apply_late_fee(NUMERIC);
DROP FUNCTION IF EXISTS fee_summary(NUMERIC[]);
DROP FUNCTION IF EXISTS total_fees(INT);
DROP FUNCTION IF EXISTS total_fees(INT, DATE);
DROP FUNCTION IF EXISTS total_fees(VARCHAR);
DROP FUNCTION IF EXISTS find_bikes(VARCHAR);
DROP FUNCTION IF EXISTS member_history(INT);
DROP FUNCTION IF EXISTS bike_list(INT);
DROP FUNCTION IF EXISTS station_board(VARCHAR);
DROP FUNCTION IF EXISTS fee_split(DATE);
DROP FUNCTION IF EXISTS station_load(INT);
DROP FUNCTION IF EXISTS top_members(INT);
DROP FUNCTION IF EXISTS rental_invoice(INT);
DROP FUNCTION IF EXISTS city_report(VARCHAR);
DROP FUNCTION IF EXISTS city_report(VARCHAR, DATE);

-- Step 1.1: Create the tables
DROP TABLE IF EXISTS rentals, bikes, members, stations CASCADE;

CREATE TABLE stations (
    station_id   INT PRIMARY KEY,
    station_name VARCHAR(50) NOT NULL,
    city         VARCHAR(40) NOT NULL,
    capacity     INT NOT NULL
);

CREATE TABLE bikes (
    bike_id    INT PRIMARY KEY,
    model      VARCHAR(50) NOT NULL,
    station_id INT REFERENCES stations(station_id),
    daily_rate NUMERIC(8,2) NOT NULL
);

CREATE TABLE members (
    member_id INT PRIMARY KEY,
    full_name VARCHAR(60) NOT NULL,
    city      VARCHAR(40) NOT NULL,
    joined_on DATE NOT NULL
);

CREATE TABLE rentals (
    rental_id  INT PRIMARY KEY,
    member_id  INT REFERENCES members(member_id),
    bike_id    INT REFERENCES bikes(bike_id),
    start_date DATE NOT NULL,
    end_date   DATE,
    fee        NUMERIC(8,2)
);

-- Step 1.2: Load the sample data
INSERT INTO stations VALUES
(10, 'Central Park', 'Almaty',   4),
(20, 'Riverside',    'Almaty',   3),
(30, 'Expo Gate',    'Astana',   5),
(40, 'Old Town',     'Shymkent', 2),
(50, 'Depot',        'Astana',   0);

INSERT INTO bikes VALUES
(101, 'City Cruiser', 10,  4.50),
(102, 'City Cruiser', 10,  4.50),
(103, 'Mountain X',   20,  7.00),
(104, 'Mountain X',   30,  7.00),
(105, 'Road Sprint',  30,  9.25),
(106, 'Folding Mini', 40,  3.75),
(107, 'Cargo Hauler', 20, 12.00),
(108, 'Road Sprint',  10,  9.25);

INSERT INTO members VALUES
(1, 'Aisha Nurlanova', 'Almaty',   DATE '2023-03-14'),
(2, 'Daniyar Serik',   'Almaty',   DATE '2023-07-02'),
(3, 'Marta Kowalski',  'Astana',   DATE '2024-01-20'),
(4, 'Chen Wei',        'Astana',   DATE '2024-05-11'),
(5, 'Omar Haddad',     'Shymkent', DATE '2024-09-30'),
(6, 'Elena Petrova',   'Almaty',   DATE '2025-02-05');

INSERT INTO rentals VALUES
( 1, 1, 101, DATE '2024-04-05', DATE '2024-04-08', 13.50),
( 2, 1, 103, DATE '2024-06-11', DATE '2024-06-16', 35.00),
( 3, 1, 108, DATE '2025-02-02', DATE '2025-02-04', 18.50),
( 4, 1, 102, DATE '2025-05-20', DATE '2025-05-27', 31.50),
( 5, 2, 101, DATE '2024-05-01', DATE '2024-05-02',  4.50),
( 6, 2, 107, DATE '2024-11-15', DATE '2024-11-19', 48.00),
( 7, 2, 107, DATE '2025-03-08', DATE '2025-03-14', 72.00),
( 8, 3, 104, DATE '2024-02-14', DATE '2024-02-18', 28.00),
( 9, 3, 105, DATE '2024-08-03', DATE '2024-08-06', 27.75),
(10, 3, 104, DATE '2025-01-09', DATE '2025-01-10',  7.00),
(11, 3, 105, DATE '2025-06-01', DATE '2025-06-09', 74.00),
(12, 4, 104, DATE '2024-07-19', DATE '2024-07-21', 14.00),
(13, 4, 105, DATE '2025-04-12', DATE '2025-04-15', 27.75),
(14, 4, 103, DATE '2025-07-23', DATE '2025-07-29', 42.00),
(15, 5, 106, DATE '2024-10-05', DATE '2024-10-12', 26.25),
(16, 5, 106, DATE '2025-01-18', DATE '2025-01-20',  7.50),
(17, 5, 106, DATE '2025-08-14', DATE '2025-08-21', 26.25),
(18, 2, 102, DATE '2025-09-02', DATE '2025-09-05', 13.50),
(19, 1, 101, DATE '2025-10-10', NULL,              NULL),
(20, 4, 108, DATE '2024-12-28', DATE '2025-01-03', 55.50),
(21, 3, 103, DATE '2025-02-26', DATE '2025-03-02', 28.00),
(22, 5, 104, DATE '2025-05-05', DATE '2025-05-08', 21.00);

-- Verify the setup: 5 / 8 / 6 / 22
SELECT (SELECT COUNT(*) FROM stations) AS stations,
       (SELECT COUNT(*) FROM bikes)    AS bikes,
       (SELECT COUNT(*) FROM members)  AS members,
       (SELECT COUNT(*) FROM rentals)  AS rentals;


-- =====================================================================
-- PART 2: Your first function
-- =====================================================================

-- Worked example
CREATE OR REPLACE FUNCTION inc(val INTEGER) RETURNS INTEGER AS $$
DECLARE
    result INTEGER;
BEGIN
    result := val + 1;
    RETURN result;
END; $$
LANGUAGE plpgsql;

SELECT inc(10);   -- 11


-- Exercise 2.1: A function over one row
CREATE OR REPLACE FUNCTION rental_days(p_rental_id INT) RETURNS INT AS $$
DECLARE
    v_days INT;
BEGIN
    SELECT end_date - start_date
      INTO v_days
      FROM rentals
     WHERE rental_id = p_rental_id;
    RETURN v_days;
END; $$
LANGUAGE plpgsql;

SELECT rental_days(2);    -- 5
SELECT rental_days(11);   -- 8
SELECT rental_days(19);   -- NULL (жалға алу әлі жабылмаған, end_date IS NULL)
SELECT rental_days(999);  -- NULL (мұндай жол жоқ, SELECT INTO ештеңе таппады)


-- Exercise 2.2: A function over many rows
CREATE OR REPLACE FUNCTION member_rental_count(p_member_id INT) RETURNS INT AS $$
DECLARE
    v_cnt INT;
BEGIN
    SELECT COUNT(*)
      INTO v_cnt
      FROM rentals
     WHERE member_id = p_member_id;
    RETURN v_cnt;
END; $$
LANGUAGE plpgsql;

SELECT member_rental_count(1);   -- 5
SELECT member_rental_count(5);   -- 4
SELECT member_rental_count(6);   -- 0
SELECT member_rental_count(99);  -- 0


-- Exercise 2.3: Returning text
CREATE OR REPLACE FUNCTION station_city(p_station_id INT) RETURNS VARCHAR AS $$
DECLARE
    v_city VARCHAR;
BEGIN
    SELECT city
      INTO v_city
      FROM stations
     WHERE station_id = p_station_id;
    RETURN v_city;
END; $$
LANGUAGE plpgsql;

SELECT station_city(30);  -- Astana
SELECT station_city(77);  -- NULL


-- Exercise 2.4: Using a function inside a query
SELECT rental_id,
       member_id,
       rental_days(rental_id) AS days
  FROM rentals
 WHERE rental_days(rental_id) > 4
 ORDER BY days DESC, rental_id;


-- =====================================================================
-- PART 3: Parameter modes
-- =====================================================================

-- Exercise 3.1: IN parameters
CREATE OR REPLACE FUNCTION fee_with_discount(p_fee NUMERIC, p_percent NUMERIC)
RETURNS NUMERIC AS $$
BEGIN
    RETURN ROUND(p_fee * (1 - p_percent / 100), 2);
END; $$
LANGUAGE plpgsql;

SELECT fee_with_discount(74.00, 15);   -- 62.90


-- Exercise 3.2: OUT parameters
CREATE OR REPLACE FUNCTION member_stats(
    p_member_id INT,
    OUT rental_cnt INT,
    OUT total_fee  NUMERIC,
    OUT last_start DATE)
AS $$
BEGIN
    SELECT COUNT(*),
           COALESCE(SUM(fee), 0),
           MAX(start_date)
      INTO rental_cnt, total_fee, last_start
      FROM rentals
     WHERE member_id = p_member_id;
END; $$
LANGUAGE plpgsql;

SELECT member_stats(3);            -- бір баған, composite: (5,164.75,2025-06-01)
SELECT * FROM member_stats(3);     -- үш бөлек баған
SELECT * FROM member_stats(6);     -- 0 | 0 | NULL


-- Exercise 3.3: INOUT parameters
CREATE OR REPLACE FUNCTION apply_late_fee(INOUT p_fee NUMERIC)
AS $$
BEGIN
    p_fee := p_fee + 5.00;
END; $$
LANGUAGE plpgsql;

SELECT apply_late_fee(fee) AS fee_with_late_charge
  FROM rentals
 WHERE rental_id = 1;              -- 13.50 + 5.00 = 18.50


-- Exercise 3.4: VARIADIC parameters
CREATE OR REPLACE FUNCTION fee_summary(
    VARIADIC p_fees NUMERIC[],
    OUT total   NUMERIC,
    OUT average NUMERIC,
    OUT largest NUMERIC)
AS $$
BEGIN
    SELECT SUM(p_fees[i]),
           ROUND(AVG(p_fees[i]), 2),
           MAX(p_fees[i])
      INTO total, average, largest
      FROM generate_subscripts(p_fees, 1) g(i);
END; $$
LANGUAGE plpgsql;

SELECT * FROM fee_summary(13.50, 35.00, 18.50, 31.50);   -- 98.50 | 24.63 | 35.00

-- Аргументсіз шақыру — ҚАТЕ (жеке орындап көріңіз):
-- SELECT * FROM fee_summary();
-- [42883] ERROR: function fee_summary() does not exist
-- Hint: No function matches the given name and argument types.
--       You might need to add explicit type casts.


-- Exercise 3.5: Choosing a mode — жауаптары есеп бөлімінде (код қажет емес).


-- =====================================================================
-- PART 4: Default values and function overloading
-- =====================================================================

-- Exercise 4.1: A function with one parameter
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0)
      INTO v_total
      FROM rentals
     WHERE member_id = p_member_id;
    RETURN v_total;
END; $$
LANGUAGE plpgsql;

SELECT total_fees(1);   -- 98.50
SELECT total_fees(6);   -- 0


-- Exercise 4.2: Overloading the name
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT, p_from_date DATE)
RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0)
      INTO v_total
      FROM rentals
     WHERE member_id  = p_member_id
       AND start_date >= p_from_date;
    RETURN v_total;
END; $$
LANGUAGE plpgsql;

SELECT total_fees(1, DATE '2024-01-01');   -- 98.50
SELECT total_fees(1, DATE '2025-01-01');   -- 50.00

-- \df total_fees орнына (DataGrip psql командаларын түсінбейді):
SELECT p.proname                              AS name,
       pg_get_function_identity_arguments(p.oid) AS signature,
       pg_get_function_result(p.oid)          AS returns
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE p.proname = 'total_fees'
   AND n.nspname = 'public';


-- Exercise 4.3: Giving a parameter a default value
CREATE OR REPLACE FUNCTION total_fees(p_member_id INT,
                                      p_from_date DATE DEFAULT DATE '2025-01-01')
RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(fee), 0)
      INTO v_total
      FROM rentals
     WHERE member_id  = p_member_id
       AND start_date >= p_from_date;
    RETURN v_total;
END; $$
LANGUAGE plpgsql;

-- ҚАТЕ (жеке орындап көріңіз):
-- SELECT total_fees(1);
-- [42725] ERROR: function total_fees(integer) is not unique
-- Hint: Could not choose a best candidate function.
--       You might need to add explicit type casts.


-- Exercise 4.4: Resolving the ambiguity
DROP FUNCTION total_fees(INTEGER);
SELECT total_fees(1);   -- 50.00 — (INT, DATE DEFAULT '2025-01-01') нұсқасы жауап береді


-- Exercise 4.5: Overloading on type, not just on count
CREATE OR REPLACE FUNCTION total_fees(p_full_name VARCHAR) RETURNS NUMERIC AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT COALESCE(SUM(r.fee), 0)
      INTO v_total
      FROM members m
      LEFT JOIN rentals r ON r.member_id = m.member_id
     WHERE m.full_name = p_full_name;
    RETURN v_total;
END; $$
LANGUAGE plpgsql;

SELECT total_fees('Aisha Nurlanova');   -- 98.50 (VARCHAR нұсқасы, барлық жылдар)
SELECT total_fees(1);                   -- 50.00 (INT, DATE нұсқасы, 2025-01-01-ден бастап)


-- =====================================================================
-- PART 5: Functions that return a table
-- =====================================================================

-- Exercise 5.1: Search by pattern
CREATE OR REPLACE FUNCTION find_bikes(p_pattern VARCHAR)
RETURNS TABLE (found_id INT, found_model VARCHAR, found_rate NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT b.bike_id, b.model, b.daily_rate
      FROM bikes b
     WHERE b.model ILIKE p_pattern
     ORDER BY b.bike_id;
END; $$
LANGUAGE plpgsql;

SELECT * FROM find_bikes('%road%');   -- 105, 108
SELECT * FROM find_bikes('%Mini');    -- 106
SELECT find_bikes('%road%');          -- бір баған, әр жол composite: (105,"Road Sprint",9.25)


-- Exercise 5.2: A table from a join
CREATE OR REPLACE FUNCTION member_history(p_member_id INT)
RETURNS TABLE (h_rental_id INT,
               h_model     VARCHAR,
               h_station   VARCHAR,
               h_days      INT,
               h_fee       NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT r.rental_id,
           b.model,
           s.station_name,
           r.end_date - r.start_date,
           r.fee
      FROM rentals r
      JOIN bikes    b ON b.bike_id    = r.bike_id
      JOIN stations s ON s.station_id = b.station_id
     WHERE r.member_id = p_member_id
     ORDER BY r.start_date;
END; $$
LANGUAGE plpgsql;

SELECT * FROM member_history(3);


-- Exercise 5.3: When the column names collide
CREATE OR REPLACE FUNCTION bike_list(p_station_id INT)
RETURNS TABLE (bike_id INT, model VARCHAR) AS $$
BEGIN
    RETURN QUERY SELECT bike_id, model FROM bikes WHERE station_id = p_station_id;
END; $$ LANGUAGE plpgsql;

-- ҚАТЕ (жеке орындап көріңіз):
-- SELECT * FROM bike_list(10);
-- [42702] ERROR: column reference "bike_id" is ambiguous
-- Detail: It could refer to either a PL/pgSQL variable or a table column.

-- Fix 1: шығыс бағандардың атын өзгерту.
-- Қайтаратын түр өзгергендіктен, алдымен DROP қажет
-- (CREATE OR REPLACE қайтарылатын түрді өзгерте алмайды).
DROP FUNCTION bike_list(INT);
CREATE FUNCTION bike_list(p_station_id INT)
RETURNS TABLE (out_bike_id INT, out_model VARCHAR) AS $$
BEGIN
    RETURN QUERY SELECT bike_id, model FROM bikes WHERE station_id = p_station_id;
END; $$ LANGUAGE plpgsql;

SELECT * FROM bike_list(10);   -- 101, 102, 108

-- Fix 2: атауларды сақтап, кесте бағандарын алиаспен квалификациялау
DROP FUNCTION bike_list(INT);
CREATE FUNCTION bike_list(p_station_id INT)
RETURNS TABLE (bike_id INT, model VARCHAR) AS $$
BEGIN
    RETURN QUERY
    SELECT b.bike_id, b.model
      FROM bikes b
     WHERE b.station_id = p_station_id
     ORDER BY b.bike_id;
END; $$ LANGUAGE plpgsql;

SELECT * FROM bike_list(10);   -- 101, 102, 108


-- Exercise 5.4: Casting the output
-- Алдымен cast-сыз нұсқа (ҚАТЕНІ көрсету үшін):
CREATE OR REPLACE FUNCTION station_board(p_city VARCHAR)
RETURNS TABLE (s_name VARCHAR, s_bikes INT, s_free INT) AS $$
BEGIN
    RETURN QUERY
    SELECT s.station_name,
           COUNT(b.bike_id),
           s.capacity - COUNT(b.bike_id)
      FROM stations s
      LEFT JOIN bikes b ON b.station_id = s.station_id
     WHERE s.city = p_city
     GROUP BY s.station_id, s.station_name, s.capacity
     ORDER BY s.station_id;
END; $$ LANGUAGE plpgsql;

-- ҚАТЕ (жеке орындап көріңіз):
-- SELECT * FROM station_board('Almaty');
-- [42804] ERROR: structure of query does not match function result type
-- Detail: Returned type bigint does not match expected type integer in column 2.

-- Түзетілген нұсқа — ::INT арқылы cast
CREATE OR REPLACE FUNCTION station_board(p_city VARCHAR)
RETURNS TABLE (s_name VARCHAR, s_bikes INT, s_free INT) AS $$
BEGIN
    RETURN QUERY
    SELECT s.station_name,
           COUNT(b.bike_id)::INT,
           (s.capacity - COUNT(b.bike_id))::INT
      FROM stations s
      LEFT JOIN bikes b ON b.station_id = s.station_id
     WHERE s.city = p_city
     GROUP BY s.station_id, s.station_name, s.capacity
     ORDER BY s.station_id;
END; $$ LANGUAGE plpgsql;

SELECT * FROM station_board('Almaty');
SELECT * FROM station_board('Astana');


-- =====================================================================
-- PART 6: Block structure, DO blocks and subblocks
-- (RAISE NOTICE нәтижесі DataGrip-те Output / Services терезесінде шығады)
-- =====================================================================

-- Exercise 6.1: An anonymous block
DO $$
<<rental_report>>
DECLARE
    total_rentals INTEGER := 0;
BEGIN
    SELECT COUNT(*) INTO total_rentals FROM rentals;
    RAISE NOTICE 'The rentals table holds % rows', total_rentals;
END rental_report $$;

-- END-тен кейінгі белгі сәйкес келмесе — ҚАТЕ (жеке орындап көріңіз):
-- DO $$
-- <<rental_report>>
-- DECLARE
--     total_rentals INTEGER := 0;
-- BEGIN
--     SELECT COUNT(*) INTO total_rentals FROM rentals;
--     RAISE NOTICE 'The rentals table holds % rows', total_rentals;
-- END wrong_label $$;
-- [42601] ERROR: end label "wrong_label" differs from block's label "rental_report"


-- Exercise 6.2: A subblock and a hidden variable
DO $$
<<outer_block>>
DECLARE
    fee_total NUMERIC;
BEGIN
    SELECT SUM(fee) INTO fee_total FROM rentals;
    RAISE NOTICE '1) Outer, before subblock: %', fee_total;

    <<inner_block>>
    DECLARE
        fee_total NUMERIC;   -- сыртқы айнымалыны жасырады
    BEGIN
        SELECT SUM(fee) INTO fee_total
          FROM rentals
         WHERE start_date >= DATE '2025-01-01';
        RAISE NOTICE '2) Subblock own value: %', fee_total;
        RAISE NOTICE '3) Outer via label:    %', outer_block.fee_total;
    END inner_block;

    RAISE NOTICE '4) Outer, after subblock: %', fee_total;
END outer_block $$;
-- Нәтиже: 621.50 / 369.00 / 621.50 / 621.50


-- Exercise 6.3: Declarations are local
-- Бірінші қадам — ҚАТЕ (жеке орындап көріңіз):
-- DO $$
-- <<outer_block>>
-- BEGIN
--     <<sub_one>>
--     DECLARE
--         open_cnt INT;
--     BEGIN
--         SELECT COUNT(*) INTO open_cnt FROM rentals WHERE end_date IS NULL;
--         RAISE NOTICE 'sub_one sees open_cnt = %', open_cnt;
--     END sub_one;
--
--     <<sub_two>>
--     BEGIN
--         RAISE NOTICE 'sub_two sees open_cnt = %', open_cnt;
--     END sub_two;
-- END outer_block $$;
-- [42703] ERROR: column "open_cnt" does not exist

-- Екінші қадам — айнымалы сыртқы блокта жарияланған, екі субблок та көреді:
DO $$
<<outer_block>>
DECLARE
    open_cnt INT;
BEGIN
    <<sub_one>>
    BEGIN
        SELECT COUNT(*) INTO open_cnt FROM rentals WHERE end_date IS NULL;
        RAISE NOTICE 'sub_one sees open_cnt = %', open_cnt;
    END sub_one;

    <<sub_two>>
    BEGIN
        RAISE NOTICE 'sub_two sees open_cnt = %', open_cnt;
    END sub_two;
END outer_block $$;


-- Exercise 6.4: From a block to a function
CREATE OR REPLACE FUNCTION fee_split(p_from_date DATE,
                                     OUT before_total NUMERIC,
                                     OUT after_total  NUMERIC)
AS $$
BEGIN
    SELECT COALESCE(SUM(fee) FILTER (WHERE start_date <  p_from_date), 0),
           COALESCE(SUM(fee) FILTER (WHERE start_date >= p_from_date), 0)
      INTO before_total, after_total
      FROM rentals;
END; $$
LANGUAGE plpgsql;

SELECT * FROM fee_split(DATE '2025-01-01');   -- 252.50 | 369.00

-- Тексеру: екі сан кестенің жалпы сомасына тең
SELECT f.before_total + f.after_total      AS split_sum,
       (SELECT SUM(fee) FROM rentals)      AS table_total
  FROM fee_split(DATE '2025-01-01') f;


-- =====================================================================
-- PART 7: Practical scenarios
-- =====================================================================

-- Exercise 7.1: Station occupancy
-- capacity = 0 болса, capacity_pct = NULL қайтарылады:
-- бос орны жоқ станция үшін пайыз мағынасыз ("анықталмаған"),
-- ал 0 немесе 100 жалған ақпарат береді.
CREATE OR REPLACE FUNCTION station_load(p_station_id INT,
                                        OUT bikes_parked INT,
                                        OUT capacity_pct NUMERIC)
AS $$
DECLARE
    v_capacity INT;
BEGIN
    SELECT capacity INTO v_capacity
      FROM stations
     WHERE station_id = p_station_id;

    SELECT COUNT(*) INTO bikes_parked
      FROM bikes
     WHERE station_id = p_station_id;

    IF v_capacity IS NULL OR v_capacity = 0 THEN
        capacity_pct := NULL;
    ELSE
        capacity_pct := ROUND(bikes_parked * 100.0 / v_capacity, 1);
    END IF;
END; $$
LANGUAGE plpgsql;

SELECT s.station_id, s.station_name, l.*
  FROM stations s, LATERAL station_load(s.station_id) l
 ORDER BY s.station_id;


-- Exercise 7.2: Top members, with a default
CREATE OR REPLACE FUNCTION top_members(p_limit INT DEFAULT 3)
RETURNS TABLE (t_name VARCHAR, t_rentals INT, t_spent NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT m.full_name,
           COUNT(r.rental_id)::INT,
           COALESCE(SUM(r.fee), 0)
      FROM members m
      LEFT JOIN rentals r ON r.member_id = m.member_id
     GROUP BY m.member_id, m.full_name
     ORDER BY COALESCE(SUM(r.fee), 0) DESC, m.full_name
     LIMIT p_limit;
END; $$
LANGUAGE plpgsql;

SELECT * FROM top_members();    -- үздік 3
SELECT * FROM top_members(6);   -- барлығы, Elena Petrova 0 | 0


-- Exercise 7.3: An invoice for an open rental
CREATE OR REPLACE FUNCTION rental_invoice(p_rental_id INT)
RETURNS TABLE (i_member VARCHAR,
               i_model  VARCHAR,
               i_days   INT,
               i_amount NUMERIC,
               i_status TEXT) AS $$
BEGIN
    RETURN QUERY
    SELECT m.full_name,
           b.model,
           COALESCE(r.end_date, CURRENT_DATE) - r.start_date,
           ROUND((COALESCE(r.end_date, CURRENT_DATE) - r.start_date) * b.daily_rate, 2),
           CASE WHEN r.end_date IS NULL THEN 'OPEN' ELSE 'CLOSED' END
      FROM rentals r
      JOIN members m ON m.member_id = r.member_id
      JOIN bikes   b ON b.bike_id   = r.bike_id
     WHERE r.rental_id = p_rental_id;
END; $$
LANGUAGE plpgsql;

SELECT * FROM rental_invoice(11);   -- 8 күн × 9.25 = 74.00, CLOSED
SELECT * FROM rental_invoice(19);   -- CURRENT_DATE-ке дейін, OPEN

-- Тексеру: 11-жалдау үшін есептелген сома сақталған fee-ге тең бе?
SELECT i.i_amount, r.fee, i.i_amount = r.fee AS matches
  FROM rental_invoice(11) i, rentals r
 WHERE r.rental_id = 11;


-- Exercise 7.4: A report per city
CREATE OR REPLACE FUNCTION city_report(p_city VARCHAR)
RETURNS TABLE (c_members INT, c_rentals INT, c_revenue NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT COUNT(DISTINCT m.member_id)::INT,
           COUNT(r.rental_id)::INT,
           COALESCE(SUM(r.fee), 0)
      FROM members m
      LEFT JOIN rentals r ON r.member_id = m.member_id
     WHERE m.city = p_city;
END; $$
LANGUAGE plpgsql;

-- Overload: күн шарты ON ішінде — тіпті жалдауы жоқ мүшелер де саналады
CREATE OR REPLACE FUNCTION city_report(p_city VARCHAR, p_from_date DATE)
RETURNS TABLE (c_members INT, c_rentals INT, c_revenue NUMERIC) AS $$
BEGIN
    RETURN QUERY
    SELECT COUNT(DISTINCT m.member_id)::INT,
           COUNT(r.rental_id)::INT,
           COALESCE(SUM(r.fee), 0)
      FROM members m
      LEFT JOIN rentals r
             ON r.member_id  = m.member_id
            AND r.start_date >= p_from_date
     WHERE m.city = p_city;
END; $$
LANGUAGE plpgsql;

SELECT * FROM city_report('Almaty');                       -- 3 | 9  | 236.50
SELECT * FROM city_report('Almaty', DATE '2025-01-01');    -- 3 | 5  | 135.50
SELECT * FROM city_report('Astana');
SELECT * FROM city_report('Astana', DATE '2025-01-01');

-- Салыстыру: шарт ON-да vs WHERE-де (Almaty, 2025-01-01)
SELECT 'condition in ON'    AS variant, COUNT(DISTINCT m.member_id) AS members
  FROM members m
  LEFT JOIN rentals r ON r.member_id = m.member_id
                     AND r.start_date >= DATE '2025-01-01'
 WHERE m.city = 'Almaty'
UNION ALL
SELECT 'condition in WHERE' AS variant, COUNT(DISTINCT m.member_id)
  FROM members m
  LEFT JOIN rentals r ON r.member_id = m.member_id
 WHERE m.city = 'Almaty'
   AND r.start_date >= DATE '2025-01-01';
-- ON: 3 мүше; WHERE: 2 мүше (Elena Petrova жоғалады — WHERE NULL жолдарды сүзеді)


-- =====================================================================
-- Барлық құрылған функциялар тізімі (\df орнына)
-- =====================================================================
SELECT p.proname                                 AS name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid)             AS returns
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = 'public'
 ORDER BY p.proname, arguments;

-- Функция анықтамасын оқу (\sf орнына):
SELECT pg_get_functiondef('total_fees(integer, date)'::regprocedure);
