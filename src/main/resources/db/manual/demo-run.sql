-- Ручная проверка после миграций Liquibase (psql или IDE)

CALL sp_deduplicate_network_elements_and_log_stats();

SELECT * FROM network_element_records
ORDER BY filial, region, region_number, network_element_code;

SELECT * FROM daily_ingest_statistics ORDER BY stat_date;
