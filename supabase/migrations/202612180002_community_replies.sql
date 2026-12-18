-- Moderated replies make community posts into live, shared conversations.
-- Direct messages are deliberately not part of this migration.

create table if not exists public.community_comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.community_posts(id) on delete cascade,
  author_id uuid not null references auth.users(id) on delete cascade,
  author_alias text not null,
  body text not null check (char_length(body) between 2 and 500),
  status text not null default 'pending' check (status in ('pending', 'published', 'removed')),
  created_at timestamptz not null default now()
);
create index if not exists community_comments_thread_idx
  on public.community_comments(post_id, status, created_at);
create index if not exists community_comments_author_idx
  on public.community_comments(author_id, created_at desc);

create table if not exists public.community_comment_reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  comment_id uuid not null references public.community_comments(id) on delete cascade,
  reason text not null check (reason in ('unsafe', 'bullying', 'spam', 'personal_information', 'other')),
  created_at timestamptz not null default now(),
  unique (reporter_id, comment_id)
);

alter table public.community_comments enable row level security;
alter table public.community_comment_reports enable row level security;
revoke all on public.community_comments, public.community_comment_reports from anon, authenticated;
grant select, insert, delete on public.community_comments to authenticated;
grant update (status) on public.community_comments to authenticated;
grant select, insert on public.community_comment_reports to authenticated;

drop policy if exists "members read published and own comments" on public.community_comments;
create policy "members read published and own comments"
  on public.community_comments for select to authenticated
  using (
    author_id = (select auth.uid())
    or exists (
      select 1 from public.community_posts p
      where p.id = post_id and p.status = 'published'
    )
    or (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

drop policy if exists "members submit own pending comments" on public.community_comments;
create policy "members submit own pending comments"
  on public.community_comments for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and status = 'pending'
    and exists (
      select 1 from public.community_posts p
      where p.id = post_id and p.status = 'published'
    )
  );

drop policy if exists "members delete own comments" on public.community_comments;
create policy "members delete own comments"
  on public.community_comments for delete to authenticated
  using (author_id = (select auth.uid()));

drop policy if exists "moderators update comment status" on public.community_comments;
create policy "moderators update comment status"
  on public.community_comments for update to authenticated
  using (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  )
  with check (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

drop policy if exists "members read own comment reports" on public.community_comment_reports;
create policy "members read own comment reports"
  on public.community_comment_reports for select to authenticated
  using (reporter_id = (select auth.uid()));

drop policy if exists "members report published comments" on public.community_comment_reports;
create policy "members report published comments"
  on public.community_comment_reports for insert to authenticated
  with check (
    reporter_id = (select auth.uid())
    and exists (
      select 1 from public.community_comments c
      where c.id = comment_id and c.status = 'published'
    )
  );

drop policy if exists "moderators read all comment reports" on public.community_comment_reports;
create policy "moderators read all comment reports"
  on public.community_comment_reports for select to authenticated
  using (
    (select public.has_care_connect_role('moderator'))
    or (select public.has_care_connect_role('admin'))
  );

create or replace function public.set_care_connect_comment_alias()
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
revoke all on function public.set_care_connect_comment_alias() from public, anon, authenticated;
drop trigger if exists care_connect_comment_alias_before_insert on public.community_comments;
create trigger care_connect_comment_alias_before_insert
  before insert or update of author_id, author_alias on public.community_comments
  for each row execute function public.set_care_connect_comment_alias();

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'community_comments'
  ) then
    alter publication supabase_realtime add table public.community_comments;
  end if;
end;
$$;
