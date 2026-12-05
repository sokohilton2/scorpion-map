-- Scorpion Map migration 005: round pins to a finer grid (0.006 degrees, about 0.4 mi). Run once in Supabase → SQL Editor.
-- Existing reports keep their old rounding; new and edited reports use the new grid.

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
