# Symfony Messenger on PostgreSQL: LISTEN/NOTIFY is on by default, and --sleep still sets your latency

Companion repository for the article by [Michał Woliński](https://wolinski.com):
**https://wolinski.com/blog/symfony-messenger-postgresql-listen-notify.html**

A Symfony 8.2 application with one message, one handler and one console command, a Docker Compose file with PostgreSQL 19,
the scripts that ran the measurements, and the raw runs the article quotes. It measures two things on the Doctrine transport:
how many statements an idle worker sends, and how long a message waits between `dispatch()` and the handler, with
LISTEN/NOTIFY and with plain polling, for several values of `--sleep`.

## Run it

Needs Docker. About 25 minutes for everything, and the scripts can run one at a time.

```bash
./setup.sh      # builds the image, starts PostgreSQL, installs the application, creates the queue table
./run.sh        # dense traffic, a message every 50-400 ms: 4 configurations x 2 repetitions, about 14 minutes
./run3.sh       # sparse traffic, a message every 1.2-3 s: 2 configurations x 2 repetitions, about 8 minutes
./run4.sh       # one LISTEN/NOTIFY worker idle for 150 s, about 3 minutes
python3 summarize.py   # prints the article's tables from runs/
```

The `--sleep=0` rows of the article came from `run.sh` with its list of configurations changed to `"notify 0"`:

```bash
sed 's/for cfg in .*; do/for cfg in "notify 0"; do/' run.sh > run2.sh && ./run2.sh
```

The scripts write to `runs/` and overwrite files of the same name, so copy the committed `runs/` away first if you want to
keep it. `runs/` is the data the article quotes. `.lat` files hold one line per message (number, seconds from just before
`dispatch()` to the start of the handler), `.idle` files hold what `pg_stat_statements` recorded in the idle window (calls
and the first 90 characters of the statement), `.x0` and `.x1` are transaction counters from `pg_stat_database` that the
article does not use. One idle window, `notify-sleep0.1-rep1.idle`, also contains catalog queries that I ran by hand to
inspect the table; they are not the worker's, and none of them names the queue table.

## Versions

| Component | Version |
|---|---|
| Symfony framework-bundle, messenger | 8.2.1 |
| symfony/doctrine-messenger | 8.2.0 |
| Doctrine DBAL, DoctrineBundle | 4.6.0, 3.4.2 |
| PHP | 8.6.0 ZTS (`php:8.6-cli` image) |
| PostgreSQL | 19.0 (`postgres:latest` on 2026-12-12) |
| Docker | 29.10.0 |
| Host | one AMD Ryzen 9 9955HX, 32 threads; worker, sender and database on the same host |

The Dockerfile and `compose.yaml` use moving tags (`php:8.6-cli`, `postgres:latest`); `composer.lock` pins the PHP packages.
If you run this later, the numbers will not be identical, and the versions above are the ones behind `runs/`.

## Claims and the files behind them

| Claim | Where |
|---|---|
| `use_notify` defaults to `true` and is an option of the transport, not of the DSN | `evidence/source-evidence.txt` (`DoctrineTransportFactory`, and the exception the DSN form raises) |
| The sender runs `SELECT pg_notify(table, queue)` in the transaction of the insert; there is no trigger | `evidence/source-evidence.txt` (`executeInsert()`, `## triggers in db` is 0) |
| The idle listener is registered and caps its wait by `--time-limit` and by the earliest delayed message | `evidence/source-evidence.txt` |
| A LISTEN/NOTIFY worker sent no statements in six idle windows of 30 s | `runs/notify-sleep*-rep*.idle` |
| A polling worker sent 31 polls in 30 s at `--sleep=1` and 302 at `--sleep=0.1`, three statements each | `runs/poll-sleep1-rep*.idle`, `runs/poll-sleep0.1-rep*.idle` |
| In 150 s a LISTEN/NOTIFY worker woke twice and sent five statements each time | `runs/notify-long-idle150.idle`, `run4.sh` |
| Dense traffic, `--sleep=1`: median 526 ms with LISTEN/NOTIFY, 505 ms polling; `--sleep=0`: 4.4 ms | `runs/notify-sleep*.lat`, `runs/poll-sleep*.lat`, `python3 summarize.py` |
| Sparse traffic, `--sleep=1`: 5.3 ms with LISTEN/NOTIFY, 432 ms polling | `runs/sparse-*.lat`, `run3.sh` |
| The worker sleeps `--sleep` minus the time its iteration has already used | `evidence/source-evidence.txt` (`Worker.php`, the `$envelopeHandledStart` lines); the latency numbers fit it, the loop is not instrumented |

## What is here

| Path | What |
|---|---|
| `app/` | the Symfony application: `src/Message/Ping.php`, `src/MessageHandler/PingHandler.php`, `src/Command/SendPingsCommand.php`, `config/packages/messenger.yaml` |
| `Dockerfile`, `compose.yaml` | PHP 8.6 with `pdo_pgsql`, PostgreSQL 19 with `pg_stat_statements` |
| `setup.sh`, `run.sh`, `run3.sh`, `run4.sh` | the scripts above |
| `summarize.py` | prints the article's tables from `runs/` |
| `runs/`, `evidence/` | the raw runs, the versions, and the lines of the Symfony source the article quotes |

## Scope

One worker, a handler that does nothing, the `dev` environment, one host, 400 messages per dense row and 80 per sparse row.
Not tested: bursts, several workers on one queue, delayed messages, several transports in one worker, connection loss, a
connection pooler, Symfony before 8.1, MySQL. The article says the same.

## Author

[Michał Woliński](https://wolinski.com), developer. The code is MIT licensed, see `LICENSE`.
