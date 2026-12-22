# SQL Server

Run these in SSMS or `sqlcmd`.

[All pages](README.md)

## Look

### Version and edition

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
SELECT @@VERSION;
SELECT SERVERPROPERTY('ProductVersion') AS version, SERVERPROPERTY('Edition') AS edition;
```

### What's running, and what's blocking it

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
SELECT r.session_id, r.blocking_session_id, r.status, r.wait_type, r.total_elapsed_time/1000 AS seconds, t.text
FROM sys.dm_exec_requests r CROSS APPLY sys.dm_exec_sql_text(r.sql_handle) t
WHERE r.session_id <> @@SPID ORDER BY r.total_elapsed_time DESC;
```

> Start with a session that blocks others and isn't blocked itself.

### When was each database last backed up

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
SELECT d.name, d.recovery_model_desc,
  MAX(CASE WHEN b.type = 'D' THEN b.backup_finish_date END) AS last_full,
  MAX(CASE WHEN b.type = 'L' THEN b.backup_finish_date END) AS last_log
FROM sys.databases d LEFT JOIN msdb.dbo.backupset b ON b.database_name = d.name
GROUP BY d.name, d.recovery_model_desc ORDER BY last_full;
```

> A database in FULL recovery with no log backups has a log file that never stops growing.

### File sizes for every database

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
SELECT DB_NAME(database_id) AS db, name, type_desc, size/128 AS size_mb, physical_name
FROM sys.master_files ORDER BY size DESC;
```

### Why won't the log file shrink

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
SELECT name, log_reuse_wait_desc FROM sys.databases;
```

## Back up and restore

### Back up without disturbing the normal backup chain

🟧 **Change** · SQL Server instance · T-SQL

```sql
BACKUP DATABASE [App] TO DISK = N'D:\Backup\App_copy.bak' WITH COPY_ONLY, COMPRESSION, CHECKSUM, STATS = 10;
```

### Check a backup file and see what's in it

🟩 **Read-only check** · SQL Server instance · T-SQL

```sql
RESTORE VERIFYONLY FROM DISK = N'D:\Backup\App_copy.bak' WITH CHECKSUM;
RESTORE FILELISTONLY FROM DISK = N'D:\Backup\App_copy.bak';
```

> Only a real restore proves that a backup works.

### Restore next to the original

🟧 **Change** · SQL Server instance · T-SQL

```sql
RESTORE DATABASE [App_Restore] FROM DISK = N'D:\Backup\App_copy.bak'
WITH MOVE N'App' TO N'D:\Data\App_Restore.mdf',
     MOVE N'App_log' TO N'L:\Log\App_Restore.ldf', RECOVERY, STATS = 10;
```

> The names after `MOVE` come from the `LogicalName` column of `RESTORE FILELISTONLY`.

## Users

### Give a Windows group read access

🟧 **Change** · SQL Server instance · T-SQL

```sql
CREATE LOGIN [CORP\Report Readers] FROM WINDOWS;
USE [App];
CREATE USER [CORP\Report Readers] FOR LOGIN [CORP\Report Readers];
ALTER ROLE db_datareader ADD MEMBER [CORP\Report Readers];
```

### Fix a user that lost its login after a restore

🟧 **Change** · SQL Server instance · T-SQL

```sql
USE [App];
ALTER USER [appuser] WITH LOGIN = [appuser];
```

### End a session

🟧 **Change** · SQL Server instance · T-SQL

```sql
KILL 55;
```

> A long transaction rolls back first, and that can take as long as it had been running.

---

_Status: draft, 2026-12-22. Not run._
