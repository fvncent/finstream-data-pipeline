{% snapshot users_snapshot %}

{{
    config(
      target_database='FINSTREAM_DB',
      target_schema='SNAPSHOTS',
      unique_key='user_id',

      strategy='timestamp',
      updated_at='updated_at'
    )
}}

SELECT * -- 1. Fix the Data Type (Text -> Timestamp)
    REPLACE ( TRY_TO_TIMESTAMP(updated_at) AS updated_at )
FROM {{ source('finstream_raw', 'RAW_USERS') }}

-- 2. Deduplicate (Keep only the most recent version of each user)
QUALIFY ROW_NUMBER() OVER (
    PARTITION BY user_id 
    ORDER BY TRY_TO_TIMESTAMP(updated_at) DESC
) = 1

{% endsnapshot %}