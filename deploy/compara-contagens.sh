#!/usr/bin/env bash
# Confere se o banco restaurado tem as mesmas tabelas e o mesmo número de linhas da origem.
#   deploy/compara-contagens.sh origem-antes.txt origem-depois.txt restaurado.txt
# A origem é contada antes e depois do pg_dump: se alguém gravou algo durante o dump (um login, por exemplo),
# a contagem restaurada precisa ficar entre as duas. Fora disso, ou com tabela faltando, o backup falha.
set -euo pipefail
[ $# -eq 3 ] || { echo "uso: deploy/compara-contagens.sh <antes> <depois> <restaurado>" >&2; exit 2; }
# Cada linha recebe a origem (A = antes, D = depois, R = restaurado): não depende do nome dos arquivos.
{ sed 's/^/A /' "$1"; sed 's/^/D /' "$2"; sed 's/^/R /' "$3"; } | awk '
  $1 == "A" { before[$2] = $3; n++; next }
  $1 == "D" { after[$2] = $3; next }
  $1 == "R" { restored[$2] = $3 }
  END {
    bad = 0
    printf "%-24s %10s %10s %12s\n", "tabela", "origem", "(depois)", "restaurado"
    for (t in before) {
      if (!(t in after)) { printf "%-24s %10d %10s %12s %s\n", t, before[t], "-", (t in restored) ? restored[t] : "-", "SUMIU DURANTE O DUMP"; bad++; continue }
      lo = before[t] < after[t] ? before[t] : after[t]
      hi = before[t] < after[t] ? after[t] : before[t]
      ok = (t in restored) && restored[t] >= lo && restored[t] <= hi
      printf "%-24s %10d %10d %12s %s\n", t, before[t], after[t], (t in restored) ? restored[t] : "-", ok ? "ok" : "DIVERGENTE"
      if (!ok) bad++
    }
    for (t in restored) if (!(t in before)) { printf "%-24s %10s %10s %12d %s\n", t, "-", "-", restored[t], "SÓ NO RESTAURADO"; bad++ }
    if (n == 0) { print "Nenhuma tabela na origem."; bad++ }
    if (bad) { printf "::error::%d tabela(s) divergentes entre a origem e o banco restaurado.\n", bad; exit 1 }
    print "Restauração conferida: todas as tabelas e contagens batem com a origem."
  }'
