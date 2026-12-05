-- Scorpion Map — run once in Supabase → SQL Editor

create table if not exists public.reports (
  user_id    uuid primary key default auth.uid() references auth.users(id) on delete cascade, -- one report per account
  lat        double precision not null,
  lng        double precision not null,
  status     text not null check (status in ('regular', 'occasional', 'none')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint in_az_nm check (lat between 31.3 and 37.0 and lng between -114.85 and -103.0)
);

-- Privacy + anti-abuse: round to ~1 km, owner comes from the session, throttle edits
create or replace function public.reports_before_write()
returns trigger language plpgsql as $$
begin
  new.lat := round(new.lat::numeric, 2)::double precision;
  new.lng := round(new.lng::numeric, 2)::double precision;
  if tg_op = 'INSERT' then
    new.user_id := auth.uid();
    new.created_at := now();
  else
    new.user_id := old.user_id;
    new.created_at := old.created_at;
    if old.updated_at > now() - interval '30 seconds' then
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

-- Row Level Security: each person sees and edits only their own row
alter table public.reports enable row level security;

create policy "read own"   on public.reports for select to authenticated using (user_id = auth.uid());
create policy "insert own" on public.reports for insert to authenticated with check (user_id = auth.uid());
create policy "update own" on public.reports for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "delete own" on public.reports for delete to authenticated using (user_id = auth.uid());

-- Explicit grants (works whether or not "Grant API access to new tables automatically" is on)
revoke all on public.reports from anon;
grant select, insert, update, delete on public.reports to authenticated;

-- Public map data without user ids or emails
create or replace view public.public_reports as
  select lat, lng, status, updated_at from public.reports;

grant select on public.public_reports to anon, authenticated;
