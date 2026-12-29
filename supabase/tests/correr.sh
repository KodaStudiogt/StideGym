#!/bin/bash
# Aplica todas las migraciones desde cero en una base desechable y corre las pruebas.
# Necesita un Postgres 15 o posterior LOCAL y de usar y tirar, con un rol superusuario. Borra y vuelve a crear la base «prueba».
# La conexión sale de las variables de libpq, por ejemplo:
#   PGHOST=localhost PGUSER=postgres PGPASSWORD=postgres supabase/tests/correr.sh
set -euo pipefail
cd "$(dirname "$0")/../.."
case "${PGHOST:-}" in
  ''|localhost|127.0.0.1|/*) ;;
  *) echo "Error: PGHOST=$PGHOST no es local; estas pruebas borran datos." >&2; exit 1 ;;
esac
export PGOPTIONS='-c client_min_messages=warning'
P=(psql -X -q -v ON_ERROR_STOP=1)
"${P[@]}" -d postgres -c 'drop database if exists prueba' -c 'create database prueba'
"${P[@]}" -d prueba -f supabase/tests/00_stub_supabase.sql
for f in supabase/migrations/*.sql; do "${P[@]}" -d prueba -f "$f"; done
"${P[@]}" -d prueba -o /dev/null -f supabase/tests/10_pruebas.sql
echo 'TODAS LAS PRUEBAS PASARON'
