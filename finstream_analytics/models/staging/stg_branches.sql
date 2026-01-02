WITH source AS (
    SELECT * FROM {{ source('finstream_raw', 'RAW_BRANCHES') }}
),

cleaned AS (
    SELECT
        branch_id,
        branch_code,
        branch_name,
        region_id,
        city,
        state_province AS state,
        
        -- Handle Boolean
        CASE WHEN is_active = 'True' THEN TRUE ELSE FALSE END AS is_active
    FROM source
)

SELECT * FROM cleaned