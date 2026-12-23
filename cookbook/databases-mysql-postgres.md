# MySQL and PostgreSQL

[All pages](README.md)

## PostgreSQL

### Connect

⬜ **Setup** · Database server · bash

```bash
psql "host=db.example.com dbname=app user=admin sslmode=require"
```

> Inside psql: `\l` databases, `\dt` tables, `\du` roles, `\d name` describe, `\x` wide output, `\q` quit.

### What's running right now

🟩 **Read-only check** · Database server · psql

```sql
SELECT pid, usename, state, now() - query_start AS runtime, left(query, 80) AS query
FROM pg_stat_activity WHERE state <> 'idle' ORDER BY runtime DESC;
```

### Who's blocking whom

🟩 **Read-only check** · Database server · psql

```sql
SELECT pid, pg_blocking_pids(pid) AS blocked_by, left(query, 80) AS query
FROM pg_stat_activity WHERE cardinality(pg_blocking_pids(pid)) > 0;
```

### Cancel a query

🟧 **Change** · Database server · psql

```sql
SELECT pg_cancel_backend(12345);
```

### End the whole session

🟧 **Change** · Database server · psql

```sql
SELECT pg_terminate_backend(12345);
```

> Try cancel first. This drops the connection and rolls back its transaction.

### Biggest tables

🟩 **Read-only check** · Database server · psql

```sql
SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) AS size
FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC LIMIT 10;
```

### Create a read-only user

🟧 **Change** · Database server · psql

```sql
CREATE ROLE report LOGIN;
\password report
GRANT CONNECT ON DATABASE app TO report;
GRANT USAGE ON SCHEMA public TO report;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO report;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO report;
```

> The last line covers future tables, but only those created by the role that runs it.

### Back up one database

🟧 **Change** · Database server · bash

```bash
umask 077
pg_dump -h db.example.com -U admin -Fc -f app.dump app
```

> The file holds everything in the database. `umask 077` makes it readable by you alone.

### Restore into a new database

🟧 **Change** · Database server · bash

```bash
createdb -h db.example.com -U admin app_restore
pg_restore -h db.example.com -U admin -d app_restore --no-owner app.dump
```

> `pg_dump` doesn't include roles. Use `pg_dumpall --roles-only` for those.

## MySQL

### Connect

⬜ **Setup** · Database server · bash

```bash
mysql -h db.example.com -u admin -p --ssl-mode=REQUIRED app
```

### What's running right now

🟩 **Read-only check** · Database server · mysql

```sql
SHOW FULL PROCESSLIST;
```

### Who's blocking whom

🟩 **Read-only check** · Database server · mysql

```sql
SELECT waiting_pid, waiting_query, blocking_pid, blocking_query FROM sys.innodb_lock_waits;
```

### Kill a query

🟧 **Change** · Database server · mysql

```sql
KILL QUERY 12345;
```

### End the whole connection

🟧 **Change** · Database server · mysql

```sql
KILL 12345;
```

### Biggest tables

🟩 **Read-only check** · Database server · mysql

```sql
SELECT table_schema, table_name, ROUND((data_length + index_length)/1024/1024) AS mb
FROM information_schema.tables ORDER BY data_length + index_length DESC LIMIT 10;
```

### Create a read-only user

🟧 **Change** · Database server · mysql

```sql
CREATE USER 'report'@'10.0.%' IDENTIFIED BY RANDOM PASSWORD REQUIRE SSL;
GRANT SELECT ON app.* TO 'report'@'10.0.%';
SHOW GRANTS FOR 'report'@'10.0.%';
```

> MySQL makes the password and shows it once. Needs MySQL 8.0.18 or newer.
> In MySQL the host is part of the user. `'report'@'localhost'` is a different account.

### Back up one database without locking it

🟧 **Change** · Database server · bash

```bash
umask 077
mysqldump -h db.example.com -u admin -p --single-transaction --routines --triggers app > app.sql
```

> `--single-transaction` is only consistent for InnoDB tables.
> The file holds everything in the database. `umask 077` makes it readable by you alone.

### Restore into a new database

🟧 **Change** · Database server · bash

```bash
mysql -h db.example.com -u admin -p -e 'CREATE DATABASE app_restore'
mysql -h db.example.com -u admin -p app_restore < app.sql
```

---

_Status: draft, 2026-12-22. PostgreSQL recipes run on version 16. On MySQL 8.0, only the read-only user recipe was run._
