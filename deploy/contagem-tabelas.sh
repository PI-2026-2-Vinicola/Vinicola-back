#!/usr/bin/env bash
# Conta as linhas de cada tabela do schema public: "tabela linhas", uma por linha, em ordem alfabética.
#   deploy/contagem-tabelas.sh "<URL do PostgreSQL>"
# Usado pelo backup para comparar o banco de origem com o banco restaurado a partir do dump.
set -euo pipefail
[ $# -eq 1 ] || { echo "uso: deploy/contagem-tabelas.sh <URL do PostgreSQL>" >&2; exit 2; }
psql "$1" --no-psqlrc -v ON_ERROR_STOP=1 -At -F' ' <<'SQL'
SELECT format('SELECT %L, count(*) FROM public.%I', table_name, table_name)
  FROM information_schema.tables
 WHERE table_schema = 'public' AND table_type = 'BASE TABLE'
 ORDER BY table_name
\gexec
SQL
