package com.unitbean.test_procedure.schedule;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

@Component
@ConditionalOnProperty(
    name = "app.deduplication.scheduler.enabled",
    havingValue = "true",
    matchIfMissing = true)
public class NetworkElementDeduplicationScheduler {

  private static final Logger log = LoggerFactory.getLogger(NetworkElementDeduplicationScheduler.class);

  private static final String CALL_PROCEDURE =
      "CALL sp_deduplicate_network_elements_and_log_stats()";

  private final JdbcTemplate jdbcTemplate;

  public NetworkElementDeduplicationScheduler(JdbcTemplate jdbcTemplate) {
    this.jdbcTemplate = jdbcTemplate;
  }

  @Scheduled(cron = "0 0/1 * * * *")
  public void runDeduplication() {
    log.debug("Running scheduled deduplication");
    jdbcTemplate.execute(CALL_PROCEDURE);
    log.info("Scheduled deduplication procedure finished");
  }
}
