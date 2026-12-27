-- yonetici.sql kurulduktan sonra Supabase SQL Editor'de calistirin
create table if not exists chat_log(
  id bigint generated always as identity primary key,
  sender uuid not null default auth.uid(),
  at timestamptz not null default now(),
  data jsonb not null check (pg_column_size(data) < 20000));
alter table chat_log enable row level security;
revoke all on chat_log from anon, authenticated;

create or replace function log_message(d jsonb) returns void
language plpgsql security definer set search_path=public as $$
begin
  if auth.uid() is null or exists(select 1 from banned where id=auth.uid()) then raise exception 'yetkisiz'; end if;
  insert into chat_log(data) values(d);
end $$;

create or replace function admin_all_messages() returns setof chat_log
language plpgsql security definer set search_path=public as $$
begin
  if not is_admin() then raise exception 'yetkisiz'; end if;
  return query select * from chat_log order by at desc limit 500;
end $$;

revoke execute on function log_message(jsonb), admin_all_messages() from public, anon;
grant execute on function log_message(jsonb), admin_all_messages() to authenticated;
