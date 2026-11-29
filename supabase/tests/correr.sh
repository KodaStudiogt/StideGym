#!/bin/bash
P="psql -h /var/lib/postgresql/prueba-stidegym -p 54329 -U postgres -q -v ON_ERROR_STOP=1"
$P -c "drop database if exists prueba" -c "create database prueba" >/dev/null
$P -d prueba -f /tmp/claude-0/-home-user/8cc5ef15-5230-5c05-8e7a-3a851defbd2a/scratchpad/pruebas/00_stub_supabase.sql
for f in /home/user/stidegym/supabase/migrations/*.sql; do $P -d prueba -f $f 2>&1 | grep -v NOTICE || true; done
$P -d prueba -f /tmp/claude-0/-home-user/8cc5ef15-5230-5c05-8e7a-3a851defbd2a/scratchpad/pruebas/10_pruebas.sql 2>&1 | grep -E 'ERROR|DETAIL|CONTEXT|LINE|PASARON|DEBÍA|otro error' 
