WITH source AS (
    SELECT * FROM {{ source('finstream_raw', 'RAW_TRANSACTIONS') }}
),

cleaned AS (
    SELECT
        -- IDs
        txn_id,
        account_id,

        --Details
        type_code AS txn_type,
        status,

        CASE WHEN is_credit = 'True' THEN TRUE ELSE FALSE END AS is_credit,
        TRY_CAST(amount AS DECIMAL(18,2)) AS amount,

        TRY_TO_TIMESTAMP(txn_date) AS txn_date,
        TRY_TO_TIMESTAMP(created_at) AS created_at

    FROM source
)

SELECT * FROM cleaned