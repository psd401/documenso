---
type: Reference
title: Google SSO, Auto-Join, and Directory Sync
description: >
  How Google OAuth sign-in provisions users into the PSD401 organisation and Default team baseline, the nightly
  Google Directory Sync sweep, and the admin-managed directory-to-group mapping with its DIRECTORY_SYNC_REVOKE_MODE
  revoke modes and circuit breaker.
tags: [identity, sso, google, directory-sync, provisioning]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-2469b707f438df2b2885a231
    resource: repo://packages/auth/server/lib/utils/handle-oauth-callback-url.ts
  - id: openwiki-source-e0bed4484423496f608f7633
    resource: repo://packages/lib/constants/auth.ts
  - id: openwiki-source-561a7d4da994b5103434c976
    resource: repo://packages/lib/constants/psd401.ts
  - id: openwiki-source-73eca2bccb8fef40ec130807
    resource: repo://packages/lib/jobs/definitions/internal/directory-sync-sweep.handler.ts
  - id: openwiki-source-05a48c5443cf026d6285e9ac
    resource: repo://packages/lib/jobs/definitions/internal/directory-sync-sweep.ts
  - id: openwiki-source-4fcc32454f606339fdc903ce
    resource: repo://packages/lib/server-only/directory-sync/apply-directory-mappings.ts
  - id: openwiki-source-74adee55882f04e557f780ed
    resource: repo://packages/lib/server-only/directory-sync/assert-mapping-target-allowed.ts
  - id: openwiki-source-0d600a125aad5180eb781f4b
    resource: repo://packages/lib/server-only/directory-sync/create-directory-mapping.ts
  - id: openwiki-source-de78c9d940f15febb9d26ec1
    resource: repo://packages/lib/server-only/directory-sync/mapping-matching.ts
  - id: openwiki-source-0af469428a42d23c97dda7a7
    resource: repo://packages/lib/server-only/directory-sync/plan-directory-membership.ts
  - id: openwiki-source-01b6bd5e26e701f22dcc6836
    resource: repo://packages/lib/server-only/directory-sync/psd401-membership.ts
  - id: openwiki-source-42dfdf5a482827c4048652b7
    resource: repo://packages/lib/server-only/google/directory-client.ts
  - id: openwiki-source-7dbfe8a94d8561f3a33f169e
    resource: repo://packages/lib/server-only/user/create-user.ts
  - id: openwiki-source-28ebe53722bc8f7e91830b1d
    resource: repo://packages/lib/server-only/user/sync-google-directory.ts
  - id: openwiki-source-dd9a5fdd099debdf95004275
    resource: repo://packages/prisma/migrations/20260812000000_add_directory_group_mapping/migration.sql
  - id: openwiki-source-8c833c73deea4a5f7a98f1d8
    resource: repo://packages/prisma/migrations/20260923000000_drop_psd401_auto_add_trigger/migration.sql
  - id: openwiki-source-bd1e3912863972a60731feaa
    resource: repo://packages/trpc/server/team-router/update-team-group.ts
  - id: openwiki-source-a84a0c7c07974d2e873babe0
    resource: repo://packages/tsconfig/process-env.d.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Google SSO, auto-join, and directory sync

This page covers three linked mechanisms: the PSD401 baseline membership that every new user receives, the Google
sign-in flow that creates or links accounts and kicks off directory sync, and the nightly sweep that refreshes
directory attributes, grants mapped group memberships, and (under guard) revokes stale ones. Source is authoritative;
the design specs under `docs/superpowers/specs/` are history. The Phase 1 spec describes the original sync-only
design, and the Phase 2 spec describes the mapping engine. Its additive-only invariant was later replaced by sweep
revocation (PR #172), so do not treat the Phase 2 spec as the current revocation contract.

## Baseline membership: the PSD401 org and Default team

The PSD401 identifiers are hardcoded in
[`packages/lib/constants/psd401.ts`](../../packages/lib/constants/psd401.ts):

- `PSD401_ORG_ID = 'org_psd401district'`
- `PSD401_MEMBER_GROUP_ID = 'org_group_psd401_member'` (the org-wide member group)
- `PSD401_DEFAULT_TEAM_GROUP_ID = 'org_group_default_member'` (the Default team's member group)
- `PSD401_BASELINE_GROUP_IDS` holds the two group ids above. Directory sync never revokes them.

`onCreateUserHook` in [`packages/lib/server-only/user/create-user.ts`](../../packages/lib/server-only/user/create-user.ts)
calls `ensurePsd401BaselineMembership(user.id)`. The hook runs after email/password signup (`createUser`), after a
new Google/OIDC/Microsoft account is created in the OAuth callback, and when an organisation SSO callback links a
user. Options passed to the hook have no effect; every user joins PSD401 and no personal organisation is created.

`ensurePsd401BaselineMembership` in
[`packages/lib/server-only/directory-sync/psd401-membership.ts`](../../packages/lib/server-only/directory-sync/psd401-membership.ts)
works in two cases:

- If the user has no `OrganisationMember` row for `org_psd401district`, it creates one holding both baseline
  groups. A unique-violation (`P2002`) from a concurrent caller triggers one re-read and top-up.
- If rows already exist, it computes which baseline group ids are held on any of the user's PSD401 rows and
  inserts the missing ones (`skipDuplicates`) on the primary row. The primary row is the oldest row that already
  holds the Default team group, otherwise the oldest row.

### Failure mode when the team-level row is missing

Team context comes from the Default team group, not from the org row alone. A PSD401 row that holds only
`org_group_psd401_member` leaves the user with org membership but without the Default team's member group, so the
user has no Default team document context. The hook itself does not guarantee this pair: `onCreateUserHook` errors
are caught and only logged (`console.error`) in the sign-up and OAuth paths, so a failure there leaves the user
without the rows.

Repair is limited to two paths. A Google sign-in (the directory-sync login chain calls `applyDirectoryMappings`,
which calls `ensurePsd401BaselineMembership` first) and the nightly sweep, which iterates only users with a linked
`google` account. Non-Google sign-ins (Microsoft, OIDC) do not call the function, so a user from those providers
whose hook failed is not repaired by any code path in this repository.

A historical hand-installed database trigger, `trg_auto_add_psd401` on `Account`, created org-only rows. Migration
`20260923000000_drop_psd401_auto_add_trigger` drops that trigger and its function. Baseline membership is now
application-managed.

## Sign-up domain and OAuth callback

`getAllowedSignupDomains()` in
[`packages/lib/constants/auth.ts`](../../packages/lib/constants/auth.ts) reads
`NEXT_PRIVATE_ALLOWED_SIGNUP_DOMAINS` (comma-separated, trimmed, lowercased). An empty value allows all domains.
The production compose file passes the variable through from the environment
([`docker/production/compose.yml`](../../docker/production/compose.yml)); the value is set per deployment, not in
the repository.

The OAuth callback in
[`packages/auth/server/lib/utils/handle-oauth-callback-url.ts`](../../packages/auth/server/lib/utils/handle-oauth-callback-url.ts)
resolves the user in this order:

1. **Existing account** for the provider and `sub`: log in. Disabled accounts are redirected to sign-in with an
   error.
2. **Existing user with the same email but no account**: create the account link, write an `ACCOUNT_SSO_LINK`
   audit row, and mark an unverified email as verified (clearing its password). Then log in.
3. **New user**: check signup flags, the allowed-domain list, and disposable-email blocking. Then create the user
   and account in one transaction, run `onCreateUserHook`, and log in.

For provider `google`, branches 1–3 each fire `syncGoogleDirectory` and then `applyDirectoryMappings(…, 'login', …)`
as a detached promise (`void`). The redirect does not wait for them, so login-time grants land after the user has
been redirected, and a failure is only logged as `[directory-sync] Login chain failed`.

## Google Directory Sync

Directory sync has two separate halves. `syncGoogleDirectory`
([`packages/lib/server-only/user/sync-google-directory.ts`](../../packages/lib/server-only/user/sync-google-directory.ts))
refreshes the user's Google attributes. The apply engine
([`packages/lib/server-only/directory-sync/apply-directory-mappings.ts`](../../packages/lib/server-only/directory-sync/apply-directory-mappings.ts))
grants and revokes group memberships from the mapping rules.

### The GOOGLE_DIRECTORY_SYNC_ENABLED gate

`GOOGLE_DIRECTORY_SYNC_ENABLED` must equal exactly `'true'` for directory data to be fetched and for mappings to be
applied:

- `syncGoogleDirectory` returns `disabled` without calling Google when the flag is not `'true'`.
- `applyDirectoryMappings` always runs `ensurePsd401BaselineMembership` first, then returns with no changes when the
  flag is not `'true'`. Baseline membership therefore still happens with the gate off.
- The sweep logs `Directory sync disabled; ensuring baseline membership only` and still walks every scoped user.

When enabled, `syncGoogleDirectory` throttles to one successful refresh per hour using `directoryLastSyncedAt`
(`throttled` status). It fetches the user and group lists through
[`packages/lib/server-only/google/directory-client.ts`](../../packages/lib/server-only/google/directory-client.ts),
which authenticates with a service account using domain-wide delegation (`GOOGLE_SERVICE_ACCOUNT_KEY` or
`GOOGLE_SERVICE_ACCOUNT_KEY_FILE`, subject `GOOGLE_DIRECTORY_ADMIN_EMAIL`). Each fetch returns `null` on failure
instead of throwing. Only successful fetches are written: user fields (`department`, `title`, `orgUnitPath`) and
`googleGroups`. If both fetches fail the status is `failed` and nothing is written.

### Nightly sweep

The job is defined in
[`packages/lib/jobs/definitions/internal/directory-sync-sweep.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.ts):
id `internal.directory-sync-sweep`, cron `0 9 * * *` (09:00 UTC, about 1am Pacific). The handler,
[`directory-sync-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.handler.ts),
does the work.

<!-- openwiki: mermaid parse failed and this diagram was converted to a text fence so it does not break rendering. Fix the diagram source and restore the mermaid fence. Parser error: Heuristic: a semicolon inside a label breaks rendering; rephrase the label. -->
```text
flowchart TD
  A["Cron 09:00 UTC: internal.directory-sync-sweep"] --> B["Load users: not disabled, linked google account"]
  B --> C["Chunks of 5 users: syncGoogleDirectory then applyDirectoryMappings with deferRevocations"]
  C --> D["Grants written immediately; planned revocations collected"]
  D --> E{"Circuit breaker tripped?"}
  E -->|yes| F["Log error and write REVOKE_CIRCUIT_BREAKER; no revocations"]
  E -->|no| G["applyDirectoryRevocations per user, mode from DIRECTORY_SYNC_REVOKE_MODE"]
```

Caption: the sweep grants during the per-user pass and applies revocations only after the whole population has been
planned and the breaker has been evaluated.

Key behaviours:

- The user query is ordered by id and scoped to `disabled: false` with a `google` account. Only these users are
  swept.
- Each user's sync and apply run inside a batch of five concurrent users. Failures are counted per stage
  (`syncFailures`, `applyFailures`, `revokeFailures`) and do not stop the run.
- When the gate is on, the sweep first logs an error naming every active mapping whose target group grants admin
  (see below).
- The run ends with one summary log line of counters (`processed`, `synced`, `throttled`, `granted`,
  `plannedRevocations`, `revoked`, `revokeDryRun`, and so on).

### Login grants and sweep revocations

`applyDirectoryMappings(userId, source, syncStatus, options)` takes source `'login'` or `'sweep'`. Login only grants.
The source is explicit in the code: revocations run only in the sweep, so a bad mapping cannot strip access from
every user the moment they sign in.

A user's planned grants and revocations are computed by the pure planner
[`plan-directory-membership.ts`](../../packages/lib/server-only/directory-sync/plan-directory-membership.ts):

- **Managed groups** are the groups targeted by at least one active mapping whose target does not grant admin.
  Inactive mappings neither grant nor make a group managed. Deactivating a mapping therefore stops future
  management of its group; the planner does not revoke memberships merely because a mapping was deactivated.
- **Grants** are mapped groups the user does not hold on any of their PSD401 member rows. They are inserted on the
  primary row with `skipDuplicates`, and one `MEMBERSHIP_GRANTED` audit row is written per inserted membership.
- **Revocations** are memberships in managed, non-baseline groups that no active mapping matches. A group is never
  revoked while any of its active mappings depends on data that was never fetched: `googleGroups` not being an
  array for a `GROUP` mapping, or `orgUnitPath` being null for a `DEPARTMENT` or `ORG_UNIT` mapping. A non-match in
  that state would mean "unknown", not "not a member".
- Revocations are planned only when the sync status is `synced` or `throttled` (directory data reflects Google at
  this run) and the revoke mode is not `off`.

### Matching rules

`matchDirectoryMapping` in
[`mapping-matching.ts`](../../packages/lib/server-only/directory-sync/mapping-matching.ts) applies these rules:

- `GROUP`: case-insensitive equality between the rule value and any of the user's Google group emails.
- `DEPARTMENT`: exact string equality with the user's `department`.
- `ORG_UNIT`: the normalised `orgUnitPath` equals the rule path or starts with `rule/`. A rule of `/` matches every
  user with a non-null org unit path.

Rule values are normalised at write time (`GROUP` values are lowercased and trimmed; org-unit trailing slashes are
removed at match time).

### Revoke modes and the circuit breaker

`DIRECTORY_SYNC_REVOKE_MODE` is read by `getDirectorySyncRevokeMode()`:

| Value | Behaviour |
| --- | --- |
| `enforce` | Delete each planned membership row and write one `MEMBERSHIP_REVOKED` audit row per deleted row. |
| `log` | Delete nothing; write `MEMBERSHIP_REVOKE_DRY_RUN` audit rows. This is the default. |
| `off` | Plan no revocations. |

Any other value, including unset or `bogus`, falls back to `log`. Each user's revocations run in a single
transaction through `applyDirectoryRevocations`. The documented meaning is also in
[`process-env.d.ts`](../../packages/tsconfig/process-env.d.ts).

The sweep's circuit breaker runs before any revocation. It trips when planned revocations are more than 10
(`REVOKE_CIRCUIT_BREAKER_MINIMUM`) **and** more than 5% (`REVOKE_CIRCUIT_BREAKER_PERCENT`) of memberships in managed
groups, org-wide. It also trips when any single group independently exceeds the same thresholds relative to its own
membership count. When it trips, no revocations are applied for the run; the handler logs an error and writes one
`REVOKE_CIRCUIT_BREAKER` audit row that records the planned count, thresholds, tripped group ids, and the revoke
mode. Revocations are not retried by the next sweep unless the planner still produces them.

## Admin groups are off limits

Directory data must never confer ADMIN. The guards are:

- `groupGrantsAdmin` is true when the group's `organisationRole` is `ADMIN` or any linked `TeamGroup.teamRole` is
  `ADMIN`. The planner ignores mappings whose target grants admin, so they neither grant nor make a group managed.
- Creating or updating a mapping calls `assertMappingTargetAllowed`
  ([`assert-mapping-target-allowed.ts`](../../packages/lib/server-only/directory-sync/assert-mapping-target-allowed.ts)),
  which rejects an admin-granting target with `INVALID_REQUEST`.
- The reverse guard, `assertGroupsNotDirectoryMapped`, rejects giving ADMIN to a group that an active mapping
  targets. It is called from the organisation group update and team group create/update routes under
<!-- openwiki: broken internal link [../../packages/trpc/server] file "../../packages/trpc/server" does not exist. Fix the href or restore the target, then delete this comment. -->
  [`packages/trpc/server/`](../../packages/trpc/server). Operators must deactivate the mapping first.
- The sweep logs `Ignoring active mappings whose target group grants admin` with the mapping ids. This catches
  mappings made inert by a group promotion or by direct SQL.

## Mappings: schema and admin surface

A mapping grants membership in an `OrganisationGroup`, not in a team. The `DirectoryGroupMapping` foreign key
targets `OrganisationGroup`, which is confirmed in the migration. Team access is a separate step: the group must
also be linked to a team through a `TeamGroup` row. A mapping to a group that has no `TeamGroup` link grants
organisation membership and no team or document access. Troubleshoot with both links in mind.

Migration
[`20260812000000_add_directory_group_mapping`](../../packages/prisma/migrations/20260812000000_add_directory_group_mapping/migration.sql)
adds:

- enum `DirectoryMappingSourceField` (`GROUP`, `DEPARTMENT`, `ORG_UNIT`);
- table `DirectoryGroupMapping` (`sourceField`, `sourceValue`, `organisationGroupId`, `active`) with a unique key on
  `(sourceField, sourceValue, organisationGroupId)`;
- table `DirectorySyncAuditLog` (`type`, `data` JSON, optional `userId`, `name`, `email`), indexed on `createdAt` and
  `type`.

The admin tRPC procedures live in
<!-- openwiki: broken internal link [../../packages/trpc/server/admin-router] file "../../packages/trpc/server/admin-router" does not exist. Fix the href or restore the target, then delete this comment. -->
[`packages/trpc/server/admin-router/`](../../packages/trpc/server/admin-router) (`create-directory-mapping.ts`,
`update-directory-mapping.ts`, `delete-directory-mapping.ts`, `find-directory-mappings.ts`, and
`list-directory-mapping-groups.ts` for the group picker). Creation writes a `MAPPING_CREATED` audit row in the same
transaction as the mapping. The admin UI route is
[`apps/remix/app/routes/_authenticated+/admin+/directory-mappings.tsx`](../../apps/remix/app/routes/_authenticated+/admin+/directory-mappings.tsx).

## Testing focus

These tests carry the behaviour above and are the best starting points when changing it:

- [`directory-sync-sweep.handler.test.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.handler.test.ts):
  the admin-mapping error log, the walk that still ensures baseline membership with sync disabled, the scoped user
  query, and the grant and revocation call sequence. The circuit breaker itself is not covered by this file.
- [`apply-directory-mappings.test.ts`](../../packages/lib/server-only/directory-sync/apply-directory-mappings.test.ts):
  login-only grants, revoke-mode values and the `log` default, and `off`.
- [`psd401-membership.test.ts`](../../packages/lib/server-only/directory-sync/psd401-membership.test.ts) and
  [`create-user.test.ts`](../../packages/lib/server-only/user/create-user.test.ts): baseline creation and top-up,
  including the case of a row that already exists without the Default team group.
- [`mapping-matching.test.ts`](../../packages/lib/server-only/directory-sync/mapping-matching.test.ts) and
  [`plan-directory-membership.test.ts`](../../packages/lib/server-only/directory-sync/plan-directory-membership.test.ts):
  matching rules and the planner's undecidable-data and baseline exclusions.

## Source references

- [`packages/lib/server-only/user/create-user.ts`](../../packages/lib/server-only/user/create-user.ts)
<!-- openwiki: broken internal link [../../packages/lib/server-only/directory-sync] file "../../packages/lib/server-only/directory-sync" does not exist. Fix the href or restore the target, then delete this comment. -->
- [`packages/lib/server-only/directory-sync/`](../../packages/lib/server-only/directory-sync) (apply, planning,
  matching, baseline, admin guards, CRUD)
- [`packages/lib/server-only/user/sync-google-directory.ts`](../../packages/lib/server-only/user/sync-google-directory.ts)
- [`packages/lib/server-only/google/directory-client.ts`](../../packages/lib/server-only/google/directory-client.ts)
- [`packages/lib/jobs/definitions/internal/directory-sync-sweep.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.ts)
- [`packages/auth/server/lib/utils/handle-oauth-callback-url.ts`](../../packages/auth/server/lib/utils/handle-oauth-callback-url.ts)
- [`packages/lib/constants/auth.ts`](../../packages/lib/constants/auth.ts) and
  [`packages/lib/constants/psd401.ts`](../../packages/lib/constants/psd401.ts)
- Related pages: [Data model](../architecture/data-model.md), [Jobs and PDF pipeline](../architecture/jobs-and-pdf-pipeline.md),
  [Teams and access](./teams-and-access.md), [Fork-specific changes](../fork/changes.md),
  [Deployment](../operations/deployment.md)
