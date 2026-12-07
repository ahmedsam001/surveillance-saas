# Database — shared local DB (SQLite / SQLCipher)
One database per site, on-premise, encrypted at rest with SQLCipher.
`schema.sql` is the contract every service codes against; `seed.sql`
registers the four v1 models and their audited datasets.
Authored by Data Engineering; changes need team review (see CONTRIBUTING.md).

Quick start:
    sqlite3 surveillance.db < schema.sql
    sqlite3 surveillance.db < seed.sql
