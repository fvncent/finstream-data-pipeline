WITH source AS (
    SELECT * FROM {{ source('finstream_raw', 'RAW_ACCOUNTS') }}
),

cleaned AS (
    SELECT
        account_id,
        account_number, -- Note: In your raw schema this might be linked differently, checking schema... 
                 -- Wait, raw_accounts doesn't have user_id. It has branch_id. 
                 -- Users are linked via account_holders. We need to stage that too if we want the link!
                 -- For now, let's stage the account itself.
        branch_id,
        account_type_code AS account_type,
        status,
        
        -- Financials
        TRY_CAST(current_balance AS DECIMAL(18, 2)) AS current_balance,
        TRY_CAST(interest_rate AS DECIMAL(10, 4)) AS interest_rate,
        
        -- Dates
        TRY_TO_DATE(opened_date) AS opened_date,
        TRY_TO_TIMESTAMP(created_at) AS created_at
    FROM source
)

SELECT * FROM cleaned