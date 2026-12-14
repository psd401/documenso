---
type: Overview
title: Documenso (PSD401 Fork) Quickstart
description: >
  Entry point and task-routing map for the PSD401 Documenso fork: what the fork is, how to start the local
  stack, which test commands exist (per-package vitest, Playwright E2E, binary-gated integration tests),
  and which wiki page to read for each kind of change.
tags: [overview, psd401, documenso, e-signature, quickstart, onboarding, testing]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-164e2da859b5277df81c7d94
    resource: repo://.github/workflows/ci.yml
  - id: openwiki-source-95b6dc7c567aa3f9d679b80a
    resource: repo://.github/workflows/e2e-tests.yml
  - id: openwiki-source-8037e2358a2c4f9b2c722a11
    resource: repo://AGENTS.md
  - id: openwiki-source-c857225ca0a87346c00c68f3
    resource: repo://apps/remix/package.json
  - id: openwiki-source-b7ed7030ff675f7d2fea0739
    resource: repo://deploy/docker-compose.dev.yml
  - id: openwiki-source-6743b7d2e4b6d4062b3c4972
    resource: repo://docker/development/compose.yml
  - id: openwiki-source-7f1ca00753e95588bc8efa39
    resource: repo://docker/Dockerfile
  - id: openwiki-source-ad9f096f35cad4d8a827542e
    resource: repo://docs/superpowers/plans/2026-05-19-google-directory-sync.md
  - id: openwiki-source-8ff15afd49082be7e3cb3717
    resource: repo://docs/superpowers/specs/2026-05-19-google-directory-sync-design.md
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-1372fc380280b5019b3fd2f5
    resource: repo://packages/app-tests/e2e/fixtures/authentication.ts
  - id: openwiki-source-96d4c62df51088f0839b70c5
    resource: repo://packages/app-tests/package.json
  - id: openwiki-source-e2d851d101ba7d2c79e7aee8
    resource: repo://packages/app-tests/playwright.config.ts
  - id: openwiki-source-8fe81da9e7b6f086d9fe6ead
    resource: repo://packages/lib/constants/document-conversion.ts
  - id: openwiki-source-8a6b9672d6ca325e946caec0
    resource: repo://packages/lib/package.json
  - id: openwiki-source-b2f4d4eec4c9ba052f94b159
    resource: repo://packages/lib/server-only/document-conversion/index.ts
  - id: openwiki-source-9cf323bb0652a755dfbaa431
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.integration.test.ts
  - id: openwiki-source-3425691a67f0a71b141e07be
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.ts
  - id: openwiki-source-3a17be8e94f8234a7cec0c27
    resource: repo://packages/lib/server-only/utils/test-helpers.ts
  - id: openwiki-source-d95f636d2adf002445f1bfbf
    resource: repo://packages/lib/universal/upload/put-file.server.ts
  - id: openwiki-source-24d5ddf13cd4c74abdac3f5f
    resource: repo://packages/lib/utils/env.ts
  - id: openwiki-source-32da020aaec152650a89492f
    resource: repo://packages/lib/vitest.config.ts
  - id: openwiki-source-f47e92dec14f4e9d9714bc64
    resource: repo://packages/trpc/server/envelope-router/create-envelope.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Documenso (PSD401 Fork) Quickstart

Peninsula School District No. 401's fork of [Documenso](https://documenso.com), an open-source e-signature
platform. The district runs it in place of DocuSign for signature workflows (Technology Use Agreements,
transfer forms, HR paperwork). The root `package.json` is at version `2.18.0`. The fork keeps Documenso's
Enterprise Edition feature set available, gates Stripe billing behind a flag instead of removing it, and adds
PSD401-specific identity provisioning (Google SSO auto-join, Google Directory Sync, directory-to-group
mappings).

This wiki covers fork behavior, identity provisioning, and operations. It does not re-document upstream
Documenso UI workflows.

## Quick start (local development)

Node `>=24.0.0` and npm `>=11.17.0` are required by the root `engines` field. The repository pins
`packageManager` to `npm@11.19.1`, and the scripts and CI use npm. A `bun.lock` file is present, but npm is the
command path to use.

```bash
# Start Postgres, Inbucket, Redis, and Gotenberg
docker compose -f docker/development/compose.yml up -d

# Install deps, run migrations, seed the DB
npm ci
npm run prisma:migrate-dev
npm run prisma:seed

# Compile translations, then start the Remix dev server
npm run dev
```

The root scripts bundle these steps: `npm run dx` runs `npm ci`, `dx:up`, `prisma:migrate-dev`, and
`prisma:seed`. `npm run d` runs `dx`, then `translate:compile`, then `dev`. Copy `.env.example` to `.env`
first when a local env file is needed; CI does the same before its runs.

The dev compose file (`docker/development/compose.yml`) starts:

- Postgres 15 on host port `54320`.
- Inbucket as the local SMTP catcher (web UI `9000`, SMTP `2500`).
- Redis 8 on host port `63790`, for the BullMQ jobs provider.
- Gotenberg on host port `3005`, with HTTP basic auth (`documenso` / `password` in dev defaults).
- MinIO only under the opt-in `s3` profile. PSD401 stores uploads in the database, so MinIO is not started by
  default.

Gotenberg is the document-conversion service described in
[architecture/jobs-and-pdf-pipeline.md](architecture/jobs-and-pdf-pipeline.md). Before assuming it performs
DOCX conversion, check the code path you are changing. See [Document conversion caveat](#document-conversion-caveat)
below.

An alternative container-based dev stack, closer to what runs at `documenso-dev.psd401.net`, lives at
[`deploy/docker-compose.dev.yml`](../deploy/docker-compose.dev.yml). It builds the production
`docker/Dockerfile` image locally and points it at a Postgres 17 container and an Inbucket mail catcher. Billing
is enabled there with `NEXT_PUBLIC_FEATURE_BILLING_ENABLED: 'true'` so enterprise feature gates can be
exercised. That file also contains hard-coded development secrets. Do not reuse them outside local testing.

Use the wiki's [operations/deployment.md](operations/deployment.md) page for environment details beyond
local development.

## Type checks and lint

- Type check: `npx tsc --noEmit`, as AGENTS.md recommends. Run it against the package you changed when that is
  enough.
- Lint and format: `npm run lint` (Biome `check .`), `npm run format`.
- Do not run `npm run build` to verify a change. AGENTS.md says builds take about two minutes and should run
  only when asked. Build output is required for E2E runs (see [Tests](#tests)).

## Tests

The root `package.json` has no plain `test` script, so `npm run test` at the root is not a valid command.
Run tests per package:

```bash
# Unit + integration for the shared lib package (vitest "run" mode)
npm run test -w @documenso/lib

# End-to-end (Playwright). Requires a built app; see below.
npm run test:e2e -w @documenso/app-tests

# Single E2E spec in dev mode, and the UI runner
npm run test:dev -w @documenso/app-tests -- <spec-path>
npm run test-ui:dev -w @documenso/app-tests
```

- **Unit and integration (vitest).** [`packages/lib/vitest.config.ts`](../packages/lib/vitest.config.ts)
  defines two projects. `unit` covers `*.test.ts` with a 5 s timeout. `integration` covers
  `*.integration.test.ts` with a 60 s test timeout and a 30 s hook timeout. `packages/signing` has its own
  `test` script (`vitest`, watch mode by default).
- **Binary-gated integration tests.** Tests that need `soffice` or `qpdf` skip themselves when the binary is
  missing, using `describe.skipIf(!binaryExists(...))` from
  [`test-helpers.ts`](../packages/lib/server-only/utils/test-helpers.ts). For example,
  [`convert-to-pdf.integration.test.ts`](../packages/lib/server-only/utils/convert-to-pdf.integration.test.ts)
  skips without `soffice`. A skipped suite is not a passing LibreOffice or qpdf check.
- **Playwright E2E.** Tests live in `packages/app-tests/e2e` and run in three projects: `api`
  (`e2e/api/**`, 10 workers), `license` (serial, because specs share a license file), and `ui` (everything
  else). The default fixture signs in with email and password as `example@documenso.com` (password
  `password`), bypassing Google OAuth. See
  [`authentication.ts`](../packages/app-tests/e2e/fixtures/authentication.ts).
- **E2E needs a built app.** `test:e2e` uses `start-server-and-test` to launch
  `npm run start -w @documenso/remix`, which runs `node build/server/main.js`. Build the Remix app first, or
  follow CI, which runs `npm run ci` (build of `@documenso/remix`, then `test:e2e`).

Choose the narrowest test for a change. Use vitest for pure lib logic and integration tests that call real
binaries. Use Playwright only for flows that need the browser, the server, or the database. See
[testing/test-strategy.md](testing/test-strategy.md) for the layer-by-layer strategy and the CI gates.

## Document conversion caveat

Office uploads (`.docx`/`.doc`) are converted by `convertToPdf` in
[`convert-to-pdf.ts`](../packages/lib/server-only/utils/convert-to-pdf.ts). That function runs a local
`soffice` binary found through `findBinary`. Both upload entry points call it:
[`put-file.server.ts`](../packages/lib/universal/upload/put-file.server.ts) and
[`create-envelope.ts`](../packages/trpc/server/envelope-router/create-envelope.ts).

Setting `NEXT_PRIVATE_DOCUMENT_CONVERSION_URL` (Gotenberg) controls whether DOCX is offered as an accepted
upload type in the client. The Gotenberg client under
[`server-only/document-conversion/`](../packages/lib/server-only/document-conversion/docx-to-pdf.ts) is not
called from the upload pipeline. Treat "DOCX conversion" as a local LibreOffice dependency when debugging
upload failures. The runtime image must ship `soffice` and `qpdf`; CI checks both, plus Liberation fonts, after
building the Docker image.

## Architecture at a glance

- **Monorepo**: npm workspaces + Turborepo, `apps/*` and `packages/*`. See
  [architecture/overview.md](architecture/overview.md).
- **Data model**: documents are wrapped in `Envelope` records that hold one or more `EnvelopeItem`s
  (multi-document signing packets), plus `Recipient`, `Field`, and `Folder`. See
  [architecture/data-model.md](architecture/data-model.md).
- **Signing lifecycle**: creation, send, recipient signing, reminders, expiry, sealing, and completion. See
  [workflows/document-signing-lifecycle.md](workflows/document-signing-lifecycle.md).
- **Background jobs and PDF pipeline**: the local, BullMQ, and Inngest job providers, plus DOCX-to-PDF
  conversion (LibreOffice) and encrypted-PDF decryption (qpdf). See
  [architecture/jobs-and-pdf-pipeline.md](architecture/jobs-and-pdf-pipeline.md).
- **Identity**: Google SSO with auto-join to the PSD401 organisation, Google Directory Sync, and an
  admin-managed directory-to-group mapping. See
  [identity/sso-and-provisioning.md](identity/sso-and-provisioning.md) and
  [identity/teams-and-access.md](identity/teams-and-access.md).
- **Fork-specific changes**: Enterprise Edition features unlocked, billing gated by flags, and self-hosted
  plan limits raised. See [fork/changes.md](fork/changes.md).
- **Integrations**: public API v2 with team-scoped tokens, and n8n automation. See
  [integrations/api-and-n8n.md](integrations/api-and-n8n.md).
- **Operations**: local dev, the on-prem dev container stack, GHCR image builds, AWS production, and backups.
  See [operations/deployment.md](operations/deployment.md).

## Task routing

| If you are changing... | Read first |
|---|---|
| Prisma schema, persistence, or entity invariants | [architecture/data-model.md](architecture/data-model.md) |
| Request surfaces (Remix/Hono, REST v1, tRPC, jobs endpoint) and package dependencies | [architecture/overview.md](architecture/overview.md) |
| Jobs, cron sweeps, retries, DOCX/encrypted PDF handling | [architecture/jobs-and-pdf-pipeline.md](architecture/jobs-and-pdf-pipeline.md) |
| Sending, signing, reminders, expiry, sealing, or completion | [workflows/document-signing-lifecycle.md](workflows/document-signing-lifecycle.md) |
| Google sign-in, auto-join, or directory sync | [identity/sso-and-provisioning.md](identity/sso-and-provisioning.md) |
| Organisations, teams, groups, roles, or enterprise limits | [identity/teams-and-access.md](identity/teams-and-access.md) |
| Behavior the fork deliberately differs on from upstream (avoid reverting it) | [fork/changes.md](fork/changes.md) |
| Public API v2, API tokens, `folderId` filtering, or n8n | [integrations/api-and-n8n.md](integrations/api-and-n8n.md) |
| Env vars, containers, GHCR images, AWS, or backups | [operations/deployment.md](operations/deployment.md) |
| Adding or choosing tests, or CI gates | [testing/test-strategy.md](testing/test-strategy.md) |

## Repo-level docs worth knowing about

| Path | Purpose |
|------|---------|
| [`AGENTS.md`](../AGENTS.md) | Agent guidelines: commands, code style, tRPC and Remix conventions, and the no-build rule |
| [`ARCHITECTURE.md`](../ARCHITECTURE.md) | Upstream-authored architecture diagram and API, job, and provider reference. Still a useful companion to this wiki |
| [`docs/superpowers/specs/`](../docs/superpowers/specs/) and [`docs/superpowers/plans/`](../docs/superpowers/plans/) | Design specs and implementation plans for fork features (team merge, field transparency, Google Directory Sync and phase 2, AWS cutover) |
| [`docs/feature-backlog.md`](../docs/feature-backlog.md) | Requested features that are not yet built |

There is no `CLAUDE.md` at the repository root. Use `AGENTS.md` for agent guidance.

## What this wiki does not re-document

This wiki focuses on what is PSD401-specific or load-bearing for operating the fork: identity and
provisioning, the fork's deviations from upstream, and day-to-day operations. It does not re-document upstream
Documenso's UI workflows, the full tRPC or REST API surface, or every provider option. For provider options,
see `ARCHITECTURE.md` and the upstream docs in `apps/docs`.
