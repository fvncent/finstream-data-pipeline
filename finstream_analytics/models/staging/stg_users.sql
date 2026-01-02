WITH source AS (
    SELECT * FROM {{ source('finstream_raw', 'RAW_USERS')}}
),

cleaned AS (
    SELECT
        -- IDs
        user_id,

        -- PI / Details
        first_name,
        last_name,
        email,
        country_code,
        customer_segment,

        -- Risk & Compliance ( Cast to correct types)
        kyc_status,
        TRY_CAST(credit_score AS INTEGER) AS credit_score,

        -- TImestamps (Cast string to timestamp)
        TRY_TO_TIMESTAMP(created_at) AS created_at,
        TRY_TO_TIMESTAMP(updated_at) AS update_at

    FROM source
)

SELECT * FROM cleaned