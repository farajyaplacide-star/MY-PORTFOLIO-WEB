-- RUSANGANWA PLACIDE portfolio admin setup
-- Run this entire script in Supabase Dashboard > SQL Editor.

create table if not exists public.portfolio_admins (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table if not exists public.portfolio_content (
  id text primary key,
  content jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.portfolio_admins enable row level security;
alter table public.portfolio_content enable row level security;

create or replace function public.is_portfolio_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.portfolio_admins
    where user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_portfolio_admin() from public;
grant execute on function public.is_portfolio_admin() to authenticated;

drop policy if exists "Anyone can read published portfolio content" on public.portfolio_content;
create policy "Anyone can read published portfolio content"
on public.portfolio_content for select
to anon, authenticated
using (id = 'main');

drop policy if exists "Admins can insert portfolio content" on public.portfolio_content;
create policy "Admins can insert portfolio content"
on public.portfolio_content for insert
to authenticated
with check (public.is_portfolio_admin());

drop policy if exists "Admins can update portfolio content" on public.portfolio_content;
create policy "Admins can update portfolio content"
on public.portfolio_content for update
to authenticated
using (public.is_portfolio_admin())
with check (public.is_portfolio_admin());

drop policy if exists "Admins can delete portfolio content" on public.portfolio_content;
create policy "Admins can delete portfolio content"
on public.portfolio_content for delete
to authenticated
using (public.is_portfolio_admin());

grant select on public.portfolio_content to anon, authenticated;
grant insert, update, delete on public.portfolio_content to authenticated;
drop policy if exists "Admins can read their own admin record" on public.portfolio_admins;
create policy "Admins can read their own admin record"
on public.portfolio_admins for select
to authenticated
using (user_id = (select auth.uid()));

grant select on public.portfolio_admins to authenticated;

-- After creating your admin user in Supabase Authentication > Users,
-- replace the UUID below with that user's ID and run this statement:
-- insert into public.portfolio_admins (user_id)
-- values ('PASTE-YOUR-AUTH-USER-UUID-HERE')
-- on conflict (user_id) do nothing;


-- Public display of portfolio gallery items (the gallery table is assumed to exist).
-- If your gallery table is already protected by RLS, this adds a read-only public policy.
alter table public.portfolio_gallery enable row level security;
drop policy if exists "Public can view portfolio gallery" on public.portfolio_gallery;
create policy "Public can view portfolio gallery"
on public.portfolio_gallery for select
to anon, authenticated
using (true);
grant select on public.portfolio_gallery to anon, authenticated;
