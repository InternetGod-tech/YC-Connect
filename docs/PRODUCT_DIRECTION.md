# Care Connect: product direction

## Product promise

Care Connect is a youth-centred community for sharing interests, meeting people and finding a path to practical support. Its first service area is Zimbabwe. It does not diagnose, triage with AI, or replace a clinician, counsellor, social worker or safeguarding professional.

## Main experiences

1. **Community** — members create accounts, post under a nickname, reply in shared threads, report content and receive live feed updates. Posts and replies stay private to their authors until a moderator approves them.
2. **Health facility search** — the website links to Zimbabwe’s Ministry of Health and Child Care [official facility finder](https://impilo.mohcc.gov.zw/welcome/find-care). Care Connect does not copy unverified facility listings.
3. **Private support** — service questions, case referrals and private support conversations are under development. The site must not suggest that it can make an appointment, contact a provider or respond to an emergency.
4. **Reels** — short, accessible video for skills, creativity and reviewed wellbeing information is planned. Captions and reduced-motion alternatives belong in that feature.

The website uses Supabase Auth, PostgreSQL row-level security, a human moderation queue and live updates. The Flutter downloads still use a local SQLite workflow; they do not yet share website accounts, posts or referrals. Their member-facing directory shows provider-confirmed entries only.

## Visual direction

- Use an original, editorial visual language with strong type scale, useful whitespace, real team photography and a distinctive Care Connect plus mark.
- Keep body copy easy to read on phones, with generous text size, contrast and line spacing.
- Use movement to signal live activity. Respect reduced-motion preferences and keep all essential content still readable.
- Use clear rectangular controls and surfaces that remain large enough to tap and read.
- Draw inspiration from [M2 Clinic](https://m2clinic.ru/en), [Serif Health](https://www.serifhealth.com/) and [Roveia Health](https://www.roveia.com/) while keeping Care Connect’s content, colours and community voice original.

## Safety and community rules

- Community content is human-reviewed before publication; reports are visible to moderators. Assign and supervise moderation before opening accounts widely.
- Keep precise location, school, travel plans, health details and support requests out of public profiles and posts.
- Do not introduce open direct messages with unknown adults. Build private support contact only with participating provider accounts, verified staff, reporting and a local safeguarding process.
- Treat travel accompaniment, guardian status and consent to a health service as separate matters. For under-18s, the receiving provider must guide the case-by-case process; if a parent or caregiver may be unsafe, do not route information to them by default.
- Verify service listings and information with a named local owner before publishing them. Contact the provider before a young person travels.
- Care Connect cannot assess abuse disclosures or dispatch emergency help. Any future disclosures workflow requires trained staff and an approved escalation process.

Zimbabwean legal and safeguarding requirements must be reviewed with a local safeguarding lead and legal adviser before storing real support cases. The Children's Amendment Act No. 8 of 2023 and Medical Services Amendment Act No. 3 of 2026 are relevant to that review.

## Backend and deployment

The website is a static GitHub Pages build connected to the separate Care Connect Supabase project. The backend stores email accounts, private profiles, moderated community posts, reports and moderator roles. Row-level security limits member and staff access. Apply checked-in migrations from `supabase/migrations/` to keep the hosted database in sync with the repository.

The website and database can run on free plans for a small pilot. Supabase may pause a Free project after a week of low activity and the Free plan has no automatic backups. This is not a six-month uptime guarantee. Keep the community supervised and do not store real health records or abuse disclosures in public posts.

## Decisions still needed before private support is enabled

- Which age range can create accounts, and how are age-appropriate experiences enforced?
- Who moderates posts and reports, and how quickly can harmful content be reviewed?
- Which providers take part in service questions and referrals, and how are their accounts verified?
- Who owns safeguarding escalation and consent guidance in Zimbabwe?
- What retention, access logging, backup, deletion and incident-response rules apply to private support messages?

## Reference material

- [Zimbabwe Children's Amendment Act No. 8 of 2023](https://zimlii.org/akn/zw/act/2023/8/eng%402023-07-19/source.pdf)
- [Zimbabwe Medical Services Amendment Act No. 3 of 2026](https://zimlii.org/akn/zw/act/2026/3/eng%402026-07-07)
- [WHO: Responding to child maltreatment, clinical handbook](https://www.who.int/publications/i/item/9789240048737)
