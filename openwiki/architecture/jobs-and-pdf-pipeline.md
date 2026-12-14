---
type: Reference
title: Background Jobs and PDF Pipeline
description: >
  How background jobs are provided (local Postgres-backed, BullMQ, Inngest), how the local provider claims, retries,
  and cron-schedules work, why the seal-document sweep retries without an upper bound, and how DOCX-to-PDF,
  encrypted-PDF, and flattening steps depend on LibreOffice and qpdf.
tags: [architecture, jobs, cron, retries, pdf, libreoffice, qpdf]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-1a4bf8079de22f3b073c76e3
    resource: repo://.github/workflows/build-psd401.yml
  - id: openwiki-source-164e2da859b5277df81c7d94
    resource: repo://.github/workflows/ci.yml
  - id: openwiki-source-eff06c686490878c63aaf026
    resource: repo://apps/remix/server/router.ts
  - id: openwiki-source-7f1ca00753e95588bc8efa39
    resource: repo://docker/Dockerfile
  - id: openwiki-source-8fe81da9e7b6f086d9fe6ead
    resource: repo://packages/lib/constants/document-conversion.ts
  - id: openwiki-source-29b3da8e4a32c5386ab41924
    resource: repo://packages/lib/jobs/client.ts
  - id: openwiki-source-9f1610a893e08b278b056bce
    resource: repo://packages/lib/jobs/client/_internal/job.ts
  - id: openwiki-source-a949b9f4fdff6e0b6849db12
    resource: repo://packages/lib/jobs/client/base.ts
  - id: openwiki-source-9b7df3d2a20631908f44bc6e
    resource: repo://packages/lib/jobs/client/bullmq.ts
  - id: openwiki-source-7597bf162a0785de064d83df
    resource: repo://packages/lib/jobs/client/client.test.ts
  - id: openwiki-source-d43df5ba024d6a63503a0739
    resource: repo://packages/lib/jobs/client/client.ts
  - id: openwiki-source-493e5feaab399464d66d86a8
    resource: repo://packages/lib/jobs/client/inngest.ts
  - id: openwiki-source-369a4f99bdfdd7dc77060572
    resource: repo://packages/lib/jobs/client/local.ts
  - id: openwiki-source-e7e28cefa718288b205581fa
    resource: repo://packages/lib/jobs/definitions/internal/alert-organisation-seat-drift.ts
  - id: openwiki-source-1f47f6f0052ee82f9b24cca9
    resource: repo://packages/lib/jobs/definitions/internal/cleanup-rate-limits.ts
  - id: openwiki-source-05a48c5443cf026d6285e9ac
    resource: repo://packages/lib/jobs/definitions/internal/directory-sync-sweep.ts
  - id: openwiki-source-3b70e422ee761b5d5b1ddf62
    resource: repo://packages/lib/jobs/definitions/internal/expire-recipients-sweep.ts
  - id: openwiki-source-855eabe52d2dc560044406db
    resource: repo://packages/lib/jobs/definitions/internal/scheduled-send-sweep.ts
  - id: openwiki-source-bed0a65b0f5c647e50fa2df1
    resource: repo://packages/lib/jobs/definitions/internal/seal-document-sweep.handler.ts
  - id: openwiki-source-e13c86c77c5ccc6f9ac91acc
    resource: repo://packages/lib/jobs/definitions/internal/seal-document-sweep.ts
  - id: openwiki-source-58cfef873f2295640f5894ec
    resource: repo://packages/lib/jobs/definitions/internal/seal-document.handler.ts
  - id: openwiki-source-8be4f7fd20439b258f175b57
    resource: repo://packages/lib/jobs/definitions/internal/seal-document.ts
  - id: openwiki-source-6b24495f43f0badec9db8fa7
    resource: repo://packages/lib/jobs/definitions/internal/send-signing-reminders-sweep.ts
  - id: openwiki-source-7e8af437f5ff2767838839d6
    resource: repo://packages/lib/jobs/definitions/internal/sync-email-domains.ts
  - id: openwiki-source-a46f099da037d8ab8029c80b
    resource: repo://packages/lib/server-only/document-conversion/circuit-breaker.ts
  - id: openwiki-source-8bfa2405a9eb8a3515af0723
    resource: repo://packages/lib/server-only/document-conversion/docx-to-pdf.ts
  - id: openwiki-source-bba28b758135a943a62e36e9
    resource: repo://packages/lib/server-only/document-conversion/gotenberg.ts
  - id: openwiki-source-b2f4d4eec4c9ba052f94b159
    resource: repo://packages/lib/server-only/document-conversion/index.ts
  - id: openwiki-source-80798cf7d806e1545922f0f2
    resource: repo://packages/lib/server-only/envelope-item/create-envelope-items.ts
  - id: openwiki-source-9a58b70acb2a7f8b712c0a84
    resource: repo://packages/lib/server-only/pdf/normalize-pdf.ts
  - id: openwiki-source-9cf323bb0652a755dfbaa431
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.integration.test.ts
  - id: openwiki-source-40db5a2cc8dc514eebc46d02
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.test.ts
  - id: openwiki-source-3425691a67f0a71b141e07be
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.ts
  - id: openwiki-source-82b2d6329594d0b9eaea4ca9
    resource: repo://packages/lib/server-only/utils/decrypt-pdf.integration.test.ts
  - id: openwiki-source-3290fb1d268106a02b5c4dbd
    resource: repo://packages/lib/server-only/utils/decrypt-pdf.ts
  - id: openwiki-source-c214c5a427d7d40d47a516ec
    resource: repo://packages/lib/server-only/utils/find-binary.ts
  - id: openwiki-source-d95f636d2adf002445f1bfbf
    resource: repo://packages/lib/universal/upload/put-file.server.ts
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-350300839f1f0ed26e1b648d
    resource: repo://packages/trpc/server/admin-router/find-document-jobs.ts
  - id: openwiki-source-e1927eea2f43f79e71103bc5
    resource: repo://packages/ui/primitives/document-dropzone.tsx
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Background jobs and PDF pipeline

## Job system

All background work goes through one `jobsClient`, defined in [`packages/lib/jobs/client.ts`](../../packages/lib/jobs/client.ts).
It wraps a single provider that is chosen on first use. `JobClient.initializeProvider` in
[`packages/lib/jobs/client/client.ts`](../../packages/lib/jobs/client/client.ts) reads `NEXT_PRIVATE_JOBS_PROVIDER`:
`inngest` loads the Inngest provider, `bullmq` loads the BullMQ provider, and any other value, including unset,
uses the local provider singleton. Every definition in the `jobsClient` array is then passed to the provider's
`defineJob`.

Job definitions live in `packages/lib/jobs/definitions/{emails,internal}/`. Each job is a `<name>.ts` file that
exports a `JobDefinition` (id, name, version, `trigger.name`, optional `trigger.schema`, optional `trigger.cron`,
and `enabled`). Its `handler` lazy-imports a sibling `<name>.handler.ts` only when the job runs. For example,
`internal.seal-document` is declared in
[`seal-document.ts`](../../packages/lib/jobs/definitions/internal/seal-document.ts) and implemented in
[`seal-document.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document.handler.ts). Shared types
(`JobDefinition`, `JobRunIO` with `runTask`, `triggerJob`, `wait`, and a logger) are in
[`_internal/job.ts`](../../packages/lib/jobs/client/_internal/job.ts).

### Providers at a glance

| Provider | Queue and storage | Scheduling | Retry behavior |
| --- | --- | --- | --- |
| Local (default) | `BackgroundJob` and `BackgroundJobTask` rows in Postgres; the job is re-POSTed to the app's own `/api/jobs` route | In-process cron poller started by `startCron()` | Row-level `maxRetries` (default 3) plus a hardcoded task cap of 3 in `runTask()` |
| BullMQ | Redis queue `documenso-jobs`; `BackgroundJob` rows still track status | `upsertJobScheduler` registers crons in Redis when definitions load | BullMQ `attempts` 3 with exponential backoff from 1000 ms; task cap of 3 via `DEFAULT_MAX_RETRIES` |
| Inngest | Inngest cloud events and functions; no `BackgroundJob` rows are written | Inngest cron or event triggers | Delegated to Inngest; `runTask` maps to `step.run` |

The local provider is the one the rest of this page describes in detail. The BullMQ and Inngest notes below cover
where they differ.

## Local provider mechanics

The local provider in [`packages/lib/jobs/client/local.ts`](../../packages/lib/jobs/client/local.ts) turns a trigger
into a database row and an HTTP self-call to the app's own `/api/jobs/*` route. The route is mounted in
[`apps/remix/server/router.ts`](../../apps/remix/server/router.ts).

```mermaid
sequenceDiagram
  participant Caller as Trigger site
  participant Local as Local provider
  participant DB as Postgres BackgroundJob
  participant Route as POST api jobs route
  participant Handler as Job handler
  Caller->>Local: triggerJob with name and payload
  Local->>DB: create row with status PENDING
  Local->>Route: signed POST fire and forget, raced against 150ms timer
  Local-->>Caller: returns after fetch or 150ms
  Route->>Route: check signature and trigger schema
  Route->>DB: claim PENDING to PROCESSING
  Route->>Handler: run payload with JobRunIO
  alt handler succeeds
    Handler-->>Route: resolves
    Route->>DB: set COMPLETED
  else handler throws
    alt retries exhausted
      Route->>DB: set FAILED
    else retries left
      Route->>DB: set PENDING
      Route->>Route: resubmit with X-Job-Retry
    end
  end
```

Caption: trigger-to-handler flow for the local provider. The caller does not wait for the handler, and the route
re-enters the same claim-and-run path on every retry.

**Submission is fire-and-forget.** `triggerJob()` creates one `BackgroundJob` row per matching definition, then
calls `submitJobToEndpoint()`. That function POSTs the JSON trigger to
`${NEXT_PRIVATE_INTERNAL_WEBAPP_URL()}/api/jobs/<definition id>/<job id>` with `X-Job-Id` and `X-Job-Signature`
headers, and races the fetch against a **150 ms** `setTimeout`. Fetch errors are swallowed. The caller returns
after at most about 150 ms whether or not the HTTP round trip finished. A request that has not completed by then
keeps running in the background, but nothing waits for it or re-sends it if it is lost. The same 150 ms race
applies to retry resubmissions.

**Rejections before the claim leave the row in `PENDING`.** The route in `getApiHandler()` accepts only `POST`. It
then rejects with 400 for an unparseable body or missing headers, 404 for an unknown or disabled definition, 401
when the signature does not verify, and 400 when the payload fails the definition's `trigger.schema`. All of these
checks happen before the claim, so the row stays `PENDING` with no handler run.

**The claim is a conditional update.** The route updates the row only where `id` matches and `status` is
`PENDING`, sets it to `PROCESSING`, increments `retried` by 1 on a retry (0 otherwise), and sets `lastRetriedAt` on a
retry. If the update matches no row, the route returns 404 and does not run the handler. Only then does it call the
definition's handler with `createJobRunIO(jobId)`.

**Success** sets `COMPLETED` with `completedAt` and returns 200.

**Failure** is decided in the `catch` block:

- The job is marked `FAILED` (with `completedAt`) and the route returns 500 `Task exceeded retries` when either the
  error is a `BackgroundTaskExceededRetriesError`, or `retried >= maxRetries` and the error is not a
  `BackgroundTaskFailedError`.
- Otherwise the row goes back to `PENDING` and the same fire-and-forget POST is resent with `X-Job-Retry`. The route
  returns 200 in this case.

`BackgroundJob.maxRetries` defaults to `3` in [`schema.prisma`](../../packages/prisma/schema.prisma), and the
`BackgroundJob` row is created without overriding it. With the default, a plain failure is retried until `retried`
reaches 3, so the handler runs at most 4 times: the first run plus three retries.

**Stranded rows have no generic recovery.** A `PENDING` row whose initial POST or retry POST was dropped, or which
was rejected before the claim, is not re-driven by any code path in the local provider. The only re-drive in the
codebase is the seal-document sweep described below, and it works at the envelope level, not the row level.

### Retries inside a job: `runTask`

Handlers wrap side effects in `io.runTask(cacheKey, callback)`. In the local provider:

- The task row id is `task-<sha256 hex of cacheKey>--<job id>`, so task state is scoped to one `BackgroundJob`
  row.
- If the task is already `COMPLETED`, its stored result is returned without running the callback. This memoizes
  completed steps across retries of the same row.
- If `task.retried >= 3`, the call throws `BackgroundTaskExceededRetriesError`, and the job is marked `FAILED`. The
  limit of 3 is hardcoded in `runTask()`. The `BackgroundJobTask.maxRetries` column (default 3) exists in the schema
  but `runTask()` does not read it.
- Otherwise the callback runs. If it throws, the task row goes back to `PENDING` with `retried` incremented, and the
  call throws `BackgroundTaskFailedError`. That error bypasses the row-level `maxRetries` check, so the job is
  re-queued even when `retried >= maxRetries`. The task cap is what ends the cycle.

Net effect: a single task callback runs at most three times for one `BackgroundJob` row, and the row runs at most
four times before the task cap marks it `FAILED`. A failure outside any `runTask` call is bounded by the row-level
`maxRetries` instead.

### Cron polling

`defineJob()` registers each enabled definition that has `trigger.cron` into an in-memory list. Nothing is scheduled
until `startCron()` runs. `apps/remix/server/router.ts` calls `jobsClient.startCron()` once at server startup,
after all definitions are loaded. `JobClient.startCron` surfaces a provider initialization failure rather than
swallowing it, so a server does not run silently without its sweeps.

The poller is a single `setTimeout` loop. Each tick waits **30 seconds plus a random 0 to 5 seconds** and then
runs `processCronTick()`. For each cron job the tick:

1. Computes the cron slots due between `lastTickAt` and now with `cron-parser`.
2. Dispatches only the most recent due slot. Missed slots after downtime are not replayed.
3. Creates the `BackgroundJob` row with a deterministic id, `cron_` plus the first 24 hex characters of the SHA-256
   of `cron:<job id>:<slot ISO time>`.
4. Treats a Prisma `P2002` unique-constraint error as "another instance already enqueued this slot" and skips the
   dispatch. Concurrent instances therefore dispatch each slot at most once.
5. Calls `submitJobToEndpoint()` with the payload `{ scheduledFor }`.

The cron jobs registered in this revision are:

| Job id | Cron | Purpose |
| --- | --- | --- |
| `internal.seal-document-sweep` | `*/15 * * * *` | Re-triggers sealing for fully signed envelopes still `PENDING` |
| `internal.cleanup-rate-limits` | `*/15 * * * *` | Deletes `RateLimit` rows older than 24 hours, in batches of 10,000 |
| `internal.expire-recipients-sweep` | `*/15 * * * *` | Queues `internal.process-recipient-expired` for expired recipients |
| `internal.send-signing-reminders-sweep` | `*/15 * * * *` | Queues `internal.process-signing-reminder` for due reminders |
| `internal.scheduled-send-sweep` | `* * * * *` | Sends `DRAFT` document envelopes whose `scheduledAt` has passed |
| `internal.sync-email-domains` | `0 * * * *` | Re-checks `PENDING` email domains; re-registers them after 48 hours |
| `internal.directory-sync-sweep` | `0 9 * * *` | Directory sync sweep at 09:00 UTC |
| `internal.alert-organisation-seat-drift` | `0 0 * * *` | Daily seat-drift alert when billing is enabled |

The sweep and cron files live in `packages/lib/jobs/definitions/internal/`.

### BullMQ and Inngest differences

**BullMQ** ([`bullmq.ts`](../../packages/lib/jobs/client/bullmq.ts)) enqueues to the Redis queue `documenso-jobs`,
with a key prefix from `NEXT_PRIVATE_REDIS_PREFIX` (default `documenso`) and worker concurrency from
`NEXT_PRIVATE_BULLMQ_CONCURRENCY` (default 10). Each job is added with `attempts: 3` and exponential backoff from
1000 ms. Retry decisions use `job.opts.attempts`, not the row's `maxRetries`. The `BackgroundJob` row is still
updated to `PROCESSING`, `PENDING` on non-final failures, and `FAILED` on the final attempt. Crons are registered
with `upsertJobScheduler` when definitions load, so `startCron()` is a no-op. The `/api/jobs` handler serves only
the Bull Board UI under `/api/jobs/board`, which is admin-only outside development. Other paths under `/api/jobs`
return `OK`.

**Inngest** ([`inngest.ts`](../../packages/lib/jobs/client/inngest.ts)) registers each definition with
`createFunction`. Cron definitions use a cron trigger, and event definitions trigger on the job name. `triggerJob`
sends an event with `client.send`. `runTask` maps to `step.run`, and retries and scheduling belong to Inngest. This
path writes no `BackgroundJob` rows, so the local retry rules above do not apply. `startCron()` is inherited as a
no-op from [`base.ts`](../../packages/lib/jobs/client/base.ts).

## Seal-document job and sweep

### The seal job

`internal.seal-document` ([`seal-document.ts`](../../packages/lib/jobs/definitions/internal/seal-document.ts))
accepts `documentId`, optional `sendEmail`, `isResealing`, `isEarlyCompletion`, and `requestMetadata`. Its handler
runs the whole sealing step inside `io.runTask('seal-document', ...)`. Inside that task it:

- loads the envelope and rejects it when it has no items;
- marks CC recipients `SIGNED`;
- requires every non-CC recipient to be signed, or any recipient to be rejected, unless `isEarlyCompletion` is set;
- rejects envelopes with unsigned required fields unless the document is rejected or `isEarlyCompletion` is set;
- when `isResealing` is set, seals from each item's `initialData` so fields are not stacked twice;
- seals each item with `decorateAndSignPdf`, then writes the new document data, sets the envelope to `COMPLETED` or
  `REJECTED`, and writes the audit log inside one transaction.

Errors thrown inside the task, including "Document is not complete", unsigned required fields, and any PDF load
failure, count as task failures. Work after the task (the `DOCUMENT_COMPLETED` or `DOCUMENT_REJECTED` webhook and,
when applicable, the completed-email job) runs outside it. A retry after a failure in that post-step does not
re-seal, because the completed task returns its stored result.

### The sweep

[`seal-document-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document-sweep.handler.ts)
runs every 15 minutes and selects up to 100 envelopes (no explicit ordering) that:

- are `PENDING`, of type `DOCUMENT`, and not soft-deleted;
- have at least one recipient;
- have every non-CC recipient `SIGNED`, or any recipient `REJECTED`;
- have no recipient with `signedAt` in the last 15 minutes, to avoid racing the normal completion path.

For each match it calls `jobs.triggerJob` for `internal.seal-document` with `isResealing: true`, inside
`Promise.allSettled`. It does not await the seal jobs.

**Retries are unbounded across sweeps.** The handler's own comment says there is "No upper bound — if the initial
seal trigger was dropped (150ms timeout in local job provider), the sweep must keep retrying. The seal job's own
maxRetries handles truly broken PDFs." The first half is the design intent, and the code supports it. The second
half holds only within one dispatch. Each sweep re-trigger calls `triggerJob`, which creates a new `BackgroundJob`
row. The `retried` counter, the `maxRetries` limit, and the task rows (keyed by job id) all start from zero for each
new row. A seal that keeps failing, for example on a corrupt PDF, therefore fails up to three task attempts per row,
gets a new row on each 15-minute sweep, and is re-attempted indefinitely while the envelope stays `PENDING` and
matches the filter. Nothing in the codebase marks such an envelope as abandoned. Operators see the repeated rows
in the admin document-jobs view, which lists every `internal.seal-document` row for an envelope.

Do not add a time-based cutoff to the sweep without first deciding what happens to an envelope whose initial seal
was dropped. The sweep is currently the only recovery path for that case.

## PDF pipeline

### Where uploads are normalized

Uploads reach the pipeline through `putPdfFileServerSide` and `putNormalizedPdfFileServerSide` in
[`put-file.server.ts`](../../packages/lib/universal/upload/put-file.server.ts). Office uploads are converted to PDF
first, then parsed with `@libpdf/core`. Encrypted PDFs are decrypted before storage. The envelope creation routers
also import `convertToPdf` and `normalizePdf` directly.

[`normalize-pdf.ts`](../../packages/lib/server-only/pdf/normalize-pdf.ts) is the upload-time normalizer. For an
encrypted input it calls `decryptPdf`. It then merges split content streams with `mergePageContentStreams`, which
works around an `@libpdf/core` bug that can blank pages whose `/Contents` is an array. It calls `flattenLayers()`
and, when `flattenForm` is true (the default), calls `form.flatten()` and `flattenAnnotations()`.

Form flattening is set per envelope type. `create-envelope-items.ts` passes `flattenForm: envelope.type !== 'TEMPLATE'`,
and `replace-envelope-item-pdf.ts` does the same. Templates keep their AcroForm fields so the editor can map them.
Some template paths pass `flattenForm: false` explicitly.

### Seal path: flatten all, then remove the AcroForm

The seal path does not share the upload normalizer. `decorateAndSignPdf` in
[`seal-document.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document.handler.ts) does the
following for the default (V2) path:

1. Merges content streams and calls `pdfDoc.flattenAll()`, then upgrades to PDF 1.7.
2. Adds a rejection stamp if needed, and copies in the certificate and audit-log pages when enabled.
3. Draws the field overlays for V2 fields with `drawPage`.
4. Calls `mergePageContentStreams`, then `flattenAll()` again.
5. Calls `pdfDoc.context.catalog.removeAcroForm()`. The handler's comment says `flattenAll` misses some
   Word-origin `/Tx` fields, so the whole AcroForm dictionary is removed so that no interactive fields survive into
   the signed PDF.
6. Saves, signs with `signPdf`, and stores the result as a new document data record.

The seal path does not call `form.flatten()` on the `@libpdf/core` document. The legacy V1 insertion branch is the
exception. It builds a separate `@cantoo/pdf-lib` document and calls `legacy_pdfLibDoc.getForm().flatten()` on it.
The code comment notes that every field there was created by pdf-lib, so the `@libpdf/core` flatten issue does not
apply.

### DOCX and DOC to PDF with LibreOffice

[`convert-to-pdf.ts`](../../packages/lib/server-only/utils/convert-to-pdf.ts) converts Word uploads with
`soffice --headless --convert-to pdf`. The steps are:

1. **Size.** Inputs over `MAX_CONVERSION_SIZE` (25 MB) throw `CONVERSION_FAILED` before any work.
2. **Magic bytes.** Content must start with the OOXML ZIP header `PK\x03\x04` or the OLE2/CFBF header
   `\xD0\xCF\x11\xE0`. Anything else throws `INVALID_DOCUMENT_FILE`.
3. **Binary.** `findBinary('soffice')` resolves the binary (see below).
4. **Isolated profile.** The input is written into a `mkdtemp` directory, and LibreOffice is started with
   `-env:UserInstallation` pointing at a `profile` directory inside that temp dir. The container user has no
   writable home directory, so the default profile cannot be created.
5. **Serialized run.** The `soffice` call goes through a module-level promise chain (`enqueue`), so conversions in one
   process never run concurrently. Each call has a 60 s timeout (`CONVERSION_TIMEOUT_MS`).
6. **Output check.** If `input.pdf` does not exist after the run, the call throws `CONVERSION_FAILED`. A killed
   process maps to `CONVERSION_TIMEOUT`, and any other failure maps to `CONVERSION_FAILED` with the original message.
7. **Cleanup.** The temp directory is removed in `finally`.

Both `putPdfFileServerSide` and `putNormalizedPdfFileServerSide` call `convertToPdf` when the upload is a DOCX or DOC.
The DOCX option in the upload dropzones is hardcoded, so the LibreOffice path is the one that handles Word
uploads in this revision.

### Encrypted PDFs with qpdf

[`decrypt-pdf.ts`](../../packages/lib/server-only/utils/decrypt-pdf.ts) runs `qpdf --password=<password> --decrypt`
on a private temp directory with mode `0600`, using an empty password by default. The process has a 30 s timeout
that kills it with `SIGKILL`. Failures map to codes:

- exit code 2 (wrong or missing password) throws `ENCRYPTED_DOCUMENT_REQUIRES_PASSWORD`;
- a timeout throws `DECRYPTION_TIMEOUT`;
- any other failure throws `DECRYPTION_FAILED`.

Callers are `normalizePdf`, the upload path in `put-file.server.ts`, and the AcroForm detection in
`detect-acroform-fields.ts`.

### Binary lookup and missing dependencies

[`find-binary.ts`](../../packages/lib/server-only/utils/find-binary.ts) resolves `soffice` and `qpdf` in this order:

1. A cache from a previous lookup, re-checked for executability on each use.
2. `which` on POSIX or `where` on Windows, using the first absolute path it returns.
3. Known install paths: `/usr/bin/soffice`, `/usr/bin/libreoffice`, the macOS app bundle and Homebrew paths, and
   `/snap/bin/libreoffice` for `soffice`; `/usr/bin/qpdf`, `/opt/homebrew/bin/qpdf`, and `/usr/local/bin/qpdf` for
   `qpdf`.

If none match, it throws `AppError` with code `DEPENDENCY_MISSING`. The message names the binary and includes
install commands for Debian, RHEL, and macOS. Any conversion or decryption that needs the missing binary fails with
this code, and the same error appears at the first call, not at startup.

### Gotenberg-backed conversion module (present, not wired)

[`packages/lib/server-only/document-conversion/`](../../packages/lib/server-only/document-conversion/) contains a
second DOCX path that posts to a Gotenberg-compatible service at `/forms/libreoffice/convert`. It is gated on
`NEXT_PRIVATE_DOCUMENT_CONVERSION_URL`, uses optional basic-auth credentials, and has a 30 s default timeout.
`gotenberg.ts` sets `exportFormFields` to `false` so Word content controls are rendered as text rather than as
AcroForm fields. `circuit-breaker.ts` fails fast for 30 s after any failure. The module's index says it is the entry
point for upload routes. No caller in `packages/` or `apps/` imports `convertToPdf` from that module in this
revision, so uploads still use the LibreOffice path above. Operators who read the self-hosting docs should know that
setting `NEXT_PRIVATE_DOCUMENT_CONVERSION_URL` does not change how DOCX uploads are converted here.

## Build, CI, and image dependencies

The runtime image installs the three dependencies in one step in [`docker/Dockerfile`](../../docker/Dockerfile):
`libreoffice-writer` (which provides `soffice`), `font-liberation` (metric-compatible Arial, Times, and Courier
substitutes for Word documents), and `qpdf`.

Two pipelines check that the image has them before accepting it:

- The CI `build_docker` job in [`ci.yml`](../../.github/workflows/ci.yml) runs `command -v soffice`,
  `command -v qpdf`, and `fc-list | grep -iq liberation` against the built image.
- The PSD401 build in [`build-psd401.yml`](../../.github/workflows/build-psd401.yml) runs the same three checks
  before it pushes the image.

These checks prove the binaries are on `PATH` and the fonts are installed. They do not run a conversion. A missing
binary still shows up at runtime as `DEPENDENCY_MISSING`.

## Tests

- Unit tests for the converters mock `findBinary` and `child_process`, for example
  [`convert-to-pdf.test.ts`](../../packages/lib/server-only/utils/convert-to-pdf.test.ts) and
  [`decrypt-pdf.test.ts`](../../packages/lib/server-only/utils/decrypt-pdf.test.ts). They do not need the binaries.
- Integration tests use real binaries and skip with `describe.skipIf(!binaryExists(...))` when the binary is absent:
  [`convert-to-pdf.integration.test.ts`](../../packages/lib/server-only/utils/convert-to-pdf.integration.test.ts) and
  [`decrypt-pdf.integration.test.ts`](../../packages/lib/server-only/utils/decrypt-pdf.integration.test.ts). A
  developer machine without LibreOffice or qpdf therefore passes these tests without running them.
- [`client.test.ts`](../../packages/lib/jobs/client/client.test.ts) covers the `JobClient.startCron` behavior, both
  the rethrow on provider initialization failure and the normal start.

## Operations notes

- Confirm `NEXT_PRIVATE_INTERNAL_WEBAPP_URL` points at an address the app can reach from itself, because every local
  job is delivered by an HTTP POST to that address.
- Watch for `BackgroundJob` rows stuck in `PENDING`. A dropped POST or a rejected payload leaves the row there, and
  only the seal-document sweep re-drives its envelopes.
- Watch for repeated `FAILED` `internal.seal-document` rows for one envelope. Each sweep cycle adds one row for a
  seal that keeps failing.
- For the image and environment variables that control these dependencies, see
  [Deployment](../operations/deployment.md). For the data model behind `BackgroundJob`, `BackgroundJobTask`, and
  envelope status, see [Data Model](data-model.md).

## Source references

- Job client: [`packages/lib/jobs/client/local.ts`](../../packages/lib/jobs/client/local.ts),
  [`bullmq.ts`](../../packages/lib/jobs/client/bullmq.ts), [`inngest.ts`](../../packages/lib/jobs/client/inngest.ts),
  [`client.ts`](../../packages/lib/jobs/client/client.ts)
- Seal sweep: [`seal-document-sweep.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document-sweep.handler.ts)
- Seal handler: [`seal-document.handler.ts`](../../packages/lib/jobs/definitions/internal/seal-document.handler.ts)
- Conversion: [`convert-to-pdf.ts`](../../packages/lib/server-only/utils/convert-to-pdf.ts),
  [`decrypt-pdf.ts`](../../packages/lib/server-only/utils/decrypt-pdf.ts),
  [`find-binary.ts`](../../packages/lib/server-only/utils/find-binary.ts)
- Gotenberg module: [`docx-to-pdf.ts`](../../packages/lib/server-only/document-conversion/docx-to-pdf.ts),
  [`gotenberg.ts`](../../packages/lib/server-only/document-conversion/gotenberg.ts)
- Normalization: [`normalize-pdf.ts`](../../packages/lib/server-only/pdf/normalize-pdf.ts)
- Upload pipeline: [`put-file.server.ts`](../../packages/lib/universal/upload/put-file.server.ts)
- Image and CI: [`docker/Dockerfile`](../../docker/Dockerfile), [`ci.yml`](../../.github/workflows/ci.yml),
  [`build-psd401.yml`](../../.github/workflows/build-psd401.yml)
