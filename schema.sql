-- Scorpion Map — full schema for a NEW Supabase project. Run once in SQL Editor.
-- (Projects created with the first version: run the files in migrations/ in order instead.)

create table if not exists public.reports (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  lat         double precision not null,
  lng         double precision not null,
  status      text not null check (status in ('regular', 'occasional', 'none')),
  lived_until smallint check (lived_until is null or lived_until between 1950 and 2100), -- null = lives there now
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  constraint in_service_area check (lat between 24.3 and 42.1 and lng between -124.6 and -78.4) -- 15 states; exact shapes checked in the browser
);

-- One report per person per ~0.4 mi cell; one "current" home per person
create unique index if not exists reports_user_cell on public.reports (user_id, lat, lng);
create unique index if not exists reports_user_current on public.reports (user_id) where lived_until is null;

-- Rounding (~0.4 mi grid), owner from session, max 5 homes, throttling, valid years
create or replace function public.reports_before_write()
returns trigger language plpgsql
set search_path = ''
as $$
begin
  new.lat := round(round(new.lat::numeric / 0.006) * 0.006, 3)::double precision;
  new.lng := round(round(new.lng::numeric / 0.006) * 0.006, 3)::double precision;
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

drop trigger if exists reports_before_write on public.reports;
create trigger reports_before_write
  before insert or update on public.reports
  for each row execute function public.reports_before_write();

-- Row Level Security: each person sees and edits only their own rows
alter table public.reports enable row level security;

create policy "read own"   on public.reports for select to authenticated using (user_id = auth.uid());
create policy "insert own" on public.reports for insert to authenticated with check (user_id = auth.uid());
create policy "update own" on public.reports for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "delete own" on public.reports for delete to authenticated using (user_id = auth.uid());

-- Explicit grants (works whether or not "Grant API access to new tables automatically" is on)
revoke all on public.reports from anon;
grant select, insert, update, delete on public.reports to authenticated;
revoke truncate, references, trigger on public.reports from authenticated;

-- Public map data without user ids or emails
create or replace view public.public_reports as
  select lat, lng, status, (updated_at at time zone 'UTC')::date as updated_at, lived_until
  from public.reports;

grant select on public.public_reports to anon, authenticated;
