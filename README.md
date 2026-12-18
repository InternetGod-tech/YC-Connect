# Care Connect

Care Connect is a Zimbabwe-focused community for shared interests and a practical route to trusted support. `PROJECT-CORE` is the engineering codename; the project sits under the `MYTHOSPRIME` technology portfolio.

## The live website

The website is hosted on GitHub Pages and uses the Care Connect Supabase project for email accounts, private profiles, moderated community posts and replies, reports and live feed updates. Posts and replies remain private to their author until a moderator publishes them. Moderators use the team review panel; their access is stored in `public.staff_roles` and enforced by PostgreSQL row-level security.

Health facility search links to Zimbabwe’s Ministry of Health and Child Care [official facility finder](https://impilo.mohcc.gov.zw/welcome/find-care). Care Connect does not yet arrange appointments, referrals or private support conversations. The site explains this and does not show invented service listings.

The website’s Supabase publishable key is in `site/config.js`; it is public by design. Keep the database password and service-role key out of this repository. Tables in the exposed `public` schema require row-level security. Apply schema changes from `supabase/migrations/` in order in the Care Connect Supabase SQL Editor. The migrations enable moderator access, reviewed replies and Realtime for the shared community.

To grant the project owner the moderator role after the migration, run this privately in Supabase SQL Editor, changing the email only if the owner account uses a different address:

```sql
insert into public.staff_roles (user_id, role)
select id, 'admin' from auth.users where email = 'novacainemitnick@gmail.com'
on conflict do nothing;
```

Do not commit the account email or this one-time role assignment to a public migration. Add other moderators through the SQL Editor after verifying their account identity.

## The downloadable app

Flutter builds for Android, Windows, Linux, macOS and iOS are published as GitHub Release assets. The downloadable app currently stores its service-request workflow on the device; it does not share accounts, posts, referrals or messages with the website. Only provider-confirmed services appear in the member-facing service list. The local workflow and its seeded records are not a connected provider service.

The Android APK is debug-signed and suitable for installation/testing outside the Play Store. Windows/Linux/macOS and iOS artifacts have the signing and installation limits described on the release page.

## Hosting and data limits

GitHub Pages and Supabase Free can host a small pilot without a credit card. Supabase Free projects can pause after a week of low activity; it does not promise six months of uninterrupted uptime. Supabase also does not include automatic backups on the free tier. Keep the site supervised and do not store health records or abuse disclosures in public community posts.

## Team

- **Thembinkosi Mhindi** — Founder, Team Lead and sole Software and Technical Lead.
- **Takunda Guniwisi** — Mental-health and social-work specialist; psychosocial workflow and safeguarding input.

Project contributors **Praymore Kusena** (arts and communications) and **Rarami Raren Mukuni** (design and presentation) are credited on the [About page](https://internetgod-tech.github.io/YC-Connect/about.html).

## Local development

Install Flutter stable and run:

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

GitHub Actions builds the supported app platforms and deploys the `site/` directory to Pages on pushes to `main`.
