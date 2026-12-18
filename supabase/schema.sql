-- Care Connect's first shared web pilot.
-- Community submissions stay private to the author until a human moderator
-- changes their status to 'published' in Supabase Studio.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 2 and 30),
  created_at timestamptz not null default now()
);

create table if not exists public.community_posts (
  id uuid primary key default gen_random_uuid(),
  author_id uuid not null references auth.users(id) on delete cascade,
  author_alias text not null,
  topic text not null check (topic in ('Creativity', 'Learning', 'Sport', 'Community', 'Wellbeing')),
  body text not null check (char_length(body) between 5 and 500),
  status text not null default 'pending' check (status in ('pending', 'published', 'removed')),
  created_at timestamptz not null default now()
);

create index if not exists community_posts_feed_idx
  on public.community_posts(status, created_at desc);
create index if not exists community_posts_author_idx
  on public.community_posts(author_id, created_at desc);

create table if not exists public.post_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  post_id uuid not null references public.community_posts(id) on delete cascade,
  reason text not null check (reason in ('unsafe', 'bullying', 'spam', 'personal_information', 'other')),
  created_at timestamptz not null default now(),
  unique (reporter_id, post_id)
);

alter table public.profiles enable row level security;
alter table public.community_posts enable row level security;
alter table public.post_reports enable row level security;

revoke all on public.profiles, public.community_posts, public.post_reports from anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, update, delete on public.community_posts to authenticated;
grant select, insert on public.post_reports to authenticated;

drop policy if exists "members read own profile" on public.profiles;
create policy "members read own profile"
  on public.profiles for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "members update own display name" on public.profiles;
create policy "members update own display name"
  on public.profiles for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

drop policy if exists "members read published and own posts" on public.community_posts;
create policy "members read published and own posts"
  on public.community_posts for select to authenticated
  using (status = 'published' or author_id = (select auth.uid()));

drop policy if exists "members submit own pending posts" on public.community_posts;
create policy "members submit own pending posts"
  on public.community_posts for insert to authenticated
  with check (author_id = (select auth.uid()) and status = 'pending');

drop policy if exists "members edit own pending posts" on public.community_posts;
create policy "members edit own pending posts"
  on public.community_posts for update to authenticated
  using (author_id = (select auth.uid()) and status = 'pending')
  with check (author_id = (select auth.uid()) and status = 'pending');

drop policy if exists "members delete own posts" on public.community_posts;
create policy "members delete own posts"
  on public.community_posts for delete to authenticated
  using (author_id = (select auth.uid()));

drop policy if exists "members read own reports" on public.post_reports;
create policy "members read own reports"
  on public.post_reports for select to authenticated
  using (reporter_id = (select auth.uid()));

drop policy if exists "members report visible posts" on public.post_reports;
create policy "members report visible posts"
  on public.post_reports for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and exists (
      select 1 from public.community_posts p
      where p.id = post_id and p.status = 'published'
    )
  );

create or replace function public.create_care_connect_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_name text;
begin
  requested_name := regexp_replace(
    left(trim(coalesce(new.raw_user_meta_data ->> 'display_name', 'Community member')), 30),
    '[[:cntrl:]]', '', 'g'
  );
  if char_length(requested_name) < 2 then
    requested_name := 'Community member';
  end if;
  insert into public.profiles(id, display_name)
  values (new.id, requested_name)
  on conflict (id) do nothing;
  return new;
end;
$$;

revoke all on function public.create_care_connect_profile() from public, anon, authenticated;
drop trigger if exists care_connect_profile_after_signup on auth.users;
create trigger care_connect_profile_after_signup
  after insert on auth.users
  for each row execute function public.create_care_connect_profile();

create or replace function public.set_care_connect_post_alias()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select p.display_name into new.author_alias
  from public.profiles p where p.id = new.author_id;
  if new.author_alias is null then
    raise exception 'Profile is not ready';
  end if;
  return new;
end;
$$;

revoke all on function public.set_care_connect_post_alias() from public, anon, authenticated;
drop trigger if exists care_connect_post_alias_before_insert on public.community_posts;
create trigger care_connect_post_alias_before_insert
  before insert or update of author_id, author_alias on public.community_posts
  for each row execute function public.set_care_connect_post_alias();

-- Realtime moderation access. Existing databases can apply the matching file
-- in migrations/202612180001_realtime_community_moderation.sql.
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
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.staff_roles r
    where r.user_id = (select auth.uid()) and r.role = required_role
  );
$$;
revoke all on function public.has_care_connect_role(text) from public, anon;
grant execute on function public.has_care_connect_role(text) to authenticated;

revoke update on public.profiles from authenticated;
grant update (display_name) on public.profiles to authenticated;
revoke update on public.community_posts from authenticated;
grant update (status) on public.community_posts to authenticated;

drop policy if exists "moderators read all posts" on public.community_posts;
create policy "moderators read all posts"
  on public.community_posts for select to authenticated
  using ((select public.has_care_connect_role('moderator')) or (select public.has_care_connect_role('admin')));
drop policy if exists "moderators publish or remove posts" on public.community_posts;
create policy "moderators publish or remove posts"
  on public.community_posts for update to authenticated
  using ((select public.has_care_connect_role('moderator')) or (select public.has_care_connect_role('admin')))
  with check ((select public.has_care_connect_role('moderator')) or (select public.has_care_connect_role('admin')));
drop policy if exists "moderators read all reports" on public.post_reports;
create policy "moderators read all reports"
  on public.post_reports for select to authenticated
  using ((select public.has_care_connect_role('moderator')) or (select public.has_care_connect_role('admin')));

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'community_posts'
  ) then
    alter publication supabase_realtime add table public.community_posts;
  end if;
end;
$$;

-- Never expose the service_role key. Assign the first administrator manually
-- in SQL Editor after verifying their Supabase account identity.
