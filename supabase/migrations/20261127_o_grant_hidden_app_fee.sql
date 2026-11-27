-- Year 1: the grant section is hidden from students (all code and data are kept).
-- Application fee: structure only; it stays switched off until a payment provider is connected.

-- 1. Grant visibility ---------------------------------------------------------------
alter table public.grant_settings add column if not exists visible boolean not null default true;
update public.grant_settings set visible = false, accepting = false, updated_at = now() where id;

-- 2. Application fee settings (single row) ------------------------------------------
create table if not exists public.app_fee_settings (
  id         boolean primary key default true check (id),
  enabled    boolean not null default false,
  fee        integer not null default 25000 check (fee >= 0),   -- so'm per application
  provider   text,                                                -- set when a payment provider is connected
  updated_at timestamptz not null default now(),
  -- the fee cannot be switched on without a connected provider
  constraint app_fee_needs_provider check (not enabled or provider is not null)
);
insert into public.app_fee_settings (id) values (true) on conflict do nothing;
alter table public.app_fee_settings enable row level security;
drop policy if exists "app_fee_settings_read" on public.app_fee_settings;
create policy "app_fee_settings_read" on public.app_fee_settings for select using (true);
drop policy if exists "app_fee_settings_master" on public.app_fee_settings;
create policy "app_fee_settings_master" on public.app_fee_settings
  for all to authenticated using ((select public.is_master())) with check ((select public.is_master()));

-- 3. Per-application fee records -----------------------------------------------------
create table if not exists public.application_fees (
  application_id uuid primary key references public.applications(id) on delete cascade,
  amount         integer not null check (amount >= 0),
  status         text not null default 'pending' check (status in ('pending', 'paid', 'waived', 'refunded')),
  provider       text,
  provider_ref   text,
  paid_at        timestamptz,
  created_at     timestamptz not null default now()
);
alter table public.application_fees enable row level security;
drop policy if exists "application_fees_own" on public.application_fees;
create policy "application_fees_own" on public.application_fees for select to authenticated
  using (exists (select 1 from public.applications a where a.id = application_id and a.student_id = (select auth.uid())));
drop policy if exists "application_fees_master" on public.application_fees;
create policy "application_fees_master" on public.application_fees
  for all to authenticated using ((select public.is_master())) with check ((select public.is_master()));
