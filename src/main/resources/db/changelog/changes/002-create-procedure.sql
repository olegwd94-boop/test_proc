CREATE OR REPLACE PROCEDURE sp_deduplicate_network_elements_and_log_stats()
LANGUAGE plpgsql
AS $$
DECLARE
    v_today                DATE := CURRENT_DATE;
    v_raw_today            INTEGER;
    v_removed              INTEGER := 0;
BEGIN
    SELECT COUNT(*)::INTEGER
    INTO v_raw_today
    FROM network_element_records;

    WITH ranked AS (
        SELECT
            ctid,
            ROW_NUMBER() OVER (
                PARTITION BY
                    filial,
                    region,
                    region_number,
                    network_element_code,
                    element_status,
                    description
                ORDER BY ctid
            ) AS rn
        FROM network_element_records
    ),
    to_delete AS (
        SELECT ctid FROM ranked WHERE rn > 1
    )
    DELETE FROM network_element_records r
    USING to_delete d
    WHERE r.ctid = d.ctid;

    GET DIAGNOSTICS v_removed = ROW_COUNT;

    INSERT INTO daily_ingest_statistics (
        stat_date,
        raw_rows_snapshot_today,
        duplicates_removed_total,
        last_run_at
    )
    VALUES (
        v_today,
        v_raw_today,
        v_removed,
        NOW()
    )
    ON CONFLICT (stat_date) DO UPDATE SET
        raw_rows_snapshot_today = GREATEST(
            daily_ingest_statistics.raw_rows_snapshot_today,
            EXCLUDED.raw_rows_snapshot_today
        ),
        duplicates_removed_total = daily_ingest_statistics.duplicates_removed_total + EXCLUDED.duplicates_removed_total,
        last_run_at = NOW();
END;
$$;
