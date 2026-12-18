# Security notes

## Shared website

The website uses Supabase Auth and PostgreSQL row-level security. The browser contains only a publishable key. Profiles, community posts, replies and reports have RLS enabled. New posts and replies are visible to their author while pending and to signed-in members only after a moderator publishes them. Moderator roles are assigned by a project administrator in Supabase SQL Editor; members cannot grant themselves staff access. The moderator panel can publish or remove posts and replies and review reports.

Never put the database password or Supabase service-role key in `site/`, source control, issue comments or a public GitHub secret. Apply checked-in SQL migrations to the Care Connect project only. Keep Supabase credentials out of screenshots and logs.

Community posts are not a place for health records, addresses, phone numbers, school names or safeguarding reports. Private provider conversations, referrals and case workflows are not implemented. Direct messages and file/video uploads are not available. Supabase Free has no automatic backups and can pause on low activity; export important data and monitor project status.

## Downloadable Flutter app

The Flutter app uses local SQLite with a demo role switcher. It has no server authentication or shared database. Do not use it to record real health or safeguarding cases. Its audit records and backups are local files and are not tamper-proof or encrypted by this application.

## Before private support or broader public use

Complete a security review of RLS and account recovery; assign named moderators and response coverage; establish abuse-report and incident-response procedures; agree on age and consent handling with Zimbabwean providers; define deletion, retention and backups; and review privacy/security with local specialists. Do not advertise private provider support until those workflows are implemented and staffed.
