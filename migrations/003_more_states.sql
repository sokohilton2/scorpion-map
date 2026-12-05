-- Scorpion Map migration 003: expand from Arizona + New Mexico to 15 states
-- (AZ, NV, TX, NM, CA, FL, UT, OK, GA, AL, SC, AR, CO, KS, MO). Run once in Supabase → SQL Editor.
alter table public.reports drop constraint if exists in_az_nm;
alter table public.reports drop constraint if exists in_service_area;
alter table public.reports add constraint in_service_area
  check (lat between 24.3 and 42.1 and lng between -124.6 and -78.4);
