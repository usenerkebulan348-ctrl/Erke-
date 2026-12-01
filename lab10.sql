DROP TABLE IF EXISTS accounts;
DROP TABLE IF EXISTS products;

CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    balance DECIMAL(10, 2) DEFAULT 0.00
);

CREATE TABLE products (
    id SERIAL PRIMARY KEY,
    shop VARCHAR(100) NOT NULL,
    product VARCHAR(100) NOT NULL,
    price DECIMAL(10, 2) NOT NULL
);

INSERT INTO accounts (name, balance) VALUES
    ('Alice', 1000.00),
    ('Bob', 500.00),
    ('Wally', 750.00);

INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

SELECT * FROM accounts ORDER BY id;
SELECT * FROM products ORDER BY id;



BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
COMMIT;

SELECT * FROM accounts ORDER BY id;


BEGIN;
UPDATE accounts SET balance = balance - 500.00 WHERE name = 'Alice';
SELECT * FROM accounts WHERE name = 'Alice';   -- 400.00
ROLLBACK;
SELECT * FROM accounts WHERE name = 'Alice';   -- 900.00

-- a) 400.00 (900.00 - 500.00), visible only inside this transaction.
-- b) 900.00. ROLLBACK cancelled the UPDATE.
-- c) When an error occurs (constraint violation, insufficient funds, failed
--    payment, exception in application code), when the user cancels an
--    operation, or when wrong data was entered by mistake.


-- =====================================================================
-- 3.4 TASK 3: SAVEPOINT
-- =====================================================================
BEGIN;
UPDATE accounts SET balance = balance - 100.00 WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Bob';
-- Oops, should transfer to Wally instead
ROLLBACK TO my_savepoint;
UPDATE accounts SET balance = balance + 100.00 WHERE name = 'Wally';
COMMIT;

SELECT * FROM accounts ORDER BY id;

-- a) Alice = 800.00, Bob = 600.00, Wally = 850.00.
-- b) Bob was credited temporarily inside the transaction, but ROLLBACK TO
--    my_savepoint undid that UPDATE. In the final state Bob is NOT credited
--    (his balance stays 600.00).
-- c) A savepoint undoes only part of the work. The changes made before the
--    savepoint (Alice's debit) are kept, so we do not have to repeat them,
--    and the whole operation still stays one atomic transaction.


-- =====================================================================
-- 3.5 TASK 4: Isolation levels (needs Console 2 = lab10_terminal2.sql)
-- =====================================================================

-- ---------- Scenario A: READ COMMITTED ----------
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Coke 2.50, Pepsi 3.00
-- >>> Now run Task 4 Scenario A in Console 2 (DELETE + INSERT + COMMIT)
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Fanta 3.50
COMMIT;

-- Reset data before Scenario B
DELETE FROM products;
INSERT INTO products (shop, product, price) VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

-- ---------- Scenario B: SERIALIZABLE ----------
BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Coke 2.50, Pepsi 3.00
-- >>> Now run Task 4 Scenario B in Console 2 (DELETE + INSERT + COMMIT)
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- still Coke 2.50, Pepsi 3.00
COMMIT;
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- now Fanta 3.50

-- a) Before Terminal 2 commits: Coke 2.50 and Pepsi 3.00.
--    After Terminal 2 commits: only Fanta 3.50.
-- b) Terminal 1 sees Coke and Pepsi both times. It does not see Terminal 2's
--    changes until it finishes its own transaction.
-- c) READ COMMITTED takes a new snapshot for EVERY statement, so a second
--    SELECT sees data committed by others in the meantime (non-repeatable
--    reads and phantoms are possible). SERIALIZABLE uses one snapshot for the
--    WHOLE transaction and behaves as if transactions ran one after another,
--    so the data does not change during the transaction. If a real conflict
--    happens, PostgreSQL aborts one transaction with a serialization error.


-- =====================================================================
-- 3.6 TASK 5: Phantom read (REPEATABLE READ)
-- =====================================================================
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';  -- 3.50 / 3.50
-- >>> Now run Task 5 in Console 2 (INSERT Sprite + COMMIT)
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';  -- still 3.50 / 3.50
COMMIT;
SELECT MAX(price), MIN(price) FROM products WHERE shop = 'Joe''s Shop';  -- 4.00 / 3.50

-- a) No. In PostgreSQL, REPEATABLE READ uses one snapshot for the whole
--    transaction, so the new 'Sprite' row is not visible until COMMIT.
--    (The SQL standard allows phantoms at this level, but PostgreSQL's
--    implementation is stricter and prevents them.)
-- b) A phantom read happens when a transaction runs the same query twice and
--    the second time gets a different SET of rows, because another
--    transaction inserted or deleted rows that match the condition.
-- c) By the SQL standard: SERIALIZABLE. In PostgreSQL: REPEATABLE READ and
--    SERIALIZABLE.


-- =====================================================================
-- 3.7 TASK 6: Dirty read (READ UNCOMMITTED)
-- =====================================================================
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Fanta 3.50, Sprite 4.00
-- >>> Console 2: run BEGIN + UPDATE (do NOT commit)
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Fanta still 3.50
-- >>> Console 2: run ROLLBACK
SELECT * FROM products WHERE shop = 'Joe''s Shop';   -- Fanta 3.50
COMMIT;

-- a) In PostgreSQL: No. PostgreSQL treats READ UNCOMMITTED exactly like
--    READ COMMITTED, so dirty reads never happen. In a DBMS that allows dirty
--    reads (e.g. SQL Server, MySQL), Terminal 1 would see 99.99. That is a
--    problem because this value was rolled back and never really existed;
--    decisions based on it would be wrong.
-- b) A dirty read is reading data written by another transaction that has
--    not committed yet (and may still be rolled back).
-- c) It can return invalid, temporary data, which leads to wrong reports,
--    wrong calculations and inconsistent decisions. Data integrity is more
--    important than the small performance gain.


-- =====================================================================
-- 4. INDEPENDENT EXERCISES
-- =====================================================================

-- ---------- Exercise 1: transfer $200 from Bob to Wally if funds allow ----------
DO $$
DECLARE
    v_amount  DECIMAL(10, 2) := 200.00;
    v_balance DECIMAL(10, 2);
BEGIN
    -- lock Bob's row so nobody changes it during the check
    SELECT balance INTO v_balance
    FROM accounts WHERE name = 'Bob'
    FOR UPDATE;

    IF v_balance IS NULL THEN
        RAISE EXCEPTION 'Account Bob not found';
    END IF;

    IF v_balance < v_amount THEN
        RAISE EXCEPTION 'Insufficient funds: Bob has %, needs %', v_balance, v_amount;
    END IF;

    UPDATE accounts SET balance = balance - v_amount WHERE name = 'Bob';
    UPDATE accounts SET balance = balance + v_amount WHERE name = 'Wally';

    RAISE NOTICE 'Transfer of % from Bob to Wally completed', v_amount;
EXCEPTION
    WHEN OTHERS THEN
        -- any error -> all changes of this block are rolled back
        RAISE NOTICE 'Transfer failed and was rolled back: %', SQLERRM;
END $$;

SELECT * FROM accounts ORDER BY id;
-- Result: Bob 600.00 -> 400.00, Wally 850.00 -> 1050.00.
-- Run the DO block again 2 more times: the 3rd run prints
-- "Insufficient funds: Bob has 0.00, needs 200.00" and changes nothing.


-- ---------- Exercise 2: multiple savepoints ----------
BEGIN;
INSERT INTO products (shop, product, price) VALUES ('Joe''s Shop', 'Mirinda', 2.00);
SAVEPOINT sp1;
UPDATE products SET price = 2.75 WHERE product = 'Mirinda';
SAVEPOINT sp2;
DELETE FROM products WHERE product = 'Mirinda';
ROLLBACK TO sp1;
COMMIT;

SELECT * FROM products ORDER BY id;
-- Final state: Fanta 3.50, Sprite 4.00, Mirinda 2.00.
-- ROLLBACK TO sp1 undid both the UPDATE and the DELETE (they were made after
-- sp1), but kept the INSERT. So Mirinda exists with its original price 2.00.


-- ---------- Exercise 3: two users withdraw from the same account ----------
-- Prepare the account (Console 1):
DELETE FROM accounts WHERE name = 'Shared';
INSERT INTO accounts (name, balance) VALUES ('Shared', 1000.00);

-- Case 1: READ COMMITTED, "read, then write" -> LOST UPDATE
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT balance FROM accounts WHERE name = 'Shared';      -- 1000.00
-- >>> Console 2: Exercise 3 Case 1, steps 1-2 (BEGIN + SELECT)
UPDATE accounts SET balance = 1000.00 - 300.00 WHERE name = 'Shared';   -- app computed 700
COMMIT;
-- >>> Console 2: Exercise 3 Case 1, steps 3-4 (UPDATE to 800 + COMMIT)
SELECT balance FROM accounts WHERE name = 'Shared';
-- Result: 800.00. 500 was withdrawn in total, but only 200 left the account.
-- User 1's withdrawal of 300 is LOST.

-- Case 2: REPEATABLE READ -> PostgreSQL detects the conflict
UPDATE accounts SET balance = 1000.00 WHERE name = 'Shared';
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT balance FROM accounts WHERE name = 'Shared';      -- 1000.00
-- >>> Console 2: Exercise 3 Case 2, steps 1-2 (BEGIN RR + SELECT)
UPDATE accounts SET balance = balance - 300.00 WHERE name = 'Shared';
-- >>> Console 2: step 3 (UPDATE) - it WAITS for the lock
COMMIT;
-- >>> Console 2 now fails with:
--     ERROR: could not serialize access due to concurrent update
--     Console 2 must ROLLBACK and retry.
SELECT balance FROM accounts WHERE name = 'Shared';      -- 700.00 (correct)
-- SERIALIZABLE behaves the same way here (one transaction is aborted).

-- Case 3: READ COMMITTED + SELECT ... FOR UPDATE -> correct, no error
UPDATE accounts SET balance = 1000.00 WHERE name = 'Shared';
BEGIN;
SELECT balance FROM accounts WHERE name = 'Shared' FOR UPDATE;   -- locks the row
-- >>> Console 2: Exercise 3 Case 3 (SELECT ... FOR UPDATE) - it WAITS
UPDATE accounts SET balance = balance - 300.00 WHERE name = 'Shared';
COMMIT;
-- >>> Console 2 continues, sees 700.00, withdraws 200, commits
SELECT balance FROM accounts WHERE name = 'Shared';      -- 500.00 (correct)

-- Conclusion: READ COMMITTED with "read then write" in the application loses
-- updates. REPEATABLE READ / SERIALIZABLE prevent it by aborting the second
-- transaction (it must retry). Row locking (FOR UPDATE) or an atomic
-- "balance = balance - x" UPDATE makes the second user wait instead.


-- ---------- Exercise 4: Sally sees MAX < MIN ----------
DROP TABLE IF EXISTS Sells;
CREATE TABLE Sells (
    shop    VARCHAR(100),
    product VARCHAR(100),
    price   DECIMAL(10, 2)
);
INSERT INTO Sells VALUES ('Joe''s Bar', 'Bud', 2.50), ('Joe''s Bar', 'Miller', 3.00);

-- Problem: Sally (Console 1) runs two separate statements WITHOUT a transaction
SELECT MAX(price) FROM Sells WHERE shop = 'Joe''s Bar';   -- 3.00
-- >>> Console 2: Exercise 4 Problem (Joe deletes old beers, inserts Heineken 3.50)
SELECT MIN(price) FROM Sells WHERE shop = 'Joe''s Bar';   -- 3.50
-- Sally sees MAX = 3.00 < MIN = 3.50. This is impossible for one real state:
-- each statement saw a different version of the table.

-- Reset
DELETE FROM Sells;
INSERT INTO Sells VALUES ('Joe''s Bar', 'Bud', 2.50), ('Joe''s Bar', 'Miller', 3.00);

-- Fix: Sally reads inside ONE REPEATABLE READ transaction,
--      Joe makes his changes inside ONE transaction
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price) FROM Sells WHERE shop = 'Joe''s Bar';   -- 3.00
-- >>> Console 2: Exercise 4 Fix (Joe's BEGIN ... COMMIT)
SELECT MIN(price) FROM Sells WHERE shop = 'Joe''s Bar';   -- 2.50
COMMIT;
