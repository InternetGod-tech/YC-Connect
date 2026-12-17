# Security notes (current build)
Current local-demo safeguards: role check on every engine action; record-level visibility (provider = own facility, worker = own requests, community member = own code, administrator = counts only); parameterised SQL everywhere; input length/format validation; idempotency key and open-duplicate check; transactional state changes with audit records; confirmation before destructive actions; no network access and no tokens or passwords stored. The demo directory and account data are fictional.

Not implemented / outstanding: sign-in (role is chosen from a switcher, so the role checks are not an access boundary); database encryption at rest; tamper-proof audit; remote sync; web support; dependency scanning; external security review. Backups are plain files.

Care Connect must not store real health, household, social profile or safeguarding data until identity, server-side access control, encryption, moderation, audit/retention, incident response and an appropriate hosting arrangement are reviewed. Safeguarding workflows require Zimbabwean legal and practitioner review. See `docs/PRODUCT_DIRECTION.md`.
