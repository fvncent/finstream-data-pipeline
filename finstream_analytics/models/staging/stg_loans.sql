WITH source AS (
    SELECT * FROM {{ source('finstream_raw', 'RAW_LOANS') }}
),

cleaned AS (
    SELECT
        loan_id,
        user_id,
        product_code,
        status,
        
        -- Financials
        TRY_CAST(principal_amount AS DECIMAL(18, 2)) AS loan_amount,
        TRY_CAST(interest_rate AS DECIMAL(10, 4)) AS interest_rate,
        TRY_CAST(current_balance AS DECIMAL(18, 2)) AS current_balance,
        
        -- Dates
        TRY_TO_DATE(start_date) AS start_date,
        TRY_TO_DATE(maturity_date) AS maturity_date
    FROM source
)

SELECT * FROM cleaned