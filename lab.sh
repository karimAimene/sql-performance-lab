#!/usr/bin/env bash
# Usage: ./lab.sh setup          create the lab user and its data
#        ./lab.sh compare        measure every case, before and after
#        ./lab.sh plan CASE      show both execution plans, e.g. ./lab.sh plan 1
set -euo pipefail
cd "$(dirname "$0")"
container=${ORACLE_CONTAINER:-sql-lab}
pdb=${ORACLE_PDB:-FREEPDB1}

as_sys() { docker exec -i -e ORACLE_PDB_SID="$pdb" "$container" sqlplus -s -L / as sysdba; }
as_lab() { docker exec -i "$container" sqlplus -s -L "sqllab/LabOnly_1@//localhost/$pdb"; }

case ${1:-} in
setup)
  as_sys < setup/01_user.sql
  as_lab < setup/02_data.sql
  ;;

compare)
  status=0
  printf '%-28s %8s %15s %15s %9s\n' case rows "blocks before" "blocks after" change
  for dir in cases/*/; do
    before=$(<"$dir/before.sql") after=$(<"$dir/after.sql")
    # Each query runs once to warm the cache, then once to be measured.
    line=$(as_lab <<SQL
whenever sqlerror exit failure
set serveroutput on feedback off
declare
  before_sql varchar2(4000) := q'~$before~';
  after_sql  varchar2(4000) := q'~$after~';
  different  number;
  b number; a number; n number;
  function blocks_read return number is
    v number;
  begin
    select s.value into v from v\$mystat s join v\$statname n on n.statistic# = s.statistic#
    where n.name = 'session logical reads';
    return v;
  end;
  procedure run(sql_text varchar2, row_count out number, blocks out number) is
    c integer; ignored integer; start_at number;
  begin
    for pass in 1 .. 2 loop
      c := dbms_sql.open_cursor;
      row_count := 0;
      start_at := blocks_read;
      dbms_sql.parse(c, sql_text, dbms_sql.native);
      ignored := dbms_sql.execute(c);
      while dbms_sql.fetch_rows(c) > 0 loop row_count := row_count + 1; end loop;
      blocks := blocks_read - start_at;
      dbms_sql.close_cursor(c);
    end loop;
  end;
begin
  -- a faster query is worth nothing if it returns something else
  execute immediate 'select count(*) from ((' || before_sql || ' minus ' || after_sql || ') union all (' ||
                    after_sql || ' minus ' || before_sql || '))' into different;
  run(before_sql, n, b);
  declare m number; begin
    run(after_sql, m, a);
    if m != n then different := different + 1; end if;
  end;
  dbms_output.put_line(n || ' ' || b || ' ' || a || ' ' || different);
end;
/
SQL
)
    read -r rows b a different <<< "$line"
    [[ $different =~ ^[0-9]+$ ]] || { echo "$line" >&2; exit 1; }
    printf '%-28s %8s %15s %15s %8s%%\n' "$(basename "$dir")" "$rows" "$b" "$a" "$(( (a - b) * 100 / b ))"
    if (( different )); then echo "  The two queries do not return the same rows." >&2; status=1; fi
    if (( a >= b )); then echo "  The rewrite is not better." >&2; status=1; fi
  done
  exit $status
  ;;

plan)
  dir=$(compgen -G "cases/${2:?Which case? For example: ./lab.sh plan 1}-*") || { echo "No case $2" >&2; exit 2; }
  for version in before after; do
    echo "--- $version"; cat "$dir/$version.sql"
    { echo "set pagesize 0 linesize 160 feedback off"; echo "explain plan for"; cat "$dir/$version.sql"; echo ";"
      echo "select * from table(dbms_xplan.display(format => 'BASIC +ROWS +COST +PREDICATE'));"; } | as_lab
  done
  ;;

*)
  sed -n '2,4s/^# //p' "$0"; exit 2
  ;;
esac
