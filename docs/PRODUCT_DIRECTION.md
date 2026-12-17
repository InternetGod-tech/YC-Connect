# Care Connect: product direction

## Product promise

Care Connect is a youth-centred social community for meeting people, sharing interests, discovering ideas through short videos, and reaching out when someone needs support. Keep the project's original youth health and wellbeing purpose as a core pathway: people can find reviewed guidance, ask participating services questions, request support, and follow a referral. Social connection and practical help belong in the same welcoming product. The app does not diagnose, triage with AI, or replace a clinician, counsellor, social worker or safeguarding professional.

The first service area is Zimbabwe. Design for young people across different backgrounds, genders, abilities and household situations. Let people find peer communities around interests and positive activities without treating romantic matching, public follower counts or popularity rankings as the purpose of the app.

## Main experiences

1. **Community feed** — discover interests, events, positive projects and peer-created posts. Make it clear who can see a post before it is shared.
2. **Reels** — short, accessible video for practical skills, creativity, community stories and reviewed wellbeing information. Captions and reduced-motion alternatives are part of the feature.
3. **Get support** — browse reviewed information, ask a participating provider a question, or request remote or in-person support and follow the next step.

The Flutter feed and reels screens remain UI previews. A separate static web preview supports email accounts and shared text posts through Supabase. Member posts stay private to their author until a human moderator approves them; there are no DMs or video uploads. Provider questions, service referrals and shared referral tracking are not connected to the web preview.

## Visual direction

- Keep the product name **Care Connect** and the established indigo, violet and coral palette.
- Use a lively but readable interface: softly moving ambient light, selective frosted panels, clear hierarchy, and responsive mobile and desktop layouts.
- Respect reduced-motion preferences. Reels and motion must not be the only way to access information.
- Keep sensitive support details out of public posts, notifications, browser titles and preview cards. Provide a clear private route for support requests.
- Draw inspiration from Dribbble, Figma, Dev Community, Muzli, Create UI and Awwwards while keeping the app recognisable and usable for its audience.

## Safety and community rules

- Plan for moderation, report and block controls, account recovery and a clear escalation owner before enabling public posting or direct messages.
- Do not expose a young person's precise location, school, travel plans, health details or support requests in public profile fields or feed previews.
- Avoid open direct messaging with unknown adults in the youth community. Establish trusted-adult and safeguarding workflows with local practitioners before adding private contact features.
- Keep the existing health/support flow available. Treat travel accompaniment, guardian status and consent to a health service as separate issues; handle under-18 cases individually under current Zimbabwean law and the receiving provider's process.
- If a parent or caregiver may be unsafe, do not route a disclosure to them by default. Give people a private route to a trained safeguarding contact.
- Do not ask every member whether they are experiencing abuse. Use trained staff and an approved protocol for disclosures; the app itself cannot assess safety or dispatch emergency help.
- Verify provider listings, service availability and community information with named local owners. Use fictitious data until privacy, safeguarding and security reviews are complete.

The Children's Amendment Act No. 8 of 2023 and Medical Services Amendment Act No. 3 of 2026 are relevant to safeguarding and health-service workflows. Confirm the product with a Zimbabwean safeguarding lead and legal adviser before handling real cases.

## Shared app and deployment

The downloadable Flutter app remains a local SQLite prototype. The separate static web preview uses Supabase Auth and PostgreSQL for shared community posts. Database row-level security keeps posts private to their author until a moderator publishes them. The web preview does not share local referrals or service requests. The Flutter app's in-app role switcher is not an access-control boundary.

The web preview is a static site deployed through GitHub Pages and uses the separate Care Connect Supabase project. Keep accounts and posts in a supervised pilot until moderation ownership, response times, consent guidance, deletion and incident response have been approved by the team. The Supabase publishable key is public by design; never put the service-role key or database password in the site. Supabase's Free Plan can pause projects after a week of low activity, so it does not guarantee six months of uninterrupted availability. See [GitHub Pages](https://docs.github.com/pages) and [Supabase billing](https://supabase.com/docs/guides/platform/billing-on-supabase).

## Decisions for the team

- Which age range can create accounts, and how will age-appropriate experiences be enforced?
- Who moderates the feed and reports, and how quickly can harmful content be handled?
- Which video sources and file limits can be supported within the hosting budget?
- Which support providers answer questions, through what channel, and at what hours?
- Who verifies directory entries and owns safeguarding escalation in Zimbabwe?
- What retention, access logging, backup and deletion rules apply to social content and support records?

## Reference material

- [Zimbabwe Children's Amendment Act No. 8 of 2023](https://zimlii.org/akn/zw/act/2023/8/eng%402023-07-19/source.pdf)
- [Zimbabwe Medical Services Amendment Act No. 3 of 2026](https://zimlii.org/akn/zw/act/2026/3/eng%402026-07-07)
- [WHO: Responding to child maltreatment, clinical handbook](https://www.who.int/publications/i/item/9789240048737)
