---
type: Reference
title: Envelopes, Documents, and Templates Data Model
description: >
  The Envelope/EnvelopeItem model that underlies both documents and
  templates, plus recipients, fields, folders, and the organisation, team,
  and user ownership relations that matter for safe schema changes.
tags: [architecture, prisma, data-model, envelopes]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-21T08:13:13.310Z
sources:
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-c78bd7860ccd246d244d25d3
    resource: repo://packages/lib/server-only/document/delete-document.ts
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
  - id: openwiki-source-135f819a6f53a191aed598ba
    resource: repo://packages/lib/utils/folder-access.ts
  - id: openwiki-source-51a26e47c590e0b196b75f66
    resource: repo://packages/prisma/migrations/20250917042725_remove_recipient_unique_email_constraints/migration.sql
  - id: openwiki-source-e6c3584c762990e3b1ad57d7
    resource: repo://packages/prisma/migrations/20250918070645_add_envelopes/migration.sql
  - id: openwiki-source-68e825514a683b6fd9460363
    resource: repo://packages/prisma/migrations/20260408052212_add_set_null_for_audit_log_foreign_key/migration.sql
  - id: openwiki-source-0577340d3cd06ac8abe52c6e
    resource: repo://packages/prisma/package.json
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-5fa0b6bcbf2839d6d3ff6085
    resource: repo://packages/prisma/seed-database.ts
  - id: openwiki-source-8c06247b768267cc2fa8d1c5
    resource: repo://packages/prisma/seed/initial-seed.ts
  - id: openwiki-source-2969dd127f630f6f63ae5820
    resource: repo://packages/prisma/seed/medium-account-seed.ts
  - id: openwiki-source-89129c95f493ea7181951c9f
    resource: repo://packages/trpc/server/envelope-router/set-envelope-fields.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-21T08:13:13.310Z" }
---

# Envelopes, documents, and templates data model

The persistence model for signing workflows lives in
[`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma). This page covers
the core models only: `Envelope`, `EnvelopeItem`, `Recipient`, `Field`, `Folder`, and
the ownership relations to `User`, `Team`, and `Organisation`. Identity and access
rules are described in [Teams and Access](../identity/teams-and-access.md). The
background jobs and PDF handling that consume these rows are described in
[Jobs and PDF Pipeline](./jobs-and-pdf-pipeline.md).

## Core entity relationships

```mermaid
erDiagram
    Organisation ||--o{ Team : owns
    User ||--o{ Organisation : owns
    User ||--o{ Folder : owns
    Team ||--o{ Folder : contains
    Folder |o--o{ Folder : nests
    Folder |o--o{ Envelope : holds
    Team ||--o{ Envelope : owns
    User ||--o{ Envelope : creates
    Envelope ||--|| DocumentMeta : configures
    Envelope ||--o{ EnvelopeItem : packs
    EnvelopeItem ||--|| DocumentData : stores
    Envelope ||--o{ Recipient : addresses
    Envelope ||--o{ Field : places
    EnvelopeItem ||--o{ Field : hosts
    Recipient ||--o{ Field : fills
    Field ||--o| Signature : captures
    Envelope |o--o{ DocumentAuditLog : logs
```

The diagram shows the relations that matter for schema changes. Each `Field` has three
foreign keys (`envelopeId`, `envelopeItemId`, `recipientId`), and the schema does not
add a composite constraint that ties the item to the envelope. Keeping those three
consistent is the caller's responsibility; the create path sets them from the same
envelope (see below).

## Envelope is the umbrella for documents and templates

`Envelope` (schema.prisma:443-508) is one model for both documents and templates. The
`type: EnvelopeType` enum (`DOCUMENT | TEMPLATE`) distinguishes them. Template-specific
columns (`templateType`, `publicTitle`, `publicDescription`, `directLink`, `templateId`)
sit on the same table, and there is no separate `Template` model. The migration
[`20250918070645_add_envelopes`](../../packages/prisma/migrations/20250918070645_add_envelopes/migration.sql)
dropped the old `Document` and `Template` tables and moved their foreign keys onto
`Envelope`.

Common columns include:

- `status: DocumentStatus` (`DRAFT | PENDING | COMPLETED | REJECTED | CANCELLED`).
- `source: DocumentSource` (`DOCUMENT | TEMPLATE | TEMPLATE_DIRECT_LINK`).
- `scheduledAt`, indexed, for drafts that the scheduled-send flow sends automatically.
- `signatureLevel`, `authOptions`, `formValues`, and `visibility`.
- `deletedAt`, used for soft deletion (see [Lifecycle and deletion](#lifecycle-and-deletion)).
- The owning `userId`, `teamId`, and optional `folderId`.

The envelope's `id` is a prefixed string (`envelope_…`). Its `secondaryId` is a unique,
human-readable number taken from the `Counter` table, which keeps separate `document`
and `template` sequences. Callers look up envelopes by either identifier.

## EnvelopeItem: the multi-document packet

`EnvelopeItem` (schema.prisma:510-531) makes an envelope a multi-document packet. Each
item has a `title`, an `order` integer, and a `documentDataId` that is unique, so each
item has exactly one `DocumentData` row. `DocumentData` holds the PDF as `S3_PATH`,
`BYTES`, or `BYTES_64` (schema.prisma:552-569). Deleting a `DocumentData` row cascades to
its item.

`EnvelopeItem.detectedFields` stores form fields auto-detected in an uploaded PDF's
AcroForm. The schema comment says they remain pending until they are imported or
dismissed.

The create path in
[`create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts)
assigns each item a `prefixedId('envelope_item')` and an `order` of `i + 1` unless the
caller sets one. Version 1 requests are limited to exactly one item
(`create-envelope.ts` lines 204-208).

## DocumentMeta holds per-envelope settings

`DocumentMeta` (schema.prisma:577-603) is 1:1 with `Envelope` through the unique
`documentMetaId` column. It holds the subject and message, timezone, date format, and
`signingOrder: DocumentSigningOrder` (`PARALLEL | SEQUENTIAL`). It also holds the
enabled signature input methods (typed, uploaded, drawn), `distributionMethod`,
`emailSettings`, `envelopeExpirationPeriod`, and `reminderSettings`.

`createEnvelope` creates the `DocumentMeta` row before the envelope. The values come from
the team's settings, merged with the request's `meta` (`create-envelope.ts` lines
339-349).

## Recipients and fields

`Recipient` (schema.prisma:648-688) belongs to one envelope through `envelopeId`, with
cascade delete. It has an `email`, a `name`, and a `token` that is generated with
`nanoid()` for the signing link. The `token` column is indexed but not unique. A
recipient has a `role: RecipientRole` (`CC | SIGNER | VIEWER | APPROVER | ASSISTANT`)
and independent `readStatus`, `signingStatus`, and `sendStatus` fields. Its optional
`signingOrder` is used only when the envelope uses sequential signing.

The schema has no unique constraint on recipient email within an envelope. A
migration removed that constraint (`20250917042725_remove_recipient_unique_email_constraints`),
so code must not assume one recipient per email. Trigram GIN indexes on `email` and
`name` support recipient search.

`Field` (schema.prisma:706-729) is scoped to an envelope item and a recipient. It has a
`type: FieldType` (`SIGNATURE`, `FREE_SIGNATURE`, `INITIALS`, `NAME`, `EMAIL`, `DATE`,
`TEXT`, `NUMBER`, `RADIO`, `CHECKBOX`, `DROPDOWN`, `CALCULATED`), a page number, and
decimal position and size values. Its `envelopeItemId` and `recipientId` foreign keys
cascade on delete. Fields on a multi-document envelope are therefore placed separately
for each item.

`Signature` (schema.prisma:731-743) has a unique `fieldId`, so each field has at most
one signature. It cascades from both its field and its recipient.

The CSC tables, `CscCredential` and `CscSession`, are each unique per recipient and
cascade with it (schema.prisma:745-809). `CscSession.envelopeId` is a denormalised
column with no foreign key; cleanup goes through the recipient cascade.

## Folders

`Folder` (schema.prisma:407-435) is owned by a `userId` and a `teamId`, and both cascade
on delete. Folders nest through the `parentId` self-relation. Deleting a parent cascades
to its subfolders. `Folder.type` is `DOCUMENT` or `TEMPLATE`. The create path rejects a
`folderId` whose type does not match the envelope type (`create-envelope.ts` lines
182-197).

An envelope's `folderId` is nullable and uses `onDelete: SetNull`, so deleting a folder
moves its envelopes to the root. Folder visibility and the allow-lists
(`allowedUserIds`, `allowedGroupIds`) are evaluated by `buildFolderAccessFilter` in
[`folder-access.ts`](../../packages/lib/utils/folder-access.ts) for folder queries. The
envelope listing in
[`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts) filters by
`folderId`, but it does not reference the allow-list fields. Folder access rules are
described in [Teams and Access](../identity/teams-and-access.md#folder-access-control).

## Ownership: user, team, and organisation

- An `Envelope` has a required `userId` (the creator) and a required `teamId`. Both
  cascade on delete.
- When team settings enable `delegateDocumentOwnership` and a non-app request names a
  delegated owner who is a team member, `createEnvelope` sets the envelope's `userId` to
  that owner. It also writes a `DOCUMENT_DELEGATED_OWNER_CREATED` audit entry
  (`create-envelope.ts` lines 309-355 and 635-651).
- A `Team` belongs to one `Organisation` through `organisationId`. `Organisation` has an
  `ownerUserId` and a 1:1 `organisationClaim` (schema.prisma:829-869 and 1096-1116).
- `Organisation` and `Team` use separate settings rows, `OrganisationGlobalSettings` and
  `TeamGlobalSettings`. Team settings columns are nullable, meaning "inherit from the
  organisation" (schema.prisma:1008-1094).

When a team is removed, `orphanEnvelopes` in
[`orphan-envelopes.ts`](../../packages/lib/server-only/envelope/orphan-envelopes.ts)
reassigns the team's pending, rejected, and completed documents to the deleted-account
service account and marks them deleted. It then reassigns the remaining rows and deletes
every envelope left in the team. Because `Envelope.teamId` cascades, the application
must run this transfer before deleting the team row.

## Audit trail

`DocumentAuditLog` (schema.prisma:533-550) stores one row per lifecycle event. Its `type`
is a free-form string and `data` is JSON. It also records the actor's `name`, `email`,
`userId`, `userAgent`, and `ipAddress` when they are known. `envelopeId` is nullable with
`onDelete: SetNull`, so audit rows survive envelope deletion with their envelope link
cleared (migration `20260408052212_add_set_null_for_audit_log_foreign_key`).

## Lifecycle and deletion

- Envelopes start as `DRAFT`. `DocumentStatus` also includes `PENDING`, `COMPLETED`,
  `REJECTED`, and `CANCELLED`.
- For AES and QES envelopes, `assertEnvelopeMutable` in
  [`assert-envelope-mutable.ts`](../../packages/lib/server-only/envelope/assert-envelope-mutable.ts)
  blocks authoring changes once the envelope leaves `DRAFT`. A `PENDING` envelope throws
  `ENVELOPE_TSP_LOCKED`, and the terminal states throw their own error codes. SES
  envelopes pass through this check.
- `deleteDocument` in
  [`delete-document.ts`](../../packages/lib/server-only/document/delete-document.ts)
  soft-deletes completed envelopes by setting `deletedAt` and writing a `SOFT` audit
  entry. Other statuses are hard-deleted with `envelope.delete` after a `HARD` audit
  entry is written. The hard-delete `where` clause excludes `COMPLETED`.
- A user who is a recipient of the envelope but lacks delete access can still remove it
  from their own view. `deleteDocument` sets that recipient's `documentDeletedAt` and
  leaves the envelope in place.

## Entry points

- Envelope routes in
<!-- openwiki: broken internal link [../../packages/trpc/server/envelope-router] file "../../packages/trpc/server/envelope-router" does not exist. Fix the href or restore the target, then delete this comment. -->
  [`packages/trpc/server/envelope-router`](../../packages/trpc/server/envelope-router)
  handle the shared model. `set-envelope-fields.ts` dispatches on `EnvelopeType` to the
  document or template field setter.
- Document-specific routes live in
<!-- openwiki: broken internal link [../../packages/trpc/server/document-router] file "../../packages/trpc/server/document-router" does not exist. Fix the href or restore the target, then delete this comment. -->
  [`packages/trpc/server/document-router`](../../packages/trpc/server/document-router), and
  template routes live in
<!-- openwiki: broken internal link [../../packages/trpc/server/template-router] file "../../packages/trpc/server/template-router" does not exist. Fix the href or restore the target, then delete this comment. -->
  [`packages/trpc/server/template-router`](../../packages/trpc/server/template-router).
- Creation goes through `createEnvelope`, which runs the envelope, items, recipients,
  fields, and audit row in one transaction. The webhook fires after the transaction
  commits, so network I/O does not hold the connection open
  (`create-envelope.ts` lines 357-673).

## Migrations and seed data

Schema changes are made in `schema.prisma` and applied through migrations in
<!-- openwiki: broken internal link [../../packages/prisma/migrations] file "../../packages/prisma/migrations" does not exist. Fix the href or restore the target, then delete this comment. -->
[`packages/prisma/migrations`](../../packages/prisma/migrations). In development, run
`npm run prisma:migrate-dev` from the repository root. That script runs
`prisma migrate dev --skip-seed` in the `@documenso/prisma` workspace. Production uses
`prisma:migrate-deploy`. The first-time `npm run dx` flow runs migrations and then
`npm run prisma:seed`.

`prisma:seed` runs `prisma db seed`, which invokes `seed-database.ts`. That script loads
every `*-seed.ts` file in `packages/prisma/seed` in sorted order and calls its exported
`seedDatabase` function. `initial-seed.ts` and `medium-account-seed.ts` both export one.
Seed helpers such as `seedPendingDocument` and `seedBlankDocument` in
`packages/prisma/seed/documents.ts` create envelopes through the same models.

## Safe-change checklist

- Keep `Field.envelopeId`, `Field.envelopeItemId`, and `Field.recipientId` consistent
  when you write fields. The schema does not enforce the item-to-envelope link.
- Do not assume a recipient email is unique within an envelope, and do not assume
  `Recipient.token` is unique.
- Template-only columns on `Envelope` are ignored for documents. Filter by `type` in
  queries rather than relying on a separate table.
- Changing a cascade or `SetNull` rule affects audit retention and folder or team
  cleanup, so review the `orphanEnvelopes` flow and the audit-log rule together.
- Add new migrations with `prisma:migrate-dev`, and check that the seed helpers still
  produce valid envelopes.

## Source references

- Schema: [`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma)
- Envelope creation: [`packages/lib/server-only/envelope/create-envelope.ts`](../../packages/lib/server-only/envelope/create-envelope.ts)
- Envelope item creation from uploads: [`packages/lib/server-only/envelope-item/create-envelope-items.ts`](../../packages/lib/server-only/envelope-item/create-envelope-items.ts)
- Envelope listing: [`packages/lib/server-only/envelope/find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts)
- Document listing with recipient-match access logic: [`packages/lib/server-only/document/find-documents.ts`](../../packages/lib/server-only/document/find-documents.ts); see [Teams and Access](../identity/teams-and-access.md)
