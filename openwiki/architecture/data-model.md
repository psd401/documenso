---
type: Reference
title: Core Data Model
description: >
  Reference for the Prisma core entities (Envelope, EnvelopeItem, Recipient, Field, Folder,
  Organisation, Team, OrganisationClaim, ApiToken, BackgroundJob), their relations, and the
  invariants that break when persistence code changes without respecting them.
tags: [architecture, prisma, data-model, envelopes, folders, api-tokens, organisations, background-jobs]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-bab20d005838fdbaf575c006
    resource: repo://packages/ee/server-only/stripe/sync-stripe-customer-subscription.ts
  - id: openwiki-source-369a4f99bdfdd7dc77060572
    resource: repo://packages/lib/jobs/client/local.ts
  - id: openwiki-source-c78bd7860ccd246d244d25d3
    resource: repo://packages/lib/server-only/document/delete-document.ts
  - id: openwiki-source-80798cf7d806e1545922f0f2
    resource: repo://packages/lib/server-only/envelope-item/create-envelope-items.ts
  - id: openwiki-source-10ae673ebf888c27c6d2c8f9
    resource: repo://packages/lib/server-only/envelope/assert-envelope-mutable.ts
  - id: openwiki-source-deadd9e3ff63e18d4484cdc2
    resource: repo://packages/lib/server-only/envelope/create-envelope.ts
  - id: openwiki-source-88d1440164381829a53596eb
    resource: repo://packages/lib/server-only/envelope/find-envelopes.ts
  - id: openwiki-source-917a4c00a927bd5ca220e854
    resource: repo://packages/lib/server-only/envelope/increment-id.ts
  - id: openwiki-source-47887968f94f5b3989083e62
    resource: repo://packages/lib/server-only/envelope/orphan-envelopes.ts
  - id: openwiki-source-ef5e47d771902f7bcf11d306
    resource: repo://packages/lib/server-only/envelope/transfer-team-envelopes.ts
  - id: openwiki-source-5debe88d4774776be4974d52
    resource: repo://packages/lib/server-only/envelope/update-envelope.ts
  - id: openwiki-source-559ae75070a2ac8ec63d112e
    resource: repo://packages/lib/server-only/field/create-envelope-fields.ts
  - id: openwiki-source-7d6cbc7a0e1ccd07ce13e397
    resource: repo://packages/lib/server-only/folder/create-folder.ts
  - id: openwiki-source-524de592c619518670044f03
    resource: repo://packages/lib/server-only/folder/delete-folder.ts
  - id: openwiki-source-2b8f2f2e75f541b00d9154c9
    resource: repo://packages/lib/server-only/folder/update-folder.ts
  - id: openwiki-source-4344fbcfef2819c8c36d924f
    resource: repo://packages/lib/server-only/organisation/create-organisation.ts
  - id: openwiki-source-59f6e40d29d48852d8eae2be
    resource: repo://packages/lib/server-only/public-api/create-api-token.ts
  - id: openwiki-source-b5995e05be29f020ee9fd9ff
    resource: repo://packages/lib/server-only/public-api/get-api-token-by-token.ts
  - id: openwiki-source-cd20b879da1db484816d9912
    resource: repo://packages/lib/server-only/recipient/create-envelope-recipients.ts
  - id: openwiki-source-fde3343893e81f57020f8767
    resource: repo://packages/lib/server-only/recipient/delete-envelope-recipient.ts
  - id: openwiki-source-326cf14b022232a17759aa4b
    resource: repo://packages/lib/server-only/recipient/get-is-recipient-turn.ts
  - id: openwiki-source-4d4e58691ef6af2e7f3b3e33
    resource: repo://packages/lib/server-only/recipient/get-next-pending-recipient.ts
  - id: openwiki-source-c425034e04b476ab8b2f79e6
    resource: repo://packages/lib/server-only/team/create-team.ts
  - id: openwiki-source-7d54db585b07bf7ca712b922
    resource: repo://packages/lib/server-only/template/find-templates.ts
  - id: openwiki-source-9774282d7ec8e284da82d6c4
    resource: repo://packages/lib/utils/envelope.ts
  - id: openwiki-source-135f819a6f53a191aed598ba
    resource: repo://packages/lib/utils/folder-access.ts
  - id: openwiki-source-ca32b29014767553ba63e402
    resource: repo://packages/prisma/prisma-middleware.ts
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-83000382d64d6ed64d0f3127
    resource: repo://packages/trpc/server/admin-router/swap-organisation-subscription.ts
  - id: openwiki-source-bf2e9bfdec2087bdf2d72af3
    resource: repo://packages/trpc/server/team-router/delete-team.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Core data model

The authoritative schema is [`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma).
This page explains how the central models relate and which rules live in application code rather
than in the database. Identity and access rules (roles, team visibility, folder ACL semantics) are
covered in [identity/teams-and-access.md](../identity/teams-and-access.md); the background job runtime
is covered in [jobs-and-pdf-pipeline.md](./jobs-and-pdf-pipeline.md).

Many invariants below are enforced only by application code. The schema has few composite foreign
keys, so an agent that writes rows directly (scripts, seeds, new routes) can violate them without any
database error. Check the cited code path before adding a new writer.

## Entity map

```mermaid
erDiagram
    User ||--o{ Envelope : "created by"
    User |o--o{ ApiToken : "optional owner"
    Organisation ||--|| OrganisationClaim : "snapshot of plan limits"
    Organisation |o--o| Subscription : "billing state"
    Organisation ||--o{ Team : "owns"
    Team ||--o{ Folder : "contains"
    Folder |o--o{ Folder : "parent of"
    Team ||--o{ Envelope : "owns"
    Team ||--o{ ApiToken : "bound to"
    Folder |o--o{ Envelope : "holds"
    Envelope ||--|| DocumentMeta : "settings"
    Envelope ||--o{ EnvelopeItem : "packet of"
    EnvelopeItem ||--|| DocumentData : "stores PDF"
    Envelope ||--o{ Recipient : "is sent to"
    Envelope ||--o{ Field : "has"
    EnvelopeItem ||--o{ Field : "places"
    Recipient ||--o{ Field : "fills"
    BackgroundJob ||--o{ BackgroundJobTask : "runs"
```

Caption: relations among the core entities. Cardinality shows the foreign-key side; `|o` marks an optional side.

## Envelope: one model for documents and templates

`Envelope` ([schema](../../packages/prisma/schema.prisma)) is the umbrella row for both signing documents
and templates. The `type` column (`EnvelopeType`: `DOCUMENT` or `TEMPLATE`) discriminates them.
Template-only columns (`templateType`, `publicTitle`, `publicDescription`, `templateId`) sit on the same
row, and a template's public direct link is a 1:1 `TemplateDirectLink`. Do not add a parallel template
table without auditing every query that filters on `type`.

Status is the `DocumentStatus` enum: `DRAFT`, `PENDING`, `COMPLETED`, `REJECTED`, and `CANCELLED`.
`source` (`DocumentSource`) records whether the row came from a direct upload, a template, or a template
direct link. Templates carry `templateId` as a plain integer column with no relation to another table.

The legacy numeric identifiers are preserved through `secondaryId`, which is unique. Document
secondary ids look like `document_N` and template ids look like `template_N`, where N comes from the
`Counter` rows named `document` and `template`. The helpers in
[`packages/lib/utils/envelope.ts`](../../packages/lib/utils/envelope.ts) map between the two forms, so
code that accepts an API-facing id must map it rather than assume the primary key.

`folderId` is nullable and is cleared with `SetNull` when its folder is deleted. `teamId` and `userId`
cascade on delete. `userId` can be a delegated owner rather than the caller, because
`createEnvelope` substitutes the delegated owner when team settings allow it
([`create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts)).

## EnvelopeItem and DocumentData: a packet of PDFs

Each `Envelope` can own many `EnvelopeItem` rows. An item has a `title`, an integer `order`, and a 1:1
link to `DocumentData`, which holds the PDF payload (`S3_PATH`, `BYTES`, or `BYTES_64`).

Invariants:

- `order` is not unique in the database. Only `@@index([envelopeId])` exists on the item table. Callers
  that append items must compute order from the existing items. In `createEnvelope`, a missing order
  defaults to position plus one; in `UNSAFE_createEnvelopeItems`, new items are numbered after the last
  element of the `envelopeItems` array passed in, so that array must already be sorted by `order`
  ([`create-envelope-items.ts`](../../packages/lib/server-only/envelope-item/create-envelope-items.ts)).
- `documentDataId` is unique, so one `DocumentData` row backs at most one item. Deleting a
  `DocumentData` row cascades to its item. The relation runs the other way too: deleting an envelope
  removes its items but does not remove `DocumentData` rows, since no cascade is declared from item to
  payload in that direction.
- `detectedFields` stores AcroForm fields detected at upload time, pending review in the editor. It is
  advisory data and is not a `Field` row.

Upload normalisation and placeholder extraction happen before these rows are written; see
[jobs-and-pdf-pipeline.md](./jobs-and-pdf-pipeline.md).

## Recipients

`Recipient` belongs to one envelope and cascades with it. Three independent status axes exist:
`readStatus` (`ReadStatus`), `sendStatus` (`SendStatus`), and `signingStatus` (`SigningStatus`). The
`role` (`RecipientRole`) is `CC`, `SIGNER`, `VIEWER`, `APPROVER`, or `ASSISTANT`, and defaults to
`SIGNER`.

Invariants agents must preserve:

- **Tokens are not unique.** `token` is indexed but not declared `@unique`. The signing token is a
  `nanoid()` value generated per recipient at creation
  ([`create-envelope-recipients.ts`](../../packages/lib/server-only/recipient/create-envelope-recipients.ts)).
  Do not write queries that assume a single row per token without also constraining the envelope.
- **CC recipients never act.** A CC recipient is created already `SENT` and `SIGNED`. CC rows are
  skipped when computing whose turn it is and when selecting the next pending recipient.
- **`signingOrder` is a slot, not a position.** Recipients with equal `signingOrder` sign in parallel.
  A recipient may sign only after every non-CC recipient in a strictly earlier slot has signed. A null
  `signingOrder` is treated as last. This rule applies only when `DocumentMeta.signingOrder` is
  `SEQUENTIAL`; under `PARALLEL` the check always passes
  ([`get-is-recipient-turn.ts`](../../packages/lib/server-only/recipient/get-is-recipient-turn.ts)).
- **Recipients that have acted cannot be deleted or edited freely.** Deletion first asserts the envelope
  is not complete and that the recipient has no completed interaction through `canRecipientBeModified`
  ([`delete-envelope-recipient.ts`](../../packages/lib/server-only/recipient/delete-envelope-recipient.ts)).
  Deleting a recipient cascades to its fields.

## Fields

`Field` references three parents: `envelopeId`, `envelopeItemId` (which PDF inside the packet it sits on),
and `recipientId` (who fills it). Deleting any of the three cascades to the field. `type` is a `FieldType`
enum with twelve values: `SIGNATURE`, `FREE_SIGNATURE`, `INITIALS`, `NAME`, `EMAIL`, `DATE`, `TEXT`,
`NUMBER`, `RADIO`, `CHECKBOX`, `DROPDOWN`, and `CALCULATED`.

Invariants:

- **Ownership is application-enforced.** The schema has three independent foreign keys and no composite
  key tying `envelopeItemId` to `envelopeId`, and none tying `recipientId` to the envelope. The
  check lives in `createEnvelopeFields`: each field's item must be in the envelope's `envelopeItems`,
  and its recipient must be in the envelope's `recipients`
  ([`create-envelope-fields.ts`](../../packages/lib/server-only/field/create-envelope-fields.ts)).
  Any new writer must repeat both checks.
- **Positions are percentages.** `positionX`, `positionY`, `width`, and `height` are stored as
  percentages of the page with a top-left origin. Placeholder-based placement converts PDF point
  coordinates (bottom-left origin) into this format before writing.
- New fields are created only for recipients that pass the `canRecipientFieldsBeModified` check; once a
  recipient has interacted with the document, new fields for that recipient are rejected.

## Authoring lock for AES and QES envelopes

Envelopes whose `signatureLevel` is not `SES` are treated as TSP envelopes. For them,
`assertEnvelopeMutable` ([`assert-envelope-mutable.ts`](../../packages/lib/server-only/envelope/assert-envelope-mutable.ts))
allows mutations only while the envelope is `DRAFT`. `PENDING` raises `ENVELOPE_TSP_LOCKED`;
`COMPLETED`, `REJECTED`, and `CANCELLED` raise their own error codes. SES envelopes pass through
unchanged, and their terminal-state guards live in the individual routes.

The helper is designed to run twice on every authoring path:

1. A fast check on the pre-fetched snapshot, outside the transaction.
2. An authoritative check inside the transaction, passing `tx`, which re-reads the status to close the
   race with a concurrent send.

Watch out: the fast-check calls in the recipient, field, envelope-update, and delete-recipient
paths are written without `await`. Because the helper is `async`, a rejection from those calls is not
caught where they are made and does not stop the flow. The awaited in-transaction call is the one that
reliably blocks the write. When you add a route, await both calls, and never rely on the first alone.

Creation has its own gate: `createEnvelope` rejects AES or QES envelopes with `internalVersion` 1, and
rejects any `internalVersion` 1 envelope that does not have exactly one item
([`create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts)). Recipient roles are
also checked against the signature level.

## DocumentMeta and the audit trail

`DocumentMeta` is 1:1 with `Envelope` through a unique `documentMetaId`. It holds the subject, message,
timezone, date format, `signingOrder`, which signature input methods are allowed, distribution method,
email settings, expiration period, and reminder settings. Two rules matter:

- The `Envelope` side of this relation declares no `onDelete` action. Deleting an envelope does not
  cascade to its `DocumentMeta` row, so code that hard-deletes envelopes must clean up the metadata
  explicitly if it does not want orphan rows.
- `DocumentAuditLog` rows reference an envelope with `onDelete: SetNull`. Audit history therefore
  survives envelope deletion with a null `envelopeId`. The comment in
  [`delete-document.ts`](../../packages/lib/server-only/document/delete-document.ts) says audit logs are
  deleted along with the document; the schema does not do that. Trust the schema.

## Deletion and soft delete

Envelope deletion has two modes, chosen by status in `handleDocumentOwnerDelete`
([`delete-document.ts`](../../packages/lib/server-only/document/delete-document.ts)):

- **Completed** envelopes are soft-deleted by setting `deletedAt`.
- **Any other status** is hard-deleted, and the delete is guarded by `status != COMPLETED` in the `where`
  clause. Hard deletes cascade to items, recipients, fields, and attachments.

Listing queries filter on `deletedAt IS NULL`; `findEnvelopes` does so explicitly
([`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts)). Any new read path that
returns envelopes must do the same, or soft-deleted completed documents will reappear.

## Folders

`Folder` belongs to a user and a team, can nest under another folder through `parentId`, and has a
`type` of `DOCUMENT` or `TEMPLATE`. Its ACL fields (`visibility`, `allowedUserIds`, `allowedGroupIds`)
<!-- openwiki: broken internal link [../identity/teams-and-access.md#folder-access-control] heading anchor "folder-access-control" does not exist in "../identity/teams-and-access.md". Fix the href or restore the target, then delete this comment. -->
are described in [identity/teams-and-access.md](../identity/teams-and-access.md#folder-access-control).

Invariants:

- **Folder type must match.** A child folder must have the same `type` as its parent. The check is
  applied when creating a folder and when moving a folder
  ([`create-folder.ts`](../../packages/lib/server-only/folder/create-folder.ts),
  [`update-folder.ts`](../../packages/lib/server-only/folder/update-folder.ts)). An envelope may only be
  placed in a folder whose type matches its own: `TEMPLATE` for templates, `DOCUMENT` otherwise
  ([`create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts),
  [`update-envelope.ts`](../../packages/lib/server-only/envelope/update-envelope.ts)).
- **No cycles.** `updateFolder` rejects moving a folder into itself or into one of its descendants by
  walking up the parent chain.
- **Deleting a folder moves its envelopes to root.** Subfolders cascade; envelopes do not. Their
  `folderId` is set to null, so the envelopes survive at root level.
- **Omitted `folderId` means root only.** In `findEnvelopes`, an undefined `folderId` filters to
  `folderId IS NULL`, and a provided value filters to exactly that folder. Templates treat any falsy
  value as root, which means an empty string is root there but a literal filter in envelope listing.
  Pass `undefined` for root and never an empty string
  ([`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts),
  [`find-templates.ts`](../../packages/lib/server-only/template/find-templates.ts)).
- **Folder ACL is not applied to envelope listing.** Folder queries apply `buildFolderAccessFilter`,
  which honours the creator, per-user and per-group allow-lists, and role visibility. `findEnvelopes`
  applies only team visibility and owner checks. A user who cannot see a folder can still list its
  envelopes through envelope queries. Fixing this is a query change, not a schema change.

## Organisations, teams, and OrganisationClaim

`Organisation` owns teams, members, groups, and email configuration. It has exactly one
`OrganisationClaim` through a required unique foreign key, and at most one `Subscription` (unique per
organisation). `Team` belongs to exactly one organisation and carries a required unique
`teamGlobalSettingsId`.

`OrganisationClaim` holds the plan limits an organisation is currently entitled to: team, member,
envelope-item, and recipient counts; `flags`; document, email, and API rate-limit arrays; and quotas.
Its business fields have no database default, so every writer must supply them. The only builder is
`createOrganisationClaimUpsertData`, which copies the values from a `SubscriptionClaim`
([`create-organisation.ts`](../../packages/lib/server-only/organisation/create-organisation.ts)). Its
argument type is `Omit<...>` on the generated create input, so adding a column to the claim without
updating the builder fails type checking.

The claim is a snapshot, not a live reference. `originalSubscriptionClaimId` records which template it
was copied from. Subscription sync rewrites the snapshot when the Stripe price maps to a different claim
([`sync-stripe-customer-subscription.ts`](../../packages/ee/server-only/stripe/sync-stripe-customer-subscription.ts)),
and the admin swap path does the same. Changing a plan therefore requires updating the claim, not only
the subscription.

`Organisation.type` migrates from `PERSONAL` to `ORGANISATION` when a non-individual, non-free claim is
applied. It is never demoted back.

Team settings are created together with the team in `createTeam`
([`create-team.ts`](../../packages/lib/server-only/team/create-team.ts)). `packages/prisma/prisma-middleware.ts`
also contains a hook that creates team settings on `Team` create, but nothing registers it, and it writes
a `teamId` field that `TeamGlobalSettings` does not declare. Do not rely on it, and do not wire it up
without fixing that mismatch.

## ApiToken

`ApiToken` has a required `teamId` and an optional `userId`. Each token is bound to exactly one team.
A token with a null `userId` acts as the organisation owner at authentication time ([`get-api-token-by-token.ts`](../../packages/lib/server-only/public-api/get-api-token-by-token.ts)).

Invariants:

- **Only the hash is stored.** `createApiToken` generates a random `api_` value, stores its hash in the
  unique `token` column, and returns the plaintext once. Lookups hash the incoming value before querying.
  A plaintext token cannot be recovered from the database.
- **Creation requires team management rights.** The creator must hold `MANAGE_TEAM` on the team.
- **Validation happens on every use.** Authentication rejects a token whose user or organisation owner
  is disabled, rejects an expired token, and enforces organisation API rate limits unless the caller
  bypasses them. The `algorithm` column defaults to `SHA512`; `createApiToken` does not set it.

## BackgroundJob

`BackgroundJob` records one run of a registered job definition, with `jobId`, `name`, and `version` taken
from the definition, a JSON `payload`, `retried` and `maxRetries` (default 3), and timestamps.
`BackgroundJobTask` rows cascade from it and track sub-steps with their own status and retry counters.

The lifecycle is driven by conditional updates in the local job runner
([`local.ts`](../../packages/lib/jobs/client/local.ts)). Triggering creates a `PENDING` row. The handler
claims it with an update whose `where` requires `PENDING`, moving it to `PROCESSING`. Success sets
`COMPLETED`. A failure either returns the row to `PENDING` with `retried` incremented, for another
attempt, or sets `FAILED` once retries are exhausted. Because the claim update is conditional on `PENDING`, a
duplicate delivery cannot re-claim a row that has already left `PENDING`. Keep that guard when changing the runner.

## Team deletion: transfer versus orphan

Deleting a team goes through the `delete-team` tRPC route, which chooses one of two paths
([`delete-team.ts`](../../packages/trpc/server/team-router/delete-team.ts)).

- **With a transfer target**, `transferTeamEnvelopes` updates only `teamId` on the source team's envelopes.
  `userId` and `folderId` are not rewritten, so envelopes keep a `folderId` that points at a folder in the
  source team. The folder cannot follow, because `deleteTeam` then removes the team, cascading its
  folders and clearing each affected envelope's `folderId`. Between those two steps the rows are
  inconsistent. Do not add a read that depends on that intermediate state.
- **Without a transfer target**, `orphanEnvelopes` reassigns `PENDING`, `REJECTED`, and `COMPLETED`
  documents to the deleted-account service account (first marking any not already deleted as deleted), and then hard-deletes every remaining envelope in
  the team, including drafts, cancelled documents, and templates
  ([`orphan-envelopes.ts`](../../packages/lib/server-only/envelope/orphan-envelopes.ts)).

## Focused tests

Behaviour described here is exercised most directly by:

- [`find-envelopes.spec.ts`](../../packages/app-tests/e2e/api/v2/find-envelopes.spec.ts), for listing and filtering.
- [`team-account-folders.spec.ts`](../../packages/app-tests/e2e/folders/team-account-folders.spec.ts) and
  [`group-folder-access.spec.ts`](../../packages/app-tests/e2e/folders/group-folder-access.spec.ts), for folder behaviour and ACL.
- [`envelope-recipient-cc-order.spec.ts`](../../packages/app-tests/e2e/envelope-editor-v2/envelope-recipient-cc-order.spec.ts), for CC recipients and ordering.
- [`recipients.test.ts`](../../packages/lib/utils/recipients.test.ts), for recipient helper utilities.
- [`merge-teams.test.ts`](../../packages/lib/server-only/team/merge-teams.test.ts), for team-level data movement.

There is no focused unit test for `assertEnvelopeMutable` or for the folder type-matching rule, so changes
to those invariants should add one.

## Source references

- Schema: [`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma)
- Envelope creation: [`create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts)
- Item creation: [`create-envelope-items.ts`](../../packages/lib/server-only/envelope-item/create-envelope-items.ts)
- Envelope listing: [`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts), and the UI-facing
  [`find-documents.ts`](../../packages/lib/server-only/document/find-documents.ts), which has additional recipient-match logic described in [identity/teams-and-access.md](../identity/teams-and-access.md)
- API tokens: [`create-api-token.ts`](../../packages/lib/server-only/public-api/create-api-token.ts), [`get-api-token-by-token.ts`](../../packages/lib/server-only/public-api/get-api-token-by-token.ts)
- Integrations that consume these models: [integrations/api-and-n8n.md](../integrations/api-and-n8n.md)
