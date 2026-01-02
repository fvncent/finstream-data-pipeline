import psycopg2
import random
import time
import os
import uuid
from datetime import datetime, timedelta
from faker import Faker
from decimal import Decimal

from dotenv import load_dotenv

# Load variables from .env file
load_dotenv()

# --- CONFIGURATION ---
DB_HOST = os.getenv("DB_HOST")
DB_NAME = os.getenv("DB_NAME")
DB_USER = os.getenv("DB_USER")
DB_PASS = os.getenv("DB_PASS")


# --- INITIALIZATION ---
fake = Faker()

CACHE = {
    'branches': [],
    'employees': [],
    'users': [],
    'accounts': [],
    'loan_products': ['PERS_UNSEC', 'AUTO_NEW', 'AUTO_USED', 'MORT_30YR', 'MORT_15YR', 'STUDENT', 'HELOC'],
    'txn_types_debit': ['PURCH', 'ATM', 'WIRE_OUT', 'ACH_OUT', 'WITHDRAW', 'FEE'],
    'txn_types_credit': ['DEPOSIT', 'SALARY', 'REFUND', 'WIRE_IN', 'ACH_IN', 'INT_PAID']
}

def get_db_connection():
    try:
        return psycopg2.connect(host=DB_HOST, database=DB_NAME, user=DB_USER, password=DB_PASS)
    except Exception as e:
        print(f"❌ Connection Failed: {e}")
        return None

# --- GENERATORS (Now with explicit timestamps) ---

def generate_org_structure(conn):
    """Creates Branches and Employees with varied hire dates (2010-2025)"""
    cur = conn.cursor()
    regions = ['WEST', 'EAST', 'NORTHEAST', 'SOUTHEAST', 'MOUNTAIN', 'WEST_COAST']
    print("🏢 Building Historical Org Structure...")
    
    for _ in range(5): 
        branch_id = str(uuid.uuid4())
        city = fake.city()
        region = random.choice(regions)
        # Random opened date between 2010 and 2020
        opened_date = fake.date_between(start_date='-15y', end_date='-5y')
        
        try:
            cur.execute("""
                INSERT INTO branches (branch_id, branch_code, branch_name, region_id, city, state_province, country_code, is_active, opened_date, created_at)
                VALUES (%s, %s, %s, %s, %s, %s, 'US', TRUE, %s, %s)
                ON CONFLICT DO NOTHING RETURNING branch_id;
            """, (branch_id, fake.bothify(text='BR-####'), f"{city} Main", region, city, fake.state_abbr(), opened_date, opened_date))
            
            if cur.fetchone():
                CACHE['branches'].append(branch_id)
                # Manager hired shortly after branch opened
                manager_date = opened_date + timedelta(days=random.randint(1, 60))
                manager_id = str(uuid.uuid4())
                cur.execute("""
                    INSERT INTO employees (employee_id, branch_id, first_name, last_name, email, role, hire_date, is_active, created_at)
                    VALUES (%s, %s, %s, %s, %s, 'Branch Manager', %s, TRUE, %s)
                """, (manager_id, branch_id, fake.first_name(), fake.last_name(), fake.unique.email(), manager_date, manager_date))
                
                # Staff hired over the years
                for _ in range(random.randint(3, 8)):
                    hire_date = fake.date_between(start_date=manager_date, end_date='today')
                    cur.execute("""
                        INSERT INTO employees (employee_id, branch_id, manager_id, first_name, last_name, email, role, hire_date, is_active, created_at)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s, TRUE, %s)
                    """, (str(uuid.uuid4()), branch_id, manager_id, fake.first_name(), fake.last_name(), fake.unique.email(), random.choice(['Teller', 'Loan Officer']), hire_date, hire_date))
        except Exception:
            conn.rollback()
            continue
    conn.commit()

def onboard_customer(conn, custom_date=None):
    """Creates a User & Account. If custom_date is set, it's historical."""
    cur = conn.cursor()
    user_id = str(uuid.uuid4())
    account_id = str(uuid.uuid4())
    
    # If no date provided, use NOW (Live Mode). Else use provided date (History Mode)
    event_date = custom_date if custom_date else datetime.now()
    
    try:
        cur.execute("""
            INSERT INTO users (
                user_id, first_name, last_name, email, address_line1, city, state_province, 
                country_code, kyc_status, credit_score, customer_segment, created_at, updated_at
            ) VALUES (%s, %s, %s, %s, %s, %s, %s, 'US', %s, %s, %s, %s, %s);
        """, (user_id, fake.first_name(), fake.last_name(), fake.unique.email(), fake.street_address(), fake.city(), fake.state_abbr(), random.choice(['VERIFIED', 'PENDING']), random.randint(580, 850), random.choices(['RETAIL', 'PREMIER'], weights=[90, 10])[0], event_date, event_date))
        
        acct_type = random.choice(['CHK_BASIC', 'CHK_PREMIER', 'SAV_BASIC'])
        branch = random.choice(CACHE['branches']) if CACHE['branches'] else None
        
        cur.execute("""
            INSERT INTO accounts (
                account_id, account_number, account_type_code, branch_id, current_balance, status, opened_date, created_at
            ) VALUES (%s, %s, %s, %s, %s, 'ACTIVE', %s, %s);
        """, (account_id, fake.unique.bban(), acct_type, branch, round(random.uniform(50, 5000), 2), event_date, event_date))
        
        cur.execute("INSERT INTO account_holders (holder_id, account_id, user_id, relationship_type, created_at) VALUES (%s, %s, %s, 'PRIMARY', %s)", (str(uuid.uuid4()), account_id, user_id, event_date))
        
        conn.commit()
        CACHE['users'].append(user_id)
        CACHE['accounts'].append(account_id)
        if not custom_date: print(f"👤 New User: {user_id[:8]}")
        
    except Exception:
        conn.rollback()

def generate_transaction(conn, custom_date=None):
    if not CACHE['accounts']: return
    cur = conn.cursor()
    txn_id = str(uuid.uuid4())
    account_id = random.choice(CACHE['accounts'])
    event_date = custom_date if custom_date else datetime.now()

    if random.random() < 0.8: # Debit
        type_code = random.choice(CACHE['txn_types_debit'])
        is_credit = False
        amount = round(random.uniform(5.00, 200.00), 2)
        desc = f"PURCHASE" if type_code == 'PURCH' else type_code
        channel = 'POS'
    else: # Credit
        type_code = random.choice(CACHE['txn_types_credit'])
        is_credit = True
        amount = round(random.uniform(500.00, 3000.00), 2)
        desc = f"INCOMING {type_code}"
        channel = 'ACH'

    try:
        cur.execute("""
            INSERT INTO transactions (
                txn_id, account_id, type_code, amount, is_credit, 
                txn_date, status, description, channel, created_at
            ) VALUES (%s, %s, %s, %s, %s, %s, 'COMPLETED', %s, %s, %s);
        """, (txn_id, account_id, type_code, amount, is_credit, event_date, desc, channel, event_date))
        conn.commit()
        if not custom_date: print(f"   {'🟢' if is_credit else '🔴'} {type_code} ${amount}")
    except Exception:
        conn.rollback()

def generate_loan(conn, custom_date=None):
    if not CACHE['users']: return
    cur = conn.cursor()
    loan_id = str(uuid.uuid4())
    user_id = random.choice(CACHE['users'])
    product = random.choice(CACHE['loan_products'])
    event_date = custom_date if custom_date else datetime.now()
    
    amount = round(random.uniform(5000, 50000), 2)
    term = 36
    
    try:
        cur.execute("""
            INSERT INTO loans (
                loan_id, user_id, product_code, principal_amount, 
                interest_rate, term_months, start_date, maturity_date, 
                first_payment_date, monthly_payment, total_payments, current_balance, status, created_at
            ) VALUES (%s, %s, %s, %s, 0.065, %s, %s, %s + interval '%s months', %s + interval '1 month', %s, %s, %s, 'ACTIVE', %s);
        """, (loan_id, user_id, product, amount, term, event_date, event_date, term, event_date, amount/term, term, amount, event_date))
        conn.commit()
        if not custom_date: print(f"📄 Loan: ${amount} ({product})")
    except Exception:
        conn.rollback()

def backfill_history(conn):
    """Generates 10 years of history (2015-2024)"""
    print("\n📚 STARTING HISTORICAL BACKFILL (2015-2025)...")
    print("   This may take a minute. Populating 10 years of data...")
    
    # 1. Create older users/accounts per year
    for year in range(2015, 2026):
        print(f"   ... Processing Year {year}")
        # Add 5-10 users per historical year
        for _ in range(random.randint(5, 10)):
            # Random date within that year
            d = fake.date_time_between(start_date=datetime(year, 1, 1), end_date=datetime(year, 12, 31))
            onboard_customer(conn, custom_date=d)
            
            # Add some loans for these users
            if random.random() < 0.3:
                generate_loan(conn, custom_date=d)

        # Add 20-50 transactions per year
        for _ in range(random.randint(20, 50)):
            d = fake.date_time_between(start_date=datetime(year, 1, 1), end_date=datetime(year, 12, 31))
            generate_transaction(conn, custom_date=d)
            
    print("✅ Backfill Complete. Database now has 10 years of history.")

# --- MAIN ---
def main():
    conn = get_db_connection()
    if not conn: return
    
    # 1. Static Org
    generate_org_structure(conn)
    
    # 2. History Mode (The Time Machine)
    backfill_history(conn)
    
    # 3. Live Mode
    print("\n⚡ SWITCHING TO LIVE REAL-TIME MODE...")
    try:
        while True:
            roll = random.random()
            if roll < 0.70: generate_transaction(conn)
            elif roll < 0.95: onboard_customer(conn)
            else: generate_loan(conn)
            time.sleep(random.uniform(0.5, 1.5))
    except KeyboardInterrupt:
        print("\nStopped.")
    finally:
        conn.close()

if __name__ == "__main__":
    main()