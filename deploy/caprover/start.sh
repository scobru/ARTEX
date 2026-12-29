#!/bin/sh
# Starts the bundled PostgreSQL, then hands over to ARTEX's own supervisor.
set -eu

P=/persist
PGBIN=/usr/lib/postgresql/16/bin
as_pg() { setpriv --reuid=postgres --regid=postgres --init-groups "$@"; }

mountpoint -q "$P" || echo "[caprover] WARNING: $P is not a persistent directory, ALL DATA IS LOST on the next deploy" >&2

mkdir -p "$P/data" "$P/keys" "$P/pg"
chmod 711 "$P"
chmod 700 "$P/keys"
chown postgres:postgres "$P/pg"

# Generated once. Root-only, so agent processes cannot read it.
[ -s "$P/pg.pass" ] || (umask 077; od -An -N32 -tx1 /dev/urandom | tr -d ' \n' > "$P/pg.pass")

if [ ! -s "$P/pg/PG_VERSION" ]; then
	install -m 600 -o postgres "$P/pg.pass" /tmp/pg.pass
	as_pg "$PGBIN/initdb" -D "$P/pg" -U artex --auth=scram-sha-256 --pwfile=/tmp/pg.pass
	rm -f /tmp/pg.pass
fi

# A killed container leaves the pid file behind; nothing else can be using this cluster.
rm -f "$P/pg/postmaster.pid"
as_pg "$PGBIN/pg_ctl" -D "$P/pg" -w -o "-c listen_addresses=127.0.0.1 -c unix_socket_directories=" start

export ARTEX_PG_HOST=127.0.0.1 ARTEX_PG_PORT=5432 ARTEX_PG_USER=artex \
	ARTEX_PG_DBNAME=postgres ARTEX_PG_SSLMODE=disable
ARTEX_PG_PASSWORD=$(cat "$P/pg.pass")
export ARTEX_PG_PASSWORD

/app/start.sh "$@" &
app=$!
trap 'kill -TERM "$app" 2>/dev/null || true' INT TERM
code=0
wait "$app" || code=$?
# A signal interrupts wait; wait again for the real exit.
if kill -0 "$app" 2>/dev/null; then
	code=0
	wait "$app" || code=$?
fi
as_pg "$PGBIN/pg_ctl" -D "$P/pg" -m fast stop
exit "$code"
