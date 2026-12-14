---
type: Workflow
title: Document Signing Lifecycle
description: End-to-end trace of an envelope from creation and distribution through recipient signing, reminders, expiry, sealing, and completion or rejection, across the tRPC routers, lib services, jobs, and the signing package. Includes the failure paths for sealing retries, sweep re-triggers, and expired recipients.
tags: [workflow, signing, envelopes, recipients, sealing, expiry, reminders, jobs]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-1917a6c9aaf1f2bbb3e62b3a
    resource: repo://packages/ee/server-only/signing/csc/finalize-tsp-completion.ts
  - id: openwiki-source-a2f79f994d029bd61636e866
    resource: repo://packages/lib/constants/envelope-expiration.ts
  - id: openwiki-source-a03997b118d8611d32add4fc
    resource: repo://packages/lib/constants/envelope-reminder.ts
  - id: openwiki-source-369a4f99bdfdd7dc77060572
    resource: repo://packages/lib/jobs/client/local.ts
  - id: openwiki-source-9151f21fa859e0ec5ff8a9fa
    resource: repo://packages/lib/jobs/definitions/emails/send-signing-email.handler.ts
  - id: openwiki-source-f4cf743ba3197f3e8ba9a44e
    resource: repo://packages/lib/jobs/definitions/internal/expire-recipients-sweep.handler.ts
  - id: openwiki-source-951400164b452d3b0a9518b8
    resource: repo://packages/lib/jobs/definitions/internal/process-recipient-expired.handler.ts
  - id: openwiki-source-cf92d265b851675552ef61eb
    resource: repo://packages/lib/jobs/definitions/internal/process-signing-reminder.handler.ts
  - id: openwiki-source-c2a13c68077542e3e4d12178
    resource: repo://packages/lib/jobs/definitions/internal/scheduled-send-sweep.handler.ts
  - id: openwiki-source-855eabe52d2dc560044406db
    resource: repo://packages/lib/jobs/definitions/internal/scheduled-send-sweep.ts
  - id: openwiki-source-bed0a65b0f5c647e50fa2df1
    resource: repo://packages/lib/jobs/definitions/internal/seal-document-sweep.handler.ts
  - id: openwiki-source-e13c86c77c5ccc6f9ac91acc
    resource: repo://packages/lib/jobs/definitions/internal/seal-document-sweep.ts
  - id: openwiki-source-58cfef873f2295640f5894ec
    resource: repo://packages/lib/jobs/definitions/internal/seal-document.handler.ts
  - id: openwiki-source-eff24c6df49a1c19b8600c2b
    resource: repo://packages/lib/jobs/definitions/internal/send-signing-reminders-sweep.handler.ts
  - id: openwiki-source-7d194d1ffb4f0fddd8a1e190
    resource: repo://packages/lib/server-only/document/cancel-document.ts
  - id: openwiki-source-9c345ad6d857ebec400a865b
    resource: repo://packages/lib/server-only/document/complete-document-early.ts
  - id: openwiki-source-ef1abbe9350734fbc64f6b07
    resource: repo://packages/lib/server-only/document/complete-document-with-token.ts
  - id: openwiki-source-1573076f16f8dd17302397bb
    resource: repo://packages/lib/server-only/document/reject-document-with-token.ts
  - id: openwiki-source-d7db02c4eb1400d6c4e75cd9
    resource: repo://packages/lib/server-only/document/resend-document.ts
  - id: openwiki-source-1b4ae4a36f58f701c6abd18f
    resource: repo://packages/lib/server-only/document/schedule-document.ts
  - id: openwiki-source-a33479b3f9d5dc813ac598b3
    resource: repo://packages/lib/server-only/document/send-document.ts
  - id: openwiki-source-a581625082526bd88204c9fc
    resource: repo://packages/lib/server-only/field/sign-field-with-token.ts
  - id: openwiki-source-7958443256ebc4b90d94c5af
    resource: repo://packages/lib/utils/recipients.ts
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-a14cdf2e72eeea1e5d8c0dff
    resource: repo://packages/signing/index.ts
  - id: openwiki-source-f73c2045c16b36e4d6d9143c
    resource: repo://packages/trpc/server/envelope-router/distribute-envelope.ts
  - id: openwiki-source-327e12b7e1d1c89589e008f5
    resource: repo://packages/trpc/server/envelope-router/sign-envelope-field.ts
  - id: openwiki-source-b61dae4447b0ab353f2518d4
    resource: repo://packages/trpc/server/recipient-router/router.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Document signing lifecycle

This page follows one envelope (the V2 document model) from distribution to its final state. It names the entry points, the lib services they call, the background jobs that continue the work, and the failure behavior at each stage. Entity definitions (Envelope, Recipient, Field, DocumentData) live in [Data model](../architecture/data-model.md). Job mechanics such as claims, retry counters, and cron polling live in [Background jobs and PDF pipeline](../architecture/jobs-and-pdf-pipeline.md); this page links there instead of repeating them.

Where a V1 (`internalVersion` 1) path differs from V2, the difference is called out. TSP (AES/QES) envelopes branch off the standard sealing path and are noted where relevant.

## Lifecycle at a glance

```mermaid
stateDiagram-v2
  [*] --> DRAFT : envelope created
  DRAFT --> PENDING : distribute or scheduled sweep
  PENDING --> CANCELLED : owner or manager cancels
  PENDING --> COMPLETED : seal after all signers signed
  PENDING --> COMPLETED : owner finalizes early
  PENDING --> REJECTED : seal after a recipient rejects
  COMPLETED --> [*]
  REJECTED --> [*]
  CANCELLED --> [*]
```

Caption: envelope status transitions. `PENDING` is the only state in which recipients can sign; `COMPLETED`, `REJECTED`, and `CANCELLED` are terminal. Expiry does not change envelope status (see [Recipient expiry](#5-recipient-expiry)). A send in which every recipient is CC or already signed skips the PENDING transition and goes straight to sealing.

Envelope rows default to `DRAFT` in the schema ([`schema.prisma`](../../packages/prisma/schema.prisma)). The `DRAFT` to `PENDING` transition happens in `sendDocument`, and a DRAFT envelope with a future `scheduledAt` is sent later by a sweep.

## Entry points

| Stage | tRPC entry point | Lib service | Notes |
| --- | --- | --- | --- |
| Distribute or schedule | [`distribute-envelope.ts`](../../packages/trpc/server/envelope-router/distribute-envelope.ts) | `sendDocument` or `scheduleDocument` | Chooses the path by whether `scheduledAt` is set. |
| Cancel a schedule | [`cancel-scheduled-send.ts`](../../packages/trpc/server/envelope-router/cancel-scheduled-send.ts) | `scheduleDocument` with `null` | Clears `scheduledAt`; the envelope stays DRAFT. |
| Sign a V2 field | [`sign-envelope-field.ts`](../../packages/trpc/server/envelope-router/sign-envelope-field.ts) | Inline in the route | Public procedure, token-scoped. |
| Sign a V1 field | [`field-router`](../../packages/trpc/server/field-router/router.ts) `signFieldWithToken` | [`sign-field-with-token.ts`](../../packages/lib/server-only/field/sign-field-with-token.ts) | Plain `Error` throws rather than `AppError`. |
| Complete as recipient | [`recipient-router`](../../packages/trpc/server/recipient-router/router.ts) `completeDocumentWithToken` | [`complete-document-with-token.ts`](../../packages/lib/server-only/document/complete-document-with-token.ts) | TSP envelopes branch to CSC signing first. |
| Reject as recipient | [`recipient-router`](../../packages/trpc/server/recipient-router/router.ts) `rejectDocumentWithToken` | [`reject-document-with-token.ts`](../../packages/lib/server-only/document/reject-document-with-token.ts) | Triggers sealing immediately. |
| Owner cancels | [`cancel-envelope.ts`](../../packages/trpc/server/envelope-router/cancel-envelope.ts) | `cancelDocument` | Only from PENDING. |
| Owner finalizes early | [`complete-document.ts`](../../packages/trpc/server/document-router/complete-document.ts) | `completeDocumentEarly` | Seals with the signatures captured so far. |
| Manual resend | [`redistribute-envelope.ts`](../../packages/trpc/server/envelope-router/redistribute-envelope.ts) | `resendDocument` | Re-arms expiry and reminders for unsigned recipients. |

The recipient-facing routes are `procedure` (unauthenticated) and authorize through the recipient token. The owner-facing routes are `authenticatedProcedure` and go through team-scoped lookups.

## 1. Authoring

Envelopes are created as DRAFT. Authoring edits are generally allowed while the envelope is DRAFT (title changes are also allowed in PENDING, per `update-envelope.ts`). For TSP (AES/QES) envelopes, `assertEnvelopeMutable` locks the envelope once it leaves DRAFT, so the PDF cannot be replaced after recipients have started their CSC flow ([`assert-envelope-mutable.ts`](../../packages/lib/server-only/envelope/assert-envelope-mutable.ts)). SES envelopes pass through this check unchanged.

## 2. Distribution and sending

The distribute route first applies any document meta passed in the request (`updateDocumentMeta`). It then either schedules or sends the envelope ([`distribute-envelope.ts`](../../packages/trpc/server/envelope-router/distribute-envelope.ts#L50-L84)). The response returns each recipient's `signingUrl` built from its token.

`sendDocument` ([`send-document.ts`](../../packages/lib/server-only/document/send-document.ts)) runs these steps in order:

1. **Guards.** It refuses disabled user accounts and, when the team has `restrictDocumentSending`, requires an admin or manager. It rejects envelopes with no recipients, more recipients than the organisation claim allows, completed status, or no envelope items. Recipients who need access or action auth must have a valid email. Signers must have at least one field assigned.
2. **Form values and TSP anchors.** For a DRAFT envelope with form values, the values are injected into each item's PDF. For a DRAFT TSP envelope, the signing anchors are materialized.
3. **Short-circuit.** If every recipient is CC or already signed, `sendDocument` triggers `internal.seal-document` directly and returns without the PENDING transition.
4. **Auto-insert.** For V2 envelopes, fields with a prefilled value are inserted for recipients who have not been sent the document yet. This covers email fields with a valid address, prefilled text and number fields, the checked radio item, the default dropdown value, and pre-checked checkboxes.
5. **Transaction.** In one transaction it writes the `DOCUMENT_SENT` audit log when the envelope was DRAFT, writes the auto-insert audit log, sets `expiresAt` on unsigned non-CC recipients, and sets the envelope to PENDING.
6. **Notifications.** It triggers a `send.signing.requested.email` job for each notified recipient, then fires the `DOCUMENT_SENT` webhook.

For sequential envelopes, only the lowest open signing-order slot is notified. Recipients who share a slot sign in parallel. CC recipients never receive a signing request.

### Scheduled sending

`scheduleDocument` accepts only DRAFT envelopes, requires a future time, and requires at least one recipient. It stores `scheduledAt` and leaves the status as DRAFT ([`schedule-document.ts`](../../packages/lib/server-only/document/schedule-document.ts#L56-L74)).

The `internal.scheduled-send-sweep` job runs every minute and takes up to 100 due drafts ([`scheduled-send-sweep.ts`](../../packages/lib/jobs/definitions/internal/scheduled-send-sweep.ts#L20), [`scheduled-send-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/scheduled-send-sweep.handler.ts#L15-L32)). For each one it clears `scheduledAt` with a conditional `updateMany` before calling `sendDocument`. Clearing the schedule first means a failing send is not retried: the handler logs the error and the envelope remains a normal DRAFT.

## 3. Recipient signing

The signing page loads the envelope through `get-envelope-for-recipient-signing`, which returns the current recipient, whether the envelope is completed or rejected, whether the recipient is expired, and whether it is that recipient's turn.

### Field insertion

- **V2:** `signEnvelopeFieldRoute` ([`sign-envelope-field.ts`](../../packages/trpc/server/envelope-router/sign-envelope-field.ts#L77-L121)) requires `internalVersion` 2, a non-deleted envelope in PENDING, a recipient that is not expired and has not signed, and a field that is not read-only. Assistants may fill fields that belong to later recipients in signing order. A value is written to the field, and a `Signature` row is upserted for signature fields. It writes a `DOCUMENT_FIELD_INSERTED` audit log, or `DOCUMENT_FIELD_PREFILLED` when an assistant fills another recipient's field. An empty value un-inserts the field.
- **V1:** `signFieldWithToken` enforces the same status, expiry, and signed checks, and rejects a field that has already been inserted ([`sign-field-with-token.ts`](../../packages/lib/server-only/field/sign-field-with-token.ts#L104-L120)).

### Completion

`completeDocumentWithToken` ([`complete-document-with-token.ts`](../../packages/lib/server-only/document/complete-document-with-token.ts)) is the recipient's completion step. Before it writes anything, it checks:

- the recipient has not already signed (`RECIPIENT_ALREADY_SIGNED`) and has not rejected;
- the envelope is PENDING, with a specific error code for each other status;
- the recipient is not expired (`assertRecipientNotExpired`);
- for sequential envelopes, it is this recipient's turn (`RECIPIENT_OUT_OF_TURN`);
- when the recipient requires two-factor access auth, the code is valid. Failures and successes are both written to the audit log.

It then auto-fills the recipient's uninserted DATE fields with the current date in the envelope's timezone and format, and computes CALCULATED fields server-side. If any required field is still unsigned, it throws `RECIPIENT_HAS_UNSIGNED_FIELDS`.

The recipient transition is a conditional `updateMany` that only succeeds if the recipient is not yet SIGNED. A concurrent duplicate loses the race and gets `RECIPIENT_ALREADY_SIGNED`. The recipient router turns that code into an idempotent `ALREADY_SIGNED` response instead of an error ([`router.ts`](../../packages/trpc/server/recipient-router/router.ts#L646-L657)).

After the transaction, the function:

1. triggers the `DOCUMENT_RECIPIENT_COMPLETED` webhook and a `send.recipient.signed.email` job;
2. if other non-CC recipients are still pending, triggers `send.document.pending.email` and, for sequential envelopes, notifies the next slot. The owner may dictate the next signer only when the next slot has a single recipient and `allowDictateNextSigner` is set;
3. if every non-CC recipient is SIGNED, triggers `internal.seal-document`;
4. fires the `DOCUMENT_SIGNED` webhook.

### Rejection

`rejectDocumentWithToken` ([`reject-document-with-token.ts`](../../packages/lib/server-only/document/reject-document-with-token.ts#L48-L97)) requires a PENDING envelope and an unexpired recipient. It sets the recipient to REJECTED with the reason, writes an audit log, and immediately triggers `internal.seal-document`. The other recipients do not have to sign first. Rejection emails are sent by a separate job.

### Owner early finalization

`completeDocumentEarly` lets the owner, or a team admin or manager, seal a PENDING envelope before every recipient has signed. It refuses envelopes that have a rejection and envelopes where nobody has signed yet ([`complete-document-early.ts`](../../packages/lib/server-only/document/complete-document-early.ts#L87-L106)). It writes a `DOCUMENT_COMPLETED_EARLY` audit log listing the recipients who had not signed, then triggers `internal.seal-document` with `isEarlyCompletion: true`.

## 4. Reminders

Reminders are sent by three jobs ([`send-signing-email.handler.ts`](../../packages/lib/jobs/definitions/emails/send-signing-email.handler.ts#L237-L257), [`send-signing-reminders-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/send-signing-reminders-sweep.handler.ts), [`process-signing-reminder.handler.ts`](../../packages/lib/jobs/definitions/internal/process-signing-reminder.handler.ts)):

1. When the signing email is sent, the recipient is marked SENT with `sentAt`, and `nextReminderAt` is computed from the envelope's reminder settings.
2. The reminder sweep runs every 15 minutes. It selects up to 1000 recipients whose `nextReminderAt` is due, who are unsigned, sent, not CC, not expired, and on a PENDING envelope.
3. Each selected recipient gets a `process-signing-reminder` job. That job claims the reminder atomically: it clears `nextReminderAt` and increments `reminderCount` in a conditional `updateMany`. It skips envelopes with `NONE` distribution, disabled owners, and organisations with emails disabled. It then sends the reminder, subject to the organisation email quota, writes an `EMAIL_SENT` audit log, fires `DOCUMENT_REMINDER_SENT`, and recomputes `nextReminderAt`.

`resolveNextReminderAt` ([`envelope-reminder.ts`](../../packages/lib/constants/envelope-reminder.ts#L37-L83)) stops reminders after 5 reminders (`MAX_REMINDERS_BEFORE_RESEND`) or 30 days after `sentAt` (`MAX_REMINDER_WINDOW_DAYS`). A null config disables reminders. A manual resend resets the count and restarts the cycle ([`resend-document.ts`](../../packages/lib/server-only/document/resend-document.ts#L145-L159)).

## 5. Recipient expiry

### Setting the deadline

`sendDocument` sets `expiresAt` on every unsigned, non-rejected, non-CC recipient. The value comes from `documentMeta.envelopeExpirationPeriod`: null means the default of three months, `{ disabled: true }` means no expiry, and any other value is a duration from now ([`envelope-expiration.ts`](../../packages/lib/constants/envelope-expiration.ts#L45-L61)). `expirationNotifiedAt` is reset to null at the same time.

A manual resend recomputes `expiresAt` for every unsigned non-CC recipient it targets and clears `expirationNotifiedAt`. The resend does not check whether the recipient had already expired, so resending re-arms an expired recipient ([`resend-document.ts`](../../packages/lib/server-only/document/resend-document.ts#L122-L143)).

### Blocking signing

`isRecipientExpired` is true when `expiresAt` is at or before now. `assertRecipientNotExpired` throws `RECIPIENT_EXPIRED`. It is called by the V2 and V1 field-signing routes, completion, rejection, and correction ([`utils/recipients.ts`](../../packages/lib/utils/recipients.ts#L210-L227)). The signing page routes an expired recipient to an expired view. This is enforced by the route guards, not by the envelope status.

### Expiry sweep

`internal.expire-recipients-sweep` runs every 15 minutes and selects up to 1000 unsigned, unrejected recipients whose `expiresAt` has passed and whose `expirationNotifiedAt` is still null, on PENDING envelopes ([`expire-recipients-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/expire-recipients-sweep.handler.ts#L11-L46)). It triggers one `process-recipient-expired` job per recipient. That job claims the recipient by setting `expirationNotifiedAt` with a conditional update, then writes a `DOCUMENT_RECIPIENT_EXPIRED` audit log, fires the `RECIPIENT_EXPIRED` webhook, and triggers an owner email ([`process-recipient-expired.handler.ts`](../../packages/lib/jobs/definitions/internal/process-recipient-expired.handler.ts#L18-L82)).

The job does not change the recipient's signing status or the envelope status. An expired recipient therefore keeps the envelope PENDING. See [Failure handling](#7-failure-handling) for what that means for completion.

## 6. Sealing and completion

`internal.seal-document` ([`seal-document.ts`](../../packages/lib/jobs/definitions/internal/seal-document.ts) and [`seal-document.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document.handler.ts)) is the only job that moves an envelope to COMPLETED or REJECTED. Its work is grouped in one `runTask('seal-document')` block, which covers loading the envelope, the completion gate, PDF processing and signing, and the database update.

```mermaid
sequenceDiagram
  participant Owner
  participant Trpc as tRPC router
  participant Lib as Lib services
  participant Jobs as Job provider
  participant Signer as Recipient
  Owner->>Trpc: distribute envelope
  Trpc->>Lib: sendDocument
  Lib->>Lib: DRAFT to PENDING and set expiresAt
  Lib->>Jobs: send signing requested email
  Jobs->>Signer: signing email with token link
  Signer->>Trpc: sign fields
  Trpc->>Lib: sign envelope field
  Signer->>Trpc: complete document with token
  Trpc->>Lib: completeDocumentWithToken
  Lib->>Jobs: pending or next slot emails
  Lib->>Jobs: trigger seal-document when all signed
  Jobs->>Lib: seal PDF and set COMPLETED
  Lib->>Jobs: completed emails and webhook
```

Caption: happy path from distribution to completion. Each recipient signs field by field, then completes. The final completion triggers sealing, and sealing sets the terminal status.

### Completion gate

The handler marks CC recipients SIGNED and then accepts the envelope as complete when any recipient has REJECTED, or when every non-CC recipient has SIGNED. An early-completion request bypasses this gate. If the envelope is not complete and this is not an early completion, the handler throws `Document is not complete`.

### PDF processing

For each envelope item, the handler:

1. Loads the PDF. For resealing, it uses `initialData` so fields are not stacked on a previous seal.
2. Optionally renders the certificate and audit-log pages, through Playwright or a built-in generator depending on `NEXT_PRIVATE_USE_PLAYWRIGHT_PDF`. They are included when the team settings ask for them.
3. Merges content streams, flattens the document, and upgrades it to PDF 1.7. If the envelope is rejected, it adds a rejection stamp.
4. Draws field values. V1 uses the legacy or V1 insertion helpers on inserted fields. V2 draws a generated overlay per page, positioned from the CropBox. For an early completion, only inserted fields are drawn.
5. Removes the AcroForm dictionary so no interactive fields survive, then calls `signPdf`.

The signing package ([`packages/signing/index.ts`](../../packages/signing/index.ts#L18-L60)) selects its transport from `NEXT_PRIVATE_SIGNING_TRANSPORT`: `local` or `gcloud-hsm`. Any other value throws. When a timestamp authority is configured, the signature is a B-LTA signature with an enlarged placeholder.

### Result

The handler points each envelope item at its new document data, sets `status` to COMPLETED or REJECTED with `completedAt`, and writes the `DOCUMENT_COMPLETED` audit log, all in one transaction. It then fires `DOCUMENT_COMPLETED` or `DOCUMENT_REJECTED`. For a normal run, the completed email is sent only when the envelope is not rejected. A resealing run whose envelope was still PENDING sends the completed email whenever `sendEmail` is set, and the sweep leaves that at its default of true, so a sweep-triggered seal sends the email even for a rejected envelope.

### TSP envelopes

TSP envelopes do not go through the PDF processing above. `finalizeTspEnvelopeCompletion` ([`finalize-tsp-completion.ts`](../../packages/ee/server-only/signing/csc/finalize-tsp-completion.ts#L12-L100)) adds PAdES B-LTA archival data to each item and writes the result in place on the same document data row. It does not merge the certificate or audit-log pages, which are rendered on demand. TSP rejection and TSP resealing both throw `NOT_SETUP` in this version.

## 7. Failure handling

### Sealing fails

Everything inside `runTask('seal-document')` is retried. The local provider counts task retries in the `BackgroundJobTask` row and refuses to run a task after 3 failures, throwing `BackgroundTaskExceededRetriesError` ([`local.ts`](../../packages/lib/jobs/client/local.ts#L391-L456)). The job-level handler then marks the job FAILED instead of resubmitting it ([`local.ts`](../../packages/lib/jobs/client/local.ts#L297-L351)). In either case the envelope stays PENDING. Recipients who already signed keep their SIGNED status, and no completion is recorded.

Work outside the task, such as the webhook or the completed email, is not inside the task. If it throws, the job is retried, but the task result is already cached, so the seal itself is not run again.

The `DOCUMENT_COMPLETED` audit log and the envelope status update are written in one transaction, so a failed seal does not leave a half-completed envelope.

### Sweep re-triggers

`internal.seal-document-sweep` runs every 15 minutes ([`seal-document-sweep.ts`](../../packages/lib/jobs/definitions/internal/seal-document-sweep.ts#L18)). It selects up to 100 PENDING documents where either every non-CC recipient has signed or any recipient has rejected, and where no recipient signed or rejected in the last 15 minutes. It triggers `internal.seal-document` with `isResealing: true` for each one ([`seal-document-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document-sweep.handler.ts#L27-L85)).

This is the recovery path for a dropped seal trigger. The sweep has no attempt cap, and each trigger creates a fresh job row with its own retry budget ([`local.ts`](../../packages/lib/jobs/client/local.ts#L193-L218)). A document whose PDF always fails to seal is therefore retried every 15 minutes indefinitely. The job page describes the mechanics.

Two consequences follow from the sweep's query:

- A TSP envelope that was not sealed on its first attempt is re-triggered with `isResealing: true`, which the handler refuses with `NOT_SETUP`. It will not complete through the sweep.
- A reseal uses the original PDF, so a repeated attempt does not stack fields on top of a previous attempt.

### Recipient expires

An expired recipient cannot sign or complete. The expiry job records the expiry and notifies the owner, but it does not finish the envelope. The seal gate requires every non-CC recipient to have SIGNED, or any recipient to have REJECTED, so an expired unsigned recipient blocks automatic sealing. The envelope remains PENDING until one of these happens:

- the owner finalizes early with `completeDocumentEarly`, which requires at least one signature and no rejection;
- the owner or a manager cancels with `cancelDocument`, which requires PENDING;
- the owner resends to the recipient, which re-arms `expiresAt` for that recipient.

Nothing in the paths traced here moves an expired envelope to a terminal state automatically.

### Scheduled send fails

A failing `sendDocument` inside the scheduled-send sweep is logged and not retried. The schedule has already been cleared, so the envelope is a normal DRAFT that the owner must send again.

### Reminder is rate limited

When the organisation email quota is exhausted, `process-signing-reminder` logs a warning and sends nothing. The reminder still counts: `reminderCount` was incremented during the claim, and `nextReminderAt` is recomputed. A rate-limited reminder therefore uses up one of the 5 reminder slots.

## 8. Configuration and extension points

- **Expiry period:** `documentMeta.envelopeExpirationPeriod`, or the default of three months, or disabled.
- **Reminder cadence:** `documentMeta.reminderSettings` with `sendAfter` and `repeatEvery`. The 30-day window and 5-reminder cap are fixed constants.
- **Sending restrictions:** the team `restrictDocumentSending` setting and the organisation recipient limit.
- **Completion artifacts:** the team `includeSigningCertificate` and `includeAuditLog` settings add pages to the sealed PDF.
- **Signing transport:** `NEXT_PRIVATE_SIGNING_TRANSPORT`, plus the timestamp authority configuration for B-LTA.
- **Job provider:** the seal, sweep, and reminder jobs run under whichever provider is configured. See [Background jobs and PDF pipeline](../architecture/jobs-and-pdf-pipeline.md).

Extension points are the job definitions registered in [`packages/lib/jobs/client.ts`](../../packages/lib/jobs/client.ts) and the `isEarlyCompletion` and `isResealing` payload flags on `internal.seal-document`, which change the completion gate and the source PDF used for sealing.

## 9. Tests

Representative tests for this flow:

- [`complete-document-with-token.test.ts`](../../packages/lib/server-only/document/complete-document-with-token.test.ts) covers sequential next-slot notification when a recipient completes.
- [`complete-document-early.test.ts`](../../packages/lib/server-only/document/complete-document-early.test.ts) covers the owner-finalization authorization and the minimum-signature guard.
- [`envelope-expiration-send.spec.ts`](../../packages/app-tests/e2e/envelopes/envelope-expiration-send.spec.ts) covers `expiresAt` being set on send and refreshed on resend. [`envelope-expiration-signing.spec.ts`](../../packages/app-tests/e2e/envelopes/envelope-expiration-signing.spec.ts) covers the expired signing page and an expired recipient being refused both on completion and on the V2 field API. [`envelope-expiration-settings.spec.ts`](../../packages/app-tests/e2e/envelopes/envelope-expiration-settings.spec.ts) covers the organisation and team expiration settings.
- [`envelope-v2-field-insertion.spec.ts`](../../packages/app-tests/e2e/envelopes/envelope-v2-field-insertion.spec.ts) covers date and email fields being auto-inserted when a V2 envelope completes.
<!-- openwiki: broken internal link [../../packages/app-tests/e2e/document-flow] file "../../packages/app-tests/e2e/document-flow" does not exist. Fix the href or restore the target, then delete this comment. -->
- The [`document-flow`](../../packages/app-tests/e2e/document-flow) specs cover the authoring steps that precede distribution.

For the overall testing approach, see [Test strategy](../testing/test-strategy.md). For external API access to these flows, see [API and n8n](../integrations/api-and-n8n.md), and for the component overview, see [Overview](../architecture/overview.md).

## Related pages

- [Data model](../architecture/data-model.md): Envelope, Recipient, Field, and DocumentData definitions.
- [Background jobs and PDF pipeline](../architecture/jobs-and-pdf-pipeline.md): job claims, retries, cron polling, and PDF tooling.
- [Overview](../architecture/overview.md): where the routers, lib services, and jobs sit in the app.
- [API and n8n](../integrations/api-and-n8n.md): external entry points into distribution and sending.
- [Test strategy](../testing/test-strategy.md): how the flow is tested.
