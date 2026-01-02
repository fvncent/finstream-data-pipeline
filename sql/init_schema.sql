-- 1. CLEANUP
DROP TABLE IF EXISTS loan_payments;
DROP TABLE IF EXISTS loans;
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS account_holders; -- The Bridge
DROP TABLE IF EXISTS accounts;
DROP TABLE IF EXISTS employees;
DROP TABLE IF EXISTS branches;
DROP TABLE IF EXISTS merchants;
DROP TABLE IF EXISTS transaction_types;
DROP TABLE IF EXISTS users;

-- 2. REFERENCE & DIMENSION TABLES

-- Branches (Location Hierarchy)
CREATE TABLE branches (
    branch_id VARCHAR(50) PRIMARY KEY,
    branch_name VARCHAR(100),
    city VARCHAR(50),
    state VARCHAR(50),
    zip_code VARCHAR(20)
);

-- Employees (Internal Operations)
CREATE TABLE employees (
    employee_id VARCHAR(50) PRIMARY KEY,
    branch_id VARCHAR(50),
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    role VARCHAR(50), -- 'Teller', 'Manager', 'Loan Officer'
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

-- Users (Customers)
CREATE TABLE users (
    user_id VARCHAR(50) PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100),
    address VARCHAR(255),
    phone VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Merchants
CREATE TABLE merchants (
    merchant_id VARCHAR(50) PRIMARY KEY,
    merchant_name VARCHAR(100),
    merchant_category VARCHAR(50),
    merchant_city VARCHAR(50)
);

-- Transaction Types
CREATE TABLE transaction_types (
    type_id VARCHAR(10) PRIMARY KEY,
    type_name VARCHAR(50),
    is_credit BOOLEAN
);

-- 3. CORE BANKING TABLES

-- Accounts (Note: No User_ID here anymore! This is decoupled.)
CREATE TABLE accounts (
    account_id VARCHAR(50) PRIMARY KEY,
    branch_id VARCHAR(50), -- Which branch "owns" this account
    account_type VARCHAR(20), -- 'Checking', 'Savings'
    balance DECIMAL(15, 2),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (branch_id) REFERENCES branches(branch_id)
);

-- Account_Holders (THE BRIDGE TABLE - Many-to-Many)
-- This allows Joint Accounts (User A and User B both own Account X)
CREATE TABLE account_holders (
    holder_id VARCHAR(50) PRIMARY KEY,
    user_id VARCHAR(50),
    account_id VARCHAR(50),
    relationship_type VARCHAR(20), -- 'Primary', 'Joint'
    FOREIGN KEY (user_id) REFERENCES users(user_id),
    FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

-- Transactions (Fact Table 1)
CREATE TABLE transactions (
    txn_id VARCHAR(50) PRIMARY KEY,
    account_id VARCHAR(50),
    merchant_id VARCHAR(50), 
    type_id VARCHAR(10),
    amount DECIMAL(10, 2),
    txn_date TIMESTAMP,
    FOREIGN KEY (account_id) REFERENCES accounts(account_id),
    FOREIGN KEY (merchant_id) REFERENCES merchants(merchant_id),
    FOREIGN KEY (type_id) REFERENCES transaction_types(type_id)
);

-- 4. LENDING PRODUCT TABLES

-- Loans (Fact Table 2 - Different Grain)
CREATE TABLE loans (
    loan_id VARCHAR(50) PRIMARY KEY,
    user_id VARCHAR(50),
    amount DECIMAL(15, 2),
    interest_rate DECIMAL(5, 2),
    start_date DATE,
    end_date DATE,
    status VARCHAR(20), -- 'Active', 'Paid', 'Defaulted'
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- 5. REPLICATION
ALTER SYSTEM SET wal_level = logical;

-- 6. SEED STATIC DATA
INSERT INTO transaction_types (type_id, type_name, is_credit) VALUES 
('PURCH', 'Purchase', FALSE), ('REFUND', 'Refund', TRUE), 
('TRANS', 'Transfer', FALSE), ('SALARY', 'Salary Deposit', TRUE);