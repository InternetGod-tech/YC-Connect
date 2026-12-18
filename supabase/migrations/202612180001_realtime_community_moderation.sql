-- Live community feed and a small, private moderation workspace.
-- Safe to apply more than once to a project with the original Care Connect schema.

create table if not exists public.staff_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('moderator', 'admin')),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

alter table public.staff_roles enable row level security;
revoke all on public.staff_roles from anon, authenticated;
grant select on public.staff_roles to authenticated;

drop policy if exists "staff can read own role" on public.staff_roles;
create policy "staff can read own role"
  on public.staff_roles for select to authenticated
  using (user_id = (select auth.uid()));

create or replace function public.has_care_connect_role(required_role text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.staff_roles r
    where r.user_id = (select auth.uid()) and r.role = required_role
  );
$$;
revoke all on function public.has_care_connect_role(text) from public, anon;
grant execute on function public.has_care_connect_role(text) to authenticated;

-- Limit profile edits to the one public-facing profile field.
revoke update on public.profiles from authenticated;
grant update (display_name) on public.profiles to authenticated;

-- Members may not change post content or publish their own submissions.
revoke update on public.community_posts from authenticated;
grant update (status) on public.community_posts to authenticated;

drop policy if exists "moderators read all posts" on public.community_posts;
create policy "moderators read all posts"
  on public.community_posts for select to authenticated
  using (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

drop policy if exists "moderators publish or remove posts" on public.community_posts;
create policy "moderators publish or remove posts"
  on public.community_posts for update to authenticated
  using (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  )
  with check (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

drop policy if exists "moderators read all reports" on public.post_reports;
create policy "moderators read all reports"
  on public.post_reports for select to authenticated
  using (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

-- Publish changes through Supabase Realtime. Subscribers still need SELECT
-- permission and a row visible under RLS; only signed-in members can read posts.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'community_posts'
  ) then
    alter publication supabase_realtime add table public.community_posts;
  end if;
end;
$$;
