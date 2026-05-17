# test_procedure

# ответ на первый теоретический вопрос:
REST API
Когда и где: веб-сервисы, мобильные приложения, публичные API, микросервисы. Там, где важны производительность, простота и масштабирование.

Методы:

GET – получить

POST – способен на все (чаще всего на практике использовался для создания новых объектов)

PUT – полностью заменить

PATCH – частично обновить

DELETE – удалить

Типы ответов: статус-коды (2xx, 3xx, 4xx, 5xx) + тело в формате JSON (реже XML).

не хранится сессия(stateless) -> для запроса всегда передаются исчерпывающие данные

SOAP API
Когда и где: банки, госструктуры, корпоративные ERP/CRM, системы с жёсткими требованиями к безопасности и транзакциям. Legacy-системы.

Методы: нет методов HTTP – единый POST с действием внутри XML-конверта.

Типы ответов: всегда XML-конверт с <Response> или <Fault> (детальная ошибка). HTTP-код чаще 200.

может быть stateful(сохранение контекста действий пользователя по sessionID)

Выбор: нужно быстро и просто → REST. Нужны строгие контракты, безопасность и надёжность → SOAP.

# ответ на второй теоретический вопрос:

Индекс в SQL — это объект БД, ускоряющий поиск и сортировку строк в таблице за счет структуры данных (например, B-дерево), ценой замедления операций INSERT/UPDATE/DELETE и дополнительного места на диске.

Типы индексов в Oracle 19:

B-Tree — обычный, самый популярный.

Bitmap — для столбцов с малым количеством уникальных значений (при низкой селективности столбца).

Function-Based — по результату функции (например, UPPER(имя)).

Unique — запрещает повторы значений.

Composite — по нескольким столбцам сразу.

# Демонстрация задачи:

  Дедупликация записей в `network_element_records` (шесть полей, без суррогатного ключа) и обновление дневной статистики в `daily_ingest_statistics` через хранимую процедуру PostgreSQL. Схема, процедура и тестовые данные накатываются **Liquibase** при старте Spring Boot.

## Требования

- **JDK 21**
- **PostgreSQL** (локально)
- База данных **`test_proc`**, пользователь и пароль как в [src/main/resources/application.properties](src/main/resources/application.properties) (по умолчанию: `postgres` / `toor`)

Создание базы (пример):

```bash
createdb -h localhost -U postgres test_proc
```

Если имя БД или учётные данные другие — измените `spring.datasource.*` в `application.properties`.

## Быстрый старт: применить миграции и данные

Из корня репозитория:

```bash
./mvnw spring-boot:run
```

При первом успешном запуске Liquibase выполнит:

1. создание таблиц;
2. создание процедуры `sp_deduplicate_network_elements_and_log_stats`;
3. при контексте **`dev`** (задан в `spring.liquibase.contexts`) — вставку тестовых строк с дублями.

Остановите приложение после успешного старта (Ctrl+C), если дальше проверяете только БД.

## Расписание (Spring `@Scheduled`)

Пока приложение запущено, процедура `sp_deduplicate_network_elements_and_log_stats` вызывается по **cron** из `application.properties`:

- `app.deduplication.scheduler.enabled` — `true` / `false` (выключить планировщик).
- `app.deduplication.scheduler.cron` — выражение в формате Spring (6 полей: секунды, минуты, часы, …). По умолчанию: **каждую минуту** в начале часа (`0 0/1 * * * *`).

Пример: раз в 15 минут — `0 */15 * * * *`.

## Проверка решения вручную

Подключитесь к `test_proc` и выполните сценарий из [src/main/resources/db/manual/demo-run.sql](src/main/resources/db/manual/demo-run.sql):

```bash
psql -h localhost -U postgres -d test_proc -f src/main/resources/db/manual/demo-run.sql
```

Или скопируйте команды из файла в IDE с подключением к той же БД.

### Ожидаемый результат (после одного `CALL` на свежих тестовых данных)

- В **`network_element_records`** остаётся **8** строк (уникальные комбинации шести полей; было **13** вставленных строк с дублями).
- В **`daily_ingest_statistics`** за текущую дату:
  - **`raw_rows_snapshot_today`** = **13** (число строк до удаления в этом запуске);
  - **`duplicates_removed_total`** = **5**;
  - **`last_run_at`** обновлён.

Повторный `CALL` в тот же календарный день на уже очищенной таблице: удалённых дублей **0**, счётчик удалений в статистике **суммируется** с предыдущими запусками за день.

## Без тестовых данных из миграций

Удалите или очистите `spring.liquibase.contexts=dev` в `application.properties`, пересоздайте схему (новая БД или ручной сброс объектов и таблицы `databasechangelog`), снова запустите приложение — накатятся только схема и процедура. Данные вставьте сами и снова вызовите `CALL sp_deduplicate_network_elements_and_log_stats();`.

p.s. через консоль в idea вызывал несколько раз [скрипт](src/main/resources/db/changelog/changes/003-sample-data.sql) для дополнительного заполнения бд в целях тестирования
## Полезные пути

| Что | Где |
|-----|-----|
| Changelog Liquibase | [src/main/resources/db/changelog/db.changelog-master.yaml](src/main/resources/db/changelog/db.changelog-master.yaml) |
| Ручной прогон процедуры | [src/main/resources/db/manual/demo-run.sql](src/main/resources/db/manual/demo-run.sql) |
| Планировщик `@Scheduled` | [src/main/java/com/unitbean/test_procedure/schedule/NetworkElementDeduplicationScheduler.java](src/main/java/com/unitbean/test_procedure/schedule/NetworkElementDeduplicationScheduler.java) |
| Настройки БД и контекст `dev` | [src/main/resources/application.properties](src/main/resources/application.properties) |
