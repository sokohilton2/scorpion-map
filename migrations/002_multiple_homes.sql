-- Scorpion Map migration 002: up to 5 homes per person (current + past homes)
-- Run once in Supabase → SQL Editor on a project created with the original schema.sql.

-- 1. Each report gets its own id; a person can have several reports
alter table public.reports drop constraint if exists reports_pkey;
alter table public.reports alter column user_id set not null;
alter table public.reports add column if not exists id uuid not null default gen_random_uuid();
alter table public.reports add primary key (id);

-- 2. Past homes: null = lives there now, a year = lived there until that year
alter table public.reports add column if not exists lived_until smallint
  check (lived_until is null or lived_until between 1950 and 2100);

-- 3. One report per person per ~1 km cell, and only one "current" home per person
create unique index if not exists reports_user_cell on public.reports (user_id, lat, lng);
create unique index if not exists reports_user_current on public.reports (user_id) where lived_until is null;

-- 4. Rules: rounding, owner from session, max 5 homes, throttling, valid years
create or replace function public.reports_before_write()
returns trigger language plpgsql as $$
begin
  new.lat := round(new.lat::numeric, 2)::double precision;
  new.lng := round(new.lng::numeric, 2)::double precision;
  if new.lived_until is not null and new.lived_until > extract(year from now())::int then
    raise exception 'Year cannot be in the future';
  end if;
  if tg_op = 'INSERT' then
    new.user_id := auth.uid();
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

-- 5. Public map data now includes whether it's a current or past home
create or replace view public.public_reports as
  select lat, lng, status, updated_at, lived_until from public.reports;

grant select on public.public_reports to anon, authenticated;
