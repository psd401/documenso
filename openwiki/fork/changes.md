---
type: Reference
title: Fork Changes from Upstream Documenso
description: >
  Inventory of where the PSD401 fork diverges from upstream Documenso: billing gated off rather than removed,
  self-hosted limit values, the enterprise claim path for personal organisations, PSD401 identity membership,
  signup restrictions, and the two patch-package patches to preserve during upstream merges.
tags: [fork, upstream-merge, billing, stripe, enterprise, limits, identity, patches]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-07T08:14:04.298Z
sources:
  - id: openwiki-source-7f1ca00753e95588bc8efa39
    resource: repo://docker/Dockerfile
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-9dd01c65af1345b89539f634
    resource: repo://packages/ee/server-only/limits/constants.ts
  - id: openwiki-source-d260ccc93b33d1c48d12f426
    resource: repo://packages/ee/server-only/limits/server.ts
  - id: openwiki-source-17f77359fccaa47590d8df5f
    resource: repo://packages/ee/server-only/stripe/create-customer.ts
  - id: openwiki-source-0c79dcb20021a8d9265c92b1
    resource: repo://packages/ee/server-only/stripe/webhook/handler.ts
  - id: openwiki-source-7d9340e7c832b68d52cc785a
    resource: repo://packages/lib/constants/app.ts
  - id: openwiki-source-e0bed4484423496f608f7633
    resource: repo://packages/lib/constants/auth.ts
  - id: openwiki-source-561a7d4da994b5103434c976
    resource: repo://packages/lib/constants/psd401.ts
  - id: openwiki-source-01b6bd5e26e701f22dcc6836
    resource: repo://packages/lib/server-only/directory-sync/psd401-membership.ts
  - id: openwiki-source-4344fbcfef2819c8c36d924f
    resource: repo://packages/lib/server-only/organisation/create-organisation.ts
  - id: openwiki-source-c425034e04b476ab8b2f79e6
    resource: repo://packages/lib/server-only/team/create-team.ts
  - id: openwiki-source-7dbfe8a94d8561f3a33f169e
    resource: repo://packages/lib/server-only/user/create-user.ts
  - id: openwiki-source-3975cc2a5eb8fdb974b03a11
    resource: repo://packages/lib/types/subscription.ts
  - id: openwiki-source-753bc58332c55d5078aa6ec1
    resource: repo://packages/lib/utils/zod-openapi-merge.test.ts
  - id: openwiki-source-51188e000f7426a0c0816223
    resource: repo://packages/prisma/migrations/20250522054050_add_organisations/migration.sql
  - id: openwiki-source-050ed66037d7ed03f7149406
    resource: repo://packages/prisma/migrations/20251023021214_add_envelope_item_limits/migration.sql
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-74464960c80b3d7b5a945a6c
    resource: repo://packages/prisma/seed/users.ts
  - id: openwiki-source-1f2d10fb5e6cd037fd047ebf
    resource: repo://packages/trpc/server/admin-router/create-stripe-customer.ts
  - id: openwiki-source-24dc02786479db2f7dfe84c6
    resource: repo://packages/trpc/server/enterprise-router/create-subscription.ts
  - id: openwiki-source-2e0bed15384b3043462186b7
    resource: repo://patches/%40anatine%2Bzod-openapi%2B1.14.2.patch
  - id: openwiki-source-94f25de06f7059cb6258ce1c
    resource: repo://patches/%40radix-ui%2Breact-menu%2B2.1.24.patch
generated: { by: "openwiki/0.7.2", at: "2026-12-07T08:14:04.298Z" }
---

# Fork changes from upstream Documenso

This page lists the deliberate deviations the PSD401 fork carries on top of upstream Documenso, with the
source location that implements each one. Read it before an upstream merge so that these behaviours are
preserved or re-applied deliberately rather than silently overwritten.

The root `package.json` reports version `2.18.0`. Treat `main` as the fork's integration branch. The
`feature/psd401-unlock-enterprise` ref recorded in `.git/FETCH_HEAD` is not the place to look for current
fork state.

## Summary of divergences

| Area | Fork behaviour | Primary source |
| --- | --- | --- |
| Billing | Stripe code kept, runtime-gated by `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` | `packages/lib/constants/app.ts` |
| Self-hosted limits | Unconditional `SELFHOSTED_PLAN_LIMITS` response | `packages/ee/server-only/limits/` |
| Personal organisations | Created with the seeded `enterprise` subscription claim | `packages/lib/server-only/organisation/create-organisation.ts` |
| New-user membership | Every new user joins the PSD401 org and baseline groups | `packages/lib/server-only/user/create-user.ts` |
| Signup | Optional blanket disable and email-domain allowlist | `packages/lib/constants/auth.ts` |
| Dependencies | Two patch-package patches applied at install | `patches/`, `package.json` |

## Billing is gated off, not removed

Stripe code is still in the tree. Nothing deletes it; the fork turns it off at runtime.

- The gate is `IS_BILLING_ENABLED()`, which returns true only when `NEXT_PUBLIC_FEATURE_BILLING_ENABLED`
  equals the string `'true'`
  ([`packages/lib/constants/app.ts`](../../packages/lib/constants/app.ts)). The AWS cutover plan sets it to
  `false` for the fork. The dev compose file in `deploy/` sets it to `'true'` deliberately, to
  exercise the billing paths during testing (see [deployment](../operations/deployment.md)).
- The Stripe client helpers live in
  [`packages/ee/server-only/stripe/`](../../packages/ee/server-only/stripe/), for example
  [`create-customer.ts`](../../packages/ee/server-only/stripe/create-customer.ts).
- The webhook handler checks the flag first. When billing is disabled it returns HTTP 500 with the body
  "Billing is disabled" before it reads the signature
  ([`packages/ee/server-only/stripe/webhook/handler.ts`](../../packages/ee/server-only/stripe/webhook/handler.ts)).
- Most billing entry points check the flag and refuse to run. Examples:
  `createSubscriptionRoute` throws `INVALID_REQUEST` "Billing is not enabled"
  ([`packages/trpc/server/enterprise-router/create-subscription.ts`](../../packages/trpc/server/enterprise-router/create-subscription.ts)),
  and `createTeam` skips its team-count cap unless billing is enabled
  ([`packages/lib/server-only/team/create-team.ts`](../../packages/lib/server-only/team/create-team.ts)).
- `createOrganisation()` only calls Stripe `createCustomer` when `!customerId && IS_BILLING_ENABLED()`
  ([`create-organisation.ts`](../../packages/lib/server-only/organisation/create-organisation.ts)).

**Merge caveat:** the gate is per call site, not global. The admin route
[`packages/trpc/server/admin-router/create-stripe-customer.ts`](../../packages/trpc/server/admin-router/create-stripe-customer.ts)
calls `createCustomer` with no billing-flag check. Upstream changes to billing call sites must keep an
equivalent check, or this route will still reach Stripe when billing is off.

The gating decision is also recorded in the cutover plan, which requires the production flag to change from
`"true"` to `"false"` because leaving billing on distorts subscription-based limits
([`docs/superpowers/plans/2026-04-30-aws-cutover.md`](../../docs/superpowers/plans/2026-04-30-aws-cutover.md)).

## Self-hosted limits

The limits endpoint (`apps/remix/app/routes/api+/limits.tsx`) delegates to `limitsHandler`, which calls
`getServerLimits`. In the fork, `getServerLimits` ignores its `userId` and `teamId` arguments and returns
the same object every time
([`packages/ee/server-only/limits/server.ts`](../../packages/ee/server-only/limits/server.ts)):

- `quota` and `remaining` are both `SELFHOSTED_PLAN_LIMITS`.
- `maximumEnvelopeItemCount` is `Number.MAX_SAFE_INTEGER`.

`SELFHOSTED_PLAN_LIMITS` sets `documents`, `recipients` and `directTemplates` to `Infinity`
([`packages/ee/server-only/limits/constants.ts`](../../packages/ee/server-only/limits/constants.ts)).
`Response.json` serialises `Infinity` as `null`, so clients receive `null` for those three fields rather
than a number. Code that reads them must treat `null` as unlimited.

The file also defines `FREE_PLAN_LIMITS` (5 documents, 10 recipients, 3 direct templates) and
`PAID_PLAN_LIMITS`. `server.ts` does not use either. Changing the free values does not change what this
fork returns.

The `TLimitsSchema` limits above are a separate mechanism from the `OrganisationClaim` numeric columns
described next. `getServerLimits` does not read the organisation claim.

## Personal organisations use the enterprise claim

`createPersonalOrganisation()` loads the subscription claim whose id is `enterprise` and passes it to
`createOrganisation()`. The code comment says: "personal organisations get the enterprise claim rather than
the free claim" ([`create-organisation.ts`](../../packages/lib/server-only/organisation/create-organisation.ts)).

The `enterprise` row is not defined in TypeScript. It is a database row:

- The 2025-05-22 migration inserts it with `teamCount` 0, `memberCount` 0 and flags for
  `unlimitedDocuments`, `allowCustomBranding`, `hidePoweredBy`, `embedAuthoring`,
  `embedAuthoringWhiteLabel`, `embedSigning`, `embedSigningWhiteLabel` and `cfr21`
  ([`add_organisations/migration.sql`](../../packages/prisma/migrations/20250522054050_add_organisations/migration.sql)).
- The 2025-10-23 migration sets its `envelopeItemCount` to 10
  ([`add_envelope_item_limits/migration.sql`](../../packages/prisma/migrations/20251023021214_add_envelope_item_limits/migration.sql)).

`INTERNAL_CLAIM_ID.ENTERPRISE` in
[`packages/lib/types/subscription.ts`](../../packages/lib/types/subscription.ts) only supplies the id and
display name.

In this repository, `createPersonalOrganisation` has one caller: the Prisma seed
([`packages/prisma/seed/users.ts`](../../packages/prisma/seed/users.ts)). Organisations created through
other paths, including SSO, go through the normal `createOrganisation` path with the claim the caller
passes.

The organisation claim columns `teamCount`, `memberCount`, `envelopeItemCount` and `recipientCount` are
required `Int` fields with no `@default` in
[`schema.prisma`](../../packages/prisma/schema.prisma). `createOrganisation()` always writes them from the
supplied claim through `createOrganisationClaimUpsertData()`. Any note claiming these fields default to
zero is wrong. A personal organisation has `teamCount` and `memberCount` of 0 because the seeded claim says
so, and `envelopeItemCount` of 10.

## New users join the PSD401 organisation

`createUser()` calls `onCreateUserHook()` after creating the user. In the fork, that hook always calls
`ensurePsd401BaselineMembership(user.id)`, regardless of the `skipPersonalOrganisation` option. The option is
kept only so upstream call sites still compile
([`create-user.ts`](../../packages/lib/server-only/user/create-user.ts)).

`ensurePsd401BaselineMembership` ensures that the user holds the PSD401 baseline groups on at least one
organisation member row for `org_psd401district`. It creates the row if none exists. If another request
creates the row first (unique-violation `P2002`), it retries once
([`packages/lib/server-only/directory-sync/psd401-membership.ts`](../../packages/lib/server-only/directory-sync/psd401-membership.ts)).
The IDs come from [`packages/lib/constants/psd401.ts`](../../packages/lib/constants/psd401.ts). The
identity side of this flow is covered in [Google SSO, auto-join and directory sync](../identity/sso-and-provisioning.md).

Hook failures are logged and do not roll back user creation, because `createUser` catches the hook error.
Membership failures are therefore silent at signup time and must be checked separately.

## Signup restrictions

Both restrictions are read from the environment in
[`packages/lib/constants/auth.ts`](../../packages/lib/constants/auth.ts):

- `NEXT_PUBLIC_DISABLE_SIGNUP` set to `'true'` blocks new sign-ups. `isPasswordSignupDisabled()` also
  honours `NEXT_PUBLIC_DISABLE_PASSWORD_SIGNUP`.
- `NEXT_PRIVATE_ALLOWED_SIGNUP_DOMAINS` restricts self-registration to listed email domains. An empty list
  means no restriction. Set the value per deployment; this page does not record a production value.

These restrictions matter in the fork because every new user is auto-joined to the PSD401 organisation.

## Enterprise features are claim-gated

The `packages/ee` package lists the features it covers in
[`packages/ee/FEATURES`](../../packages/ee/FEATURES), including the Stripe billing module, the organisation
authentication portal, document reauthentication, 21 CFR, email domains and embed authoring. The fork does
not rewrite that code. It changes the claim that personal organisations receive, so enterprise-tier flags are
set for them by default. A personal organisation therefore carries the flag set above, even without a paid
subscription.

## Patches the fork depends on

`package.json` runs `patch-package` in `postinstall`. The `patches/` directory holds two patches:

- **`@radix-ui+react-menu+2.1.24.patch`** removes the window `blur` listener that closes open Radix menus.
  Without it, opening a native file picker closes a menu and discards the file selection inside its dialog.
  The patch comment cites `e2e/templates/template-bulk-send.spec.ts` as the regression test, and
  [`packages/ui/primitives/dropdown-menu.tsx`](../../packages/ui/primitives/dropdown-menu.tsx) documents the
  dependency.
- **`@anatine+zod-openapi+1.14.2.patch`** switches `zod-openapi` to the named `merge` export of
  `ts-deepmerge`. Without it, building the v1 API spec throws, because `ts-deepmerge` 8 has no default
  export. [`packages/lib/utils/zod-openapi-merge.test.ts`](../../packages/lib/utils/zod-openapi-merge.test.ts)
  guards this.

The Docker build copies `patches/` into the image
([`docker/Dockerfile`](../../docker/Dockerfile)). Any upgrade of `@radix-ui/react-menu` or
`@anatine/zod-openapi` must re-check that the patch still applies and that the regression test still passes.

## Related plans and specs

These documents describe fork work. Read them for design intent; this page does not repeat their content.

- Google directory sync: [design spec](../../docs/superpowers/specs/2026-05-19-google-directory-sync-design.md).
- Directory sync phase 2: [design spec](../../docs/superpowers/specs/2026-08-12-directory-sync-phase2-design.md)
  and [implementation plan](../../docs/superpowers/plans/2026-08-12-directory-sync-phase2.md).
- Team merge: [design spec](../../docs/superpowers/specs/2026-04-29-team-merge-design.md) and
  [implementation plan](../../docs/superpowers/plans/2026-04-29-team-merge.md).
- AWS cutover, including the billing flag change: [plan](../../docs/superpowers/plans/2026-04-30-aws-cutover.md).

## Checklist for upstream merges

1. Keep `IS_BILLING_ENABLED()` checks at every billing call site, including
   `admin-router/create-stripe-customer.ts`.
2. Keep `getServerLimits` returning `SELFHOSTED_PLAN_LIMITS` and keep the `Infinity` values in
   `constants.ts`.
3. Keep `createPersonalOrganisation` loading the `enterprise` claim, and keep the seeded claim rows in
   migrations.
4. Keep `onCreateUserHook` calling `ensurePsd401BaselineMembership` for every new user.
5. Keep both patches in `patches/`, and re-check them after upgrading the patched packages.
6. Keep the signup restriction variables documented in the deployment environment.

For the wider system, see the [architecture overview](../architecture/overview.md). For setup,
see the [quickstart](../quickstart.md).
