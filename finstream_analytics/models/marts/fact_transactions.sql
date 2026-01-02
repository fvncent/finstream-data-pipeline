-- How much transaction volume did the 'West Coast' region process yesterday??

WITH transactions AS (
    SELECT * FROM {{ ref('stg_transactions') }}
),

accounts AS(
    SELECT * FROM {{ ref('stg_accounts') }} 
),

branches AS (
    SELECT * FROM {{ ref('stg_branches') }}
)

SELECT
    -- Keys
    t.txn_id,
    t.account_id,
    a.branch_id,
    b.region_id,
    
    -- Details
    t.txn_type,
    t.status,
    t.is_credit,
    
    -- Metrics
    t.amount,
    
    -- Context
    b.branch_name,
    b.state AS branch_state,
    
    -- Timestamps
    t.txn_date,
    t.created_at

FROM transactions t
LEFT JOIN accounts a ON t.account_id = a.account_id
LEFT JOIN branches b ON a.branch_id = b.branch_id