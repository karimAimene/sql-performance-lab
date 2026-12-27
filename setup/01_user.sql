-- Run as SYSDBA in the pluggable database. Recreates the lab user from zero.
whenever sqlerror exit failure
begin
  execute immediate 'drop user sqllab cascade';
exception
  when others then
    if sqlcode != -1918 then raise; end if; -- the user does not exist yet
end;
/
create user sqllab identified by "LabOnly_1" default tablespace users quota unlimited on users;
grant create session, create table to sqllab;
-- needed to count the blocks each query reads
grant select on v_$mystat to sqllab;
grant select on v_$statname to sqllab;
