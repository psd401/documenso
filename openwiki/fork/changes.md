---
type: Reference
title: Fork-Specific Changes
description: >
  What the PSD401 fork changes relative to upstream Documenso: Enterprise Edition claim data, billing gated off
  rather than removed, self-hosted limits, signup controls, and the claim-data gotchas to keep in mind when editing.
tags: [fork, billing, enterprise, limits, organisation-claims, signup]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-b7ed7030ff675f7d2fea0739
    resource: repo://deploy/docker-compose.dev.yml
  - id: openwiki-source-0d0509ff27a8d75dcf168d18
    resource: repo://docs/superpowers/plans/2026-04-30-aws-cutover.md
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-0fe7de29669b9942117f8f88
    resource: repo://packages/ee/FEATURES
  - id: openwiki-source-9dd01c65af1345b89539f634
    resource: repo://packages/ee/server-only/limits/constants.ts
  - id: openwiki-source-d260ccc93b33d1c48d12f426
    resource: repo://packages/ee/server-only/limits/server.ts
  - id: openwiki-source-bab20d005838fdbaf575c006
    resource: repo://packages/ee/server-only/stripe/sync-stripe-customer-subscription.ts
  - id: openwiki-source-7d9340e7c832b68d52cc785a
    resource: repo://packages/lib/constants/app.ts
  - id: openwiki-source-e0bed4484423496f608f7633
    resource: repo://packages/lib/constants/auth.ts
  - id: openwiki-source-4344fbcfef2819c8c36d924f
    resource: repo://packages/lib/server-only/organisation/create-organisation.ts
  - id: openwiki-source-105284533fa86289c44cca72
    resource: repo://packages/lib/server-only/subscription/get-subscription-claim.ts
  - id: openwiki-source-c425034e04b476ab8b2f79e6
    resource: repo://packages/lib/server-only/team/create-team.ts
  - id: openwiki-source-3975cc2a5eb8fdb974b03a11
    resource: repo://packages/lib/types/subscription.ts
  - id: openwiki-source-a07268161947551d602e77d8
    resource: repo://packages/lib/utils/billing.ts
  - id: openwiki-source-51188e000f7426a0c0816223
    resource: repo://packages/prisma/migrations/20250522054050_add_organisations/migration.sql
  - id: openwiki-source-050ed66037d7ed03f7149406
    resource: repo://packages/prisma/migrations/20251023021214_add_envelope_item_limits/migration.sql
  - id: openwiki-source-4df4b3973db9f9d219df558a
    resource: repo://packages/prisma/migrations/psd401-fix-org-claims.sql
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-74464960c80b3d7b5a945a6c
    resource: repo://packages/prisma/seed/users.ts
  - id: openwiki-source-1f2d10fb5e6cd037fd047ebf
    resource: repo://packages/trpc/server/admin-router/create-stripe-customer.ts
  - id: openwiki-source-24dc02786479db2f7dfe84c6
    resource: repo://packages/trpc/server/enterprise-router/create-subscription.ts
  - id: openwiki-source-307e814cc595e9ca4723db33
    resource: repo://packages/trpc/server/enterprise-router/get-invoices.ts
  - id: openwiki-source-ea8329fb5c8b646211b2c8b1
    resource: repo://packages/trpc/server/enterprise-router/get-subscription.ts
  - id: openwiki-source-d8d37ac8997f46113e843d49
    resource: repo://packages/trpc/server/enterprise-router/router.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Fork-specific changes

This page lists deliberate PSD401 behavior that differs from upstream Documenso. Read it before "cleaning up"
Stripe code, limit checks, or organisation claim defaults, because several of these look like dead code or
bugs when viewed in isolation.

Current version: the root [`package.json`](../../package.json) reports `2.18.0`. Older notes that describe the
base as `2.9.1` are stale and should not be relied on.

## Billing is gated, not removed

Stripe code is still in the repository. The fork turns it off with a runtime flag rather than deleting it.

- `IS_BILLING_ENABLED()` returns true only when `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` equals `'true'`
  ([app.ts](../../packages/lib/constants/app.ts)).
<!-- openwiki: broken internal link [../../packages/ee/server-only/stripe] file "../../packages/ee/server-only/stripe" does not exist. Fix the href or restore the target, then delete this comment. -->
- The Stripe client lives in [`packages/ee/server-only/stripe/`](../../packages/ee/server-only/stripe). It covers customer
  creation, subscription sync, invoices, and webhook handling. Its sync logic is in
  [sync-stripe-customer-subscription.ts](../../packages/ee/server-only/stripe/sync-stripe-customer-subscription.ts).
- The tRPC `enterprise` router ([router.ts](../../packages/trpc/server/enterprise-router/router.ts)) mounts the
  `billing` routes (plans, subscription get/create/manage/sync, invoices) and the organisation email, email-domain,
  and authentication-portal routes.
- The billing procedures check the flag at the start of the handler. For example,
  [get-subscription.ts](../../packages/trpc/server/enterprise-router/get-subscription.ts) throws
  `INVALID_REQUEST` ("Billing is not enabled") when it is off. The same guard appears in the create, manage,
  sync, and invoices routes.
- The organisation-creation path only reaches Stripe when the flag is on. In
  [create-organisation.ts](../../packages/lib/server-only/organisation/create-organisation.ts), `createCustomer`
  runs only when `!customerId && IS_BILLING_ENABLED()`. If customer creation fails, the error is logged and the
  organisation is still created without a `customerId`.

```mermaid
flowchart TD
  A["NEXT_PUBLIC_FEATURE_BILLING_ENABLED"] --> B["IS_BILLING_ENABLED"]
  B -->|false in PSD401 prod| C["Stripe billing routes refuse or skip"]
  B -->|true| D["Stripe customer and subscription paths run"]
```

Caption: the single flag decides whether the Stripe paths run. The code itself is unchanged in both states.

Two paths do not check the flag and are worth knowing about:

- The admin route [create-stripe-customer.ts](../../packages/trpc/server/admin-router/create-stripe-customer.ts)
  calls `createCustomer` unconditionally for an existing organisation and writes the returned id to
  `organisation.customerId`.
- Some non-billing checks read the flag only to relax behavior. For example,
  [create-team.ts](../../packages/lib/server-only/team/create-team.ts) enforces the `teamCount` cap only when
  `teamCount !== 0` and billing is enabled, so with billing off the cap is never enforced.

Billing-off behavior is also visible in helpers. In
[billing.ts](../../packages/lib/utils/billing.ts), `validateIfSubscriptionIsRequired` returns the subscription
without requiring one, and `isOrganisationPendingPayment` returns false whenever billing is disabled.

## Self-hosted limits

The limits resolver does not read a subscription. In
[`packages/ee/server-only/limits/server.ts`](../../packages/ee/server-only/limits/server.ts),
`getServerLimits` ignores its `userId` and `teamId` arguments and always returns `SELFHOSTED_PLAN_LIMITS` as both
`quota` and `remaining`, with `maximumEnvelopeItemCount` set to `Number.MAX_SAFE_INTEGER`. Its own header comment
says billing is stripped.

[`constants.ts`](../../packages/ee/server-only/limits/constants.ts) defines `SELFHOSTED_PLAN_LIMITS` with
`documents`, `recipients`, and `directTemplates` all set to `Infinity`. This is a separate limit shape from the
organisation claim fields described below. Both exist, and both matter.

## Enterprise claim data

Organisation entitlements come from the `OrganisationClaim` table, not from code constants.

- `OrganisationClaim` in [schema.prisma](../../packages/prisma/schema.prisma) has required `Int` columns
  `teamCount`, `memberCount`, `envelopeItemCount`, and `recipientCount`. None of them has a `@default`, so a
  Prisma create that omits them is rejected rather than silently set to zero. The older "defaults to zero" note
  is wrong.
- In the code, `createOrganisation()` always writes the claim explicitly. It copies the values from the
  `SubscriptionClaim` it receives through `createOrganisationClaimUpsertData()`
  ([create-organisation.ts](../../packages/lib/server-only/organisation/create-organisation.ts)).
- The `enterprise` claim is a database row in the `SubscriptionClaim` table, not a hardcoded object.
  `internalClaims` in [subscription.ts](../../packages/lib/types/subscription.ts) only holds `id` and `name` for each
  claim. Entitlements are read from the database row with `getSubscriptionClaim(INTERNAL_CLAIM_ID.ENTERPRISE)`.
- The row is created by the `add_organisations` migration, which inserts `enterprise` with `teamCount` 0,
  `memberCount` 0, and the enterprise flag set (`unlimitedDocuments`, `allowCustomBranding`, `embedAuthoring`,
  `cfr21`, and others) ([migration](../../packages/prisma/migrations/20250522054050_add_organisations/migration.sql)).
  The `add_envelope_item_limits` migration then sets `envelopeItemCount` to 10 for the `enterprise` and `platform`
  claims, and to 10 for organisation claims whose `originalSubscriptionClaimId` is `enterprise`
  ([migration](../../packages/prisma/migrations/20251023021214_add_envelope_item_limits/migration.sql)).
- `createPersonalOrganisation()` in the same file assigns the enterprise claim, with an inline comment that
  personal organisations get the enterprise claim rather than the free claim
  ([create-organisation.ts](../../packages/lib/server-only/organisation/create-organisation.ts)). In this repository
  its only caller is the seed script ([seed/users.ts](../../packages/prisma/seed/users.ts)).

So `teamCount` and `memberCount` are 0 for enterprise organisations, meaning unlimited, but `envelopeItemCount` is
10, not 0. Any limit check that reads `envelopeItemCount` on an enterprise organisation sees 10.

The fork also contains a hand-written SQL script,
[`psd401-fix-org-claims.sql`](../../packages/prisma/migrations/psd401-fix-org-claims.sql). It is not a timestamped
Prisma migration directory, and nothing in the repository references it. It sets every existing `OrganisationClaim`
to `teamCount` 0, `memberCount` 0, `envelopeItemCount` 10, and a full flag set that includes `hipaa`,
`authenticationPortal`, `emailDomains`, and `signingReminders`. Run it by hand only when intended.

## Enterprise features

[`packages/ee/FEATURES`](../../packages/ee/FEATURES) lists what the Documenso Enterprise Edition commercial license
covers, including the Stripe Billing Module, the Organisation Authentication Portal, Document Action
Reauthentication, 21 CFR, email domains, and embed authoring. The enterprise claim's flag set is what unlocks them
in this fork. The `packages/ee` code was not rewritten. Features gated by the `isEnterprise` flag in
[subscription.ts](../../packages/lib/types/subscription.ts) (for example `cscQesSigning`) follow the same claim-flag
mechanism.

## Self-hosted signup and access

These are environment settings, read in [auth.ts](../../packages/lib/constants/auth.ts):

- `NEXT_PUBLIC_DISABLE_SIGNUP`, when `'true'`, is a master switch. `isSignupEnabledForProvider` returns false for
  every provider before checking the per-provider flags. The AWS cutover plan sets it to `true` so external users
  cannot register with email and password and auto-join the PSD401 organisation through the database trigger
  ([aws-cutover plan](../../docs/superpowers/plans/2026-04-30-aws-cutover.md)).
- `NEXT_PRIVATE_ALLOWED_SIGNUP_DOMAINS` is a comma-separated, case-insensitive allow-list. When unset, all domains
  are allowed. The value used in production is set in the deployment environment and is not recorded in the
  repository.
- `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` is the billing flag described above. The AWS cutover plan changes it from
  `true` to `false`, because leaving it on causes subscription checks to zero out limits. The development compose
  file [docker-compose.dev.yml](../../deploy/docker-compose.dev.yml) sets it to `'true'` on purpose, so the
  enterprise gates can be exercised in testing. See [Deployment](../operations/deployment.md).

For how these settings interact with SSO and auto-provisioning, see
[SSO and provisioning](../identity/sso-and-provisioning.md) and [Teams and access](../identity/teams-and-access.md).

## Change checklist

- Do not delete the Stripe code or the `enterprise` router to "remove billing". The flag is the control point.
- Do not restate the `OrganisationClaim` defaults as "all zero" or as DB defaults. Check `schema.prisma` and the
  enterprise row in the migrations.
- Do not change `getServerLimits` to read a subscription without also reviewing the billing-off assumptions above.
- Treat `psd401-fix-org-claims.sql` as a manual operation, not as part of the normal migration flow.
- Keep `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` set to `false` in production unless billing is intentionally being
  re-enabled.
