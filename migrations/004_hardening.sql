-- Scorpion Map migration 004: security hardening. Run once in Supabase → SQL Editor.

-- 1. Trigger: fixed search_path and a per-user lock so parallel requests can't bypass the 5-home limit
create or replace function public.reports_before_write()
returns trigger language plpgsql
set search_path = ''
as $$
begin
  new.lat := round(new.lat::numeric, 2)::double precision;
  new.lng := round(new.lng::numeric, 2)::double precision;
  if new.lived_until is not null and new.lived_until > extract(year from now())::int then
    raise exception 'Year cannot be in the future';
  end if;
  if tg_op = 'INSERT' then
    new.user_id := auth.uid();
    if new.user_id is null then
      raise exception 'Not signed in';
    end if;
    perform pg_advisory_xact_lock(hashtext(new.user_id::text));
    if (select count(*) from public.reports where user_id = new.user_id) >= 5 then
      raise exception 'Limit of 5 homes reached';
    end if;
    if exists (select 1 from public.reports where user_id = new.user_id and created_at > now() - interval '10 seconds') then
      raise exception 'Too many updates, try again shortly';
    end if;
    new.created_at := now();
  else
    new.user_id := old.user_id;
    new.created_at := old.created_at;
    if old.updated_at > now() - interval '10 seconds' then
      raise exception 'Too many updates, try again shortly';
    end if;
  end if;
  new.updated_at := now();
  return new;
end $$;

-- 2. Public view: show only the date, not the exact time a report was saved
drop view if exists public.public_reports;
create view public.public_reports as
  select lat, lng, status, (updated_at at time zone 'UTC')::date as updated_at, lived_until
  from public.reports;
grant select on public.public_reports to anon, authenticated;

-- 3. Nobody but the owner (through the rules above) can touch the table
revoke all on public.reports from anon;
revoke truncate, references, trigger on public.reports from authenticated;
