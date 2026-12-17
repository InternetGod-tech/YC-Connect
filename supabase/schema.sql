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

-- Moderation is deliberately manual during this pilot. Review a submission
-- privately in Supabase Studio before publishing it to the authenticated feed:
-- update public.community_posts set status = 'published' where id = '<post uuid>';
-- To hide a post, set status = 'removed'. Never expose the service_role key.
