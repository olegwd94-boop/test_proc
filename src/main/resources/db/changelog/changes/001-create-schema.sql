CREATE TABLE network_element_records (
    filial               TEXT,
    region               TEXT,
    region_number        SMALLINT
        CHECK (region_number IS NULL OR (region_number BETWEEN 0 AND 999)),
    network_element_code TEXT,
    element_status       TEXT,
    description          TEXT
);

COMMENT ON TABLE network_element_records IS 'Таблица #1: исходная таблица с данными';

CREATE TABLE daily_ingest_statistics (
    stat_date                  DATE PRIMARY KEY,
    raw_rows_snapshot_today    INTEGER NOT NULL DEFAULT 0,
    duplicates_removed_total   INTEGER NOT NULL DEFAULT 0,
    last_run_at                TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE daily_ingest_statistics IS 'Таблица #2: учёт объёма данных и удалённых дублей по дням запуска процедуры';
