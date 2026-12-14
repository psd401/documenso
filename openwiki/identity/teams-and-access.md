---
type: Reference
title: Teams, Organisations, and Access Control
description: >
  How organisations, teams, groups, and roles decide what users can see and do: the x-team-id header, tRPC middleware
  versus in-procedure and service checks, team-scoped and system-admin cross-team access, document and folder
  visibility, the team merge feature, and self-hosted enterprise limits.
tags: [identity, teams, organisations, access-control, roles, visibility, team-merge]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-5c6bd0b2817f66a6938e4ae1
    resource: repo://apps/remix/app/components/dialogs/team-merge-dialog.tsx
  - id: openwiki-source-3095981733c171a05eff2274
    resource: repo://apps/remix/app/routes/_authenticated%2B/o.%24orgUrl.settings.teams.tsx
  - id: openwiki-source-9287f9acd2780fccdd5e35e6
    resource: repo://packages/app-tests/e2e/api/v2/find-envelopes.spec.ts
  - id: openwiki-source-252285a898cac9f89198e986
    resource: repo://packages/app-tests/e2e/teams/manage-team.spec.ts
  - id: openwiki-source-9dd01c65af1345b89539f634
    resource: repo://packages/ee/server-only/limits/constants.ts
  - id: openwiki-source-33e045d5ab048f44155c618f
    resource: repo://packages/ee/server-only/limits/handler.ts
  - id: openwiki-source-d260ccc93b33d1c48d12f426
    resource: repo://packages/ee/server-only/limits/server.ts
  - id: openwiki-source-43f130542a642e71770a425c
    resource: repo://packages/lib/constants/organisations.ts
  - id: openwiki-source-561a7d4da994b5103434c976
    resource: repo://packages/lib/constants/psd401.ts
  - id: openwiki-source-eed86cdd217f07b2365667ec
    resource: repo://packages/lib/constants/teams.ts
  - id: openwiki-source-f0802b948ca8096c17ff9156
    resource: repo://packages/lib/server-only/document/find-documents.ts
  - id: openwiki-source-7a5629665ff0485b2445e4ac
    resource: repo://packages/lib/server-only/document/get-stats.ts
  - id: openwiki-source-88d1440164381829a53596eb
    resource: repo://packages/lib/server-only/envelope/find-envelopes.ts
  - id: openwiki-source-8102b66931a9f299023d03f5
    resource: repo://packages/lib/server-only/folder/find-folders.ts
  - id: openwiki-source-e14e9f09bc320ab9788dc3de
    resource: repo://packages/lib/server-only/folder/get-folder-by-id.ts
  - id: openwiki-source-2b8f2f2e75f541b00d9154c9
    resource: repo://packages/lib/server-only/folder/update-folder.ts
  - id: openwiki-source-c7acc7fe0c72f69bf8751a11
    resource: repo://packages/lib/server-only/organisation/accept-organisation-invitation.ts
  - id: openwiki-source-4344fbcfef2819c8c36d924f
    resource: repo://packages/lib/server-only/organisation/create-organisation.ts
  - id: openwiki-source-c425034e04b476ab8b2f79e6
    resource: repo://packages/lib/server-only/team/create-team.ts
  - id: openwiki-source-2d0db60bd84026c152a6ea8d
    resource: repo://packages/lib/server-only/team/delete-team.ts
  - id: openwiki-source-6ec486ede82dcd79d3f3ec7c
    resource: repo://packages/lib/server-only/team/get-team.ts
  - id: openwiki-source-f9a216de854d586db3672833
    resource: repo://packages/lib/server-only/team/merge-teams.test.ts
  - id: openwiki-source-a84b31e3d93a3380d9abc546
    resource: repo://packages/lib/server-only/team/merge-teams.ts
  - id: openwiki-source-135f819a6f53a191aed598ba
    resource: repo://packages/lib/utils/folder-access.ts
  - id: openwiki-source-039e28887745c0fa7ecf841f
    resource: repo://packages/lib/utils/is-admin.ts
  - id: openwiki-source-b2a34687ab36ff43a1bf2629
    resource: repo://packages/lib/utils/organisations.ts
  - id: openwiki-source-dab125be2e5297fb966354b3
    resource: repo://packages/lib/utils/teams.ts
  - id: openwiki-source-b2a02e77de1ca89d554fb398
    resource: repo://packages/prisma/migrations/20240221055920_support_team_tokens/migration.sql
  - id: openwiki-source-80daf25cf29cfcd3150bf8e0
    resource: repo://packages/prisma/migrations/20240227023747_add_team_webhooks/migration.sql
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-1b95ae00cbc870ee2d8df658
    resource: repo://packages/trpc/client/index.ts
  - id: openwiki-source-a58e82af2806c7e50c040da0
    resource: repo://packages/trpc/server/admin-router/delete-organisation-member.ts
  - id: openwiki-source-b28123246854563025a405a2
    resource: repo://packages/trpc/server/admin-router/delete-team-member.ts
  - id: openwiki-source-4cfe40eecae24e674f43dde7
    resource: repo://packages/trpc/server/admin-router/find-user-teams.ts
  - id: openwiki-source-9f5d6c0c5f33afc50a283bf3
    resource: repo://packages/trpc/server/admin-router/router.ts
  - id: openwiki-source-ad234c894bdafa462eee028a
    resource: repo://packages/trpc/server/admin-router/update-organisation-member-role.ts
  - id: openwiki-source-a99206a8e74fc28b082d30e3
    resource: repo://packages/trpc/server/context.ts
  - id: openwiki-source-2fe9a4bbc2579394dce7cc51
    resource: repo://packages/trpc/server/document-router/create-document.ts
  - id: openwiki-source-44d5cc5970555672b182ac98
    resource: repo://packages/trpc/server/organisation-router/create-organisation.ts
  - id: openwiki-source-218418024b02c3395cc775fb
    resource: repo://packages/trpc/server/organisation-router/update-organisation-members.ts
  - id: openwiki-source-69fffe6ab1ef64ac1c371ecf
    resource: repo://packages/trpc/server/team-router/delete-team-member.ts
  - id: openwiki-source-98175289606a5479bff8fd32
    resource: repo://packages/trpc/server/team-router/merge-teams-preview.ts
  - id: openwiki-source-237f4dec76b6cffa98115c92
    resource: repo://packages/trpc/server/team-router/merge-teams.ts
  - id: openwiki-source-4de6e31076a24650db96b69d
    resource: repo://packages/trpc/server/team-router/router.ts
  - id: openwiki-source-223b94d742b2c78c6d270955
    resource: repo://packages/trpc/server/template-router/router.ts
  - id: openwiki-source-15b2f7706d0c12f68dc31709
    resource: repo://packages/trpc/server/trpc.ts
  - id: openwiki-source-18363eb8e8ecccbc4883e6a5
    resource: repo://packages/trpc/server/webhook-router/router.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Teams, organisations, and access control

Access in this fork is decided in three layers. The first is tRPC middleware, which authenticates the caller, rejects
disabled users, and gates system-admin procedures. The second is route handlers and service functions, which check
organisation and team roles by building Prisma where-clauses from membership rows. The third is list and visibility
filters, which decide which documents and folders a caller can see. The `x-team-id` header only selects a team
context. It never grants membership by itself.

How users get into an organisation (invites, the PSD401 baseline, and Google sign-in) is covered in
[Google SSO, Auto-Join, and Directory Sync](sso-and-provisioning.md). This page starts where membership exists.

## Entities and membership

Schema: [`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma).

- **Organisation** is the top-level tenant. PSD401 is one organisation, with its id hardcoded as
  `org_psd401district` in [`packages/lib/constants/psd401.ts`](../../packages/lib/constants/psd401.ts).
- **OrganisationMember** joins a `User` to an `Organisation`. A user has at most one member row per organisation.
- **OrganisationGroup** is a named group in an organisation. Its `type` is `INTERNAL_ORGANISATION`, `INTERNAL_TEAM`, or
  `CUSTOM`, and it carries an `organisationRole`. Internal groups are created automatically. `CUSTOM` groups are
  admin-created, for example per-building groups for a multi-site team.
- **OrganisationGroupMember** joins a member to a group, unique per pair. Directory sync and invite acceptance write
  these rows.
- **TeamGroup** links an `OrganisationGroup` to a `Team` with a `teamRole`, unique per `(teamId, organisationGroupId)`.
  This is the only path from organisation group membership to team access. The mapping rules are in the
  [SSO page](sso-and-provisioning.md#mappings-schema-and-admin-surface).

Roles come in three enums:

| Scope | Enum | Values | Meaning |
| --- | --- | --- | --- |
| System | `Role` | `ADMIN`, `USER` | Platform-wide admin flag on `User.roles`. |
| Organisation | `OrganisationMemberRole` | `ADMIN`, `MANAGER`, `MEMBER` | Derived from the organisation groups a member belongs to. |
| Team | `TeamMemberRole` | `ADMIN`, `MANAGER`, `MEMBER` | Derived from the `TeamGroup` rows reachable through the member's groups. |

A member's organisation role is the highest `organisationRole` among their groups, computed by
`getHighestOrganisationRoleInGroup`. A member's team role is the highest `teamRole` among matching `TeamGroup` rows,
defaulting to `MEMBER`, computed by `getHighestTeamRoleInGroup`. Both helpers are in
[`packages/lib/utils/organisations.ts`](../../packages/lib/utils/organisations.ts) and
[`packages/lib/utils/teams.ts`](../../packages/lib/utils/teams.ts).

Permission maps:

| Action | Allowed roles | Source |
| --- | --- | --- |
| `MANAGE_ORGANISATION` (organisation) | `ADMIN`, `MANAGER` | [`constants/organisations.ts`](../../packages/lib/constants/organisations.ts) |
| `DELETE_ORGANISATION`, `MANAGE_BILLING` (organisation) | `ADMIN` | same file |
| `MANAGE_TEAM` (team) | `ADMIN`, `MANAGER` | [`constants/teams.ts`](../../packages/lib/constants/teams.ts) |
| `DELETE_TEAM` (team) | `ADMIN` | same file |

Two details matter when changing checks. An organisation-level check (`buildOrganisationWhereQuery`) matches an
`organisationRole` on any group the member belongs to. It does not restrict the match to `INTERNAL_ORGANISATION`
groups. By contrast, `update-organisation-members` requires exactly one `INTERNAL_ORGANISATION` group to derive the
caller's role. Also, a team role is never inherited from an organisation role at read time. It comes from `TeamGroup`
rows.

`createTeam` seeds those rows. It attaches the organisation's `INTERNAL_ORGANISATION` groups to the new team. Organisation
`ADMIN` and `MANAGER` groups always become team `ADMIN` links. Organisation `MEMBER` groups are attached only when
`inheritMembers` is set. The caller must hold `MANAGE_ORGANISATION`. Each new team also gets its own `INTERNAL_TEAM`
groups.

## How a request is resolved

The sequence below shows how a tRPC call gets its team context and where each check runs.

```mermaid
sequenceDiagram
  participant Client
  participant Ctx as Trpc Context
  participant Mw as Auth Middleware
  participant Proc as Route Handler
  participant Svc as Service Function
  participant DB as Prisma
  Client->>Ctx: request with optional x-team-id header
  Ctx->>Mw: teamId parsed to number or undefined
  alt API token presented
    Mw->>Mw: teamId replaced by token teamId and header ignored
  else session cookie
    Mw->>Mw: teamId kept or set to -1 when absent
  end
  Mw->>Mw: reject missing session and disabled users
  Mw->>Proc: user and teamId in context
  Proc->>Svc: input ids plus user id
  Svc->>DB: where-clause with membership and role filter
  DB-->>Svc: matching row or nothing
  Svc-->>Proc: data or NOT_FOUND or UNAUTHORIZED
```

Caption: request flow from the `x-team-id` header through tRPC middleware to the membership-scoped database query.

### The `x-team-id` header

[`createTrpcContext`](../../packages/trpc/server/context.ts) reads the header and coerces it to a number. A missing or
non-numeric value becomes `undefined` rather than an error. Then the header is used according to the auth path:

- **Session calls** (`authenticatedProcedure`): `ctx.teamId` is the header value, or `-1` when the header is absent.
  The `-1` matches no team, so the query returns nothing.
- **API token calls**: the middleware replaces `teamId` with the token's own `teamId`. The header is ignored.
- **`maybeAuthenticatedProcedure`**: the header value passes through unchanged. The API-token path replaces it the same
  way.

The header is a context hint, not a grant. Team-scoped reads and writes resolve the team with
`buildTeamWhereQuery`, which requires a `TeamGroup` reachable from one of the caller's organisation group memberships.
The e2e suite checks this: a user who spoofs `x-team-id` to a team they do not belong to gets a 404 from
`envelope.find`
([find-envelopes spec](../../packages/app-tests/e2e/api/v2/find-envelopes.spec.ts)). Team-scoped routes in
`team-router` take `teamId` in their input and do not read `ctx.teamId`. The envelope and webhook routers do read it.

The tRPC client adds the header from `op.context.teamId`
([`packages/trpc/client/index.ts`](../../packages/trpc/client/index.ts)). The enterprise limits endpoint is different,
as described below.

## Enforcement: middleware versus procedures and services

The table separates checks run by tRPC middleware from checks run inside route handlers or library functions. Only the
first group is shared by every procedure.

| Check | Where it runs | Notes |
| --- | --- | --- |
| Session or API token present | `authenticatedMiddleware`, `maybeAuthenticatedMiddleware` (middleware) | Missing session on `authenticatedProcedure` returns `UNAUTHORIZED`. |
| User not disabled | all three auth middlewares (middleware) | Also applied in `adminMiddleware`. |
| Disabled session on optional routes | `maybeAuthenticatedMiddleware` (middleware) | Downgraded to anonymous. A disabled API-token user is rejected. |
| System admin (`User.roles` has `ADMIN`) | `adminMiddleware` (middleware) | Every `adminProcedure` route. |
| Organisation role (`MANAGE_ORGANISATION`, `DELETE_ORGANISATION`) | `buildOrganisationWhereQuery` in the route body or library function | Not in middleware. |
| Team role (`MANAGE_TEAM`, `DELETE_TEAM`) and team membership | `buildTeamWhereQuery` in the route body or library function | Not in middleware. |
| Hierarchy (caller may not change a higher role) | `isOrganisationRoleWithinUserHierarchy` or `isTeamRoleWithinUserHierarchy` in the route body | Not in middleware. |
| Document and envelope visibility | Where-clauses in `findEnvelopes` and `findDocuments` | Service-level. |
| Folder allow-lists | `buildFolderAccessFilter` in folder services | Service-level. |
| Organisation creation on the self-hosted build | `create-organisation` route body | Not in the library function. |

Any new procedure that needs role-based access must add the check in its own body or service. The middleware will not
do it for you.

## Admin-level cross-team access

`adminProcedure` checks that a session user exists, that the user is not disabled, and that `isAdmin(user)` is true.
`isAdmin` checks the system `Role.ADMIN` flag on `User.roles`. It does not look at organisation or team membership
([`packages/lib/utils/is-admin.ts`](../../packages/lib/utils/is-admin.ts)). A system admin is therefore not
automatically an organisation admin, and an organisation admin is not a system admin.

Every route in [`admin-router`](../../packages/trpc/server/admin-router/router.ts) is built on `adminProcedure`. The
admin surface covers organisations (find, get, create, update, delete, subscription swap and sync, stats), organisation
members (promote to owner, update role, delete), teams (get, and removing a team member), users (get, create, update,
enable, disable, delete), and directory mappings. Admin reads can address any organisation, team, or user id. For
example, `findUserTeams` lists every team a given user belongs to through `TeamGroup` links. Admin routes do not check
organisation membership.

Admin removal paths preserve content. `deleteAdminTeamMember` reassigns the member's envelopes in that team to the
organisation owner before deleting the `OrganisationGroupMember` link. It refuses members who are not directly assigned
to the team. `deleteAdminOrganisationMember` does the same across all teams in the organisation, refuses to remove the
owner, and then queues organisation seat-sync and member-left email jobs. The role-update admin procedure documents that
admin privileges bypass normal hierarchy restrictions.

## Organisation and team role operations

Non-admin organisation and team operations apply role rules in their bodies:

- `updateOrganisationMember` requires `MANAGE_ORGANISATION`, refuses to change the owner, refuses to change a member
  whose role is above the caller's, and refuses to assign a role above the caller's.
- `deleteTeamMember` requires `MANAGE_TEAM`, and it refuses to remove a member whose team role is higher than the
  caller's. When the member does not have exactly one internal team group, it logs an error and still removes the
  member's link from the first group. Before removal, it reassigns the member's envelopes in that team to the
  organisation owner.
- `createOrganisationGroup` and `updateOrganisationGroup` apply the same hierarchy check to the role a group is given.
- Accepting an organisation invite adds the member to the `INTERNAL_ORGANISATION` group whose `organisationRole`
  equals the invited role, as implemented in
  [`accept-organisation-invitation.ts`](../../packages/lib/server-only/organisation/accept-organisation-invitation.ts).

## Document and folder visibility

Each team has a role-to-visibility map, `TEAM_DOCUMENT_VISIBILITY_MAP`, in
[`packages/lib/constants/teams.ts`](../../packages/lib/constants/teams.ts):

```
ADMIN:   [ADMIN, MANAGER_AND_ABOVE, EVERYONE]
MANAGER: [MANAGER_AND_ABOVE, EVERYONE]
MEMBER:  [EVERYONE]
```

Team-level visibility defaults live in `TeamGlobalSettings`, where `null` inherits the organisation value through
`extractDerivedTeamSettings`. Each envelope and folder carries its own `visibility`, defaulting to `EVERYONE`.

Two document listing paths treat recipients differently. The flowchart shows the API path.

```mermaid
flowchart TD
  A["Envelope in team listing"] --> B{"Visibility allowed for team role"}
  B -- yes --> C["Visible"]
  B -- no --> D{"Caller is envelope owner"}
  D -- yes --> C
  D -- no --> E["Hidden in findEnvelopes"]
  E --> F["findDocuments UI adds recipient-email branch"]
```

Caption: visibility decision in `findEnvelopes`, with the extra recipient branch that only the UI path `findDocuments`
applies.

`findEnvelopes`, which backs the API, shows an envelope only when its visibility is in the caller's role threshold or
the caller owns it. Being a recipient does not widen access. The team-email sender and recipient branches apply only
when the team has a team email configured
([`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts)). The UI query `findDocuments` adds a
`recipientExists` branch on the caller's email to its visibility filter
([`find-documents.ts`](../../packages/lib/server-only/document/find-documents.ts)).

Folders have their own allow-lists. `Folder` carries `visibility`, `allowedUserIds`, and `allowedGroupIds`
([schema](../../packages/prisma/schema.prisma)). `buildFolderAccessFilter` in
[`folder-access.ts`](../../packages/lib/utils/folder-access.ts) grants team `ADMIN`s a plain visibility-tier filter
with no allow-list check. Everyone else sees a folder when it has no allow-lists and its visibility is within their
tier, or when they are on `allowedUserIds`, own the folder, or belong to a group in `allowedGroupIds`. The filter is
applied to folder listing and lookup: `find-folders`, `find-folders-internal`, `get-folder-by-id`,
`get-folder-breadcrumbs`, `update-folder`, and `delete-folder` under
[`packages/lib/server-only/folder/`](../../packages/lib/server-only/folder/).

**Known gap, verified in current source.** Folder allow-lists are not applied to the envelopes inside a folder.
`findEnvelopes` filters by `Envelope.folderId` and `Envelope.visibility` only. `findDocuments` and `getStats` do the
same. A user who cannot browse a folder can still list its envelopes through these paths if the envelope's visibility
tier admits them and they know the folder id. Treat this as an open access-control issue for any change that relies
on folder allow-lists.

## Team merge

Team merge lets an organisation admin or manager merge one or more source teams into a destination team, which can be
an existing team or a new one. It is implemented in code. The plan in
[`docs/superpowers/plans/2026-04-29-team-merge.md`](../../docs/superpowers/plans/2026-04-29-team-merge.md) is a
design and task record. It was used for comparison only, and the referenced spec document was not reviewed.

Code path:

- Routes `team.mergePreview` and `team.merge` are `authenticatedProcedure` calls in
  [`team-router/merge-teams-preview.ts`](../../packages/trpc/server/team-router/merge-teams-preview.ts) and
  [`team-router/merge-teams.ts`](../../packages/trpc/server/team-router/merge-teams.ts). Neither route checks a role
  itself. The `MANAGE_ORGANISATION` check happens in the library functions. This differs from the plan's
  description of the routes.
- `mergeTeams` runs in one `$transaction` with a 30-second timeout
  ([`packages/lib/server-only/team/merge-teams.ts`](../../packages/lib/server-only/team/merge-teams.ts)). It checks
  `MANAGE_ORGANISATION`, checks that every source team belongs to the organisation, and resolves the destination. For an
  existing destination it locks the row. For a new destination it creates the team and its global settings.
- Inside the transaction, envelopes and folders are reparented to the destination. Non-`INTERNAL_TEAM` organisation
  groups from the sources are attached to the destination with `teamRole` set to `MEMBER`, skipping groups that are
  already attached. Source teams are then deleted, along with their `TeamGlobalSettings` rows. Finally, orphaned
  `INTERNAL_TEAM` organisation groups are deleted.
- `mergeTeamsPreview` runs the same organisation and source checks without writing. `getMergeImpact` counts documents,
  templates, folders, and new member groups under `moving`. It counts webhooks, API tokens, team emails, and team
  settings under `discarding`.

Implications:

- Source team roles are not carried over. Every consolidated group lands on the destination as `MEMBER`, so a
  source-team `ADMIN` group loses its admin role after the merge.
- Webhooks, API tokens, and team emails of the source teams are discarded through cascade deletes. Integrations that
  authenticated with a source team's API token stop working. See [API and n8n integrations](../integrations/api-and-n8n.md).
- The final cleanup step deletes every `INTERNAL_TEAM` organisation group that has no team links. The query has no
  `organisationId` filter. The equivalent cleanup in `deleteTeam` is scoped to the team's organisation. Whether this
  affects other organisations was not tested here, and it should be fixed or confirmed before the feature is relied on.
- The unit tests in [`merge-teams.test.ts`](../../packages/lib/server-only/team/merge-teams.test.ts) use mocked Prisma
  and cover impact counting, deduplication, organisation validation, and the empty-destination rejection. The
  `app-tests` e2e team folder has no merge spec. Manual QA steps in the plan were not verified.
- The UI is wired into the organisation teams settings route through
  [`team-merge-dialog.tsx`](../../apps/remix/app/components/dialogs/team-merge-dialog.tsx).

## Enterprise limits

Limits are resolved in [`packages/ee/server-only/limits/server.ts`](../../packages/ee/server-only/limits/server.ts).
In this self-hosted build, `getServerLimits` ignores the user and team and returns `SELFHOSTED_PLAN_LIMITS`, which sets
documents, recipients, and direct templates to unlimited. The same server function is called from the document,
envelope, template, and API v1 paths to compute `remaining`. A paid or free plan would require changing that function,
not only the constants. The limits HTTP handler reads a `team-id` header, not `x-team-id`, and rejects requests without
a numeric team id
([`handler.ts`](../../packages/ee/server-only/limits/handler.ts)).

## Known gaps and risks

- Folder allow-lists do not gate envelopes inside a folder (see Document and folder visibility).
- Team merge demotes consolidated source groups to `MEMBER` and runs an unscoped orphan-group cleanup (see Team merge).
- Organisation-level permission checks accept an `organisationRole` from any group, while some update paths assume a
  single `INTERNAL_ORGANISATION` role. Keep the two in mind when adding a role-based check.
- Admin routes bypass organisation and team hierarchy by design. Changes there are high impact.
- The limits endpoint and the tRPC context use different team headers.

## Focused tests

- [`find-envelopes.spec.ts`](../../packages/app-tests/e2e/api/v2/find-envelopes.spec.ts) and
  [`find-documents.spec.ts`](../../packages/app-tests/e2e/api/v2/find-documents.spec.ts): `x-team-id` spoofing and
  positive controls.
- [`test-unauthorized-api-access.spec.ts`](../../packages/app-tests/e2e/api/v2/test-unauthorized-api-access.spec.ts):
  manipulated `x-team-id` across teams.
- [`organisation-permission-hierarchy.spec.ts`](../../packages/app-tests/e2e/organisations/organisation-permission-hierarchy.spec.ts):
  organisation role hierarchy.
- [`team-members.spec.ts`](../../packages/app-tests/e2e/teams/team-members.spec.ts) and
  [`team-groups.spec.ts`](../../packages/app-tests/e2e/teams/team-groups.spec.ts): team roles and group membership.
- [`merge-teams.test.ts`](../../packages/lib/server-only/team/merge-teams.test.ts): merge impact and validation.

## Related pages

- [Google SSO, Auto-Join, and Directory Sync](sso-and-provisioning.md): how users join organisations and receive team groups.
- [Data model](../architecture/data-model.md): the Prisma entities summarised above.
- [Fork changes](../fork/changes.md): why billing-gated organisation creation and the self-hosted limits differ from upstream.
- [API and n8n integrations](../integrations/api-and-n8n.md): API token scoping by team.
