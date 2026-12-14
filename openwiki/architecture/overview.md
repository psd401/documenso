---
type: Overview
title: System Architecture Overview
description: >
  Map of the Documenso monorepo's apps and packages, the four request surfaces (REST v1, tRPC v2, internal tRPC, jobs callback) and the React Router UI, how the core packages depend on each other, and the vocabulary used by the other architecture pages.
tags: [architecture, monorepo, remix, hono, trpc, rest-api, jobs, packages]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-a37a9dc1d2fd6f1163db0618
    resource: repo://apps/remix/app/root.tsx
  - id: openwiki-source-c857225ca0a87346c00c68f3
    resource: repo://apps/remix/package.json
  - id: openwiki-source-0623c23cb797cf30de69f190
    resource: repo://apps/remix/server/main.js
  - id: openwiki-source-eff06c686490878c63aaf026
    resource: repo://apps/remix/server/router.ts
  - id: openwiki-source-48970ba94ad65be1c09d84b2
    resource: repo://apps/remix/server/trpc/hono-trpc-open-api.ts
  - id: openwiki-source-ccd1068b4424bd30aa69e8e9
    resource: repo://apps/remix/server/trpc/hono-trpc-remix.ts
  - id: openwiki-source-362e06c30ccfdafd87339cb0
    resource: repo://ARCHITECTURE.md
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-cd9167ee87349623e1cbbed1
    resource: repo://packages/api/hono.ts
  - id: openwiki-source-29d36de6d331147ccf8540ce
    resource: repo://packages/api/package.json
  - id: openwiki-source-96d4c62df51088f0839b70c5
    resource: repo://packages/app-tests/package.json
  - id: openwiki-source-167b8e73b62096c174908d3d
    resource: repo://packages/auth/package.json
  - id: openwiki-source-0fe7de29669b9942117f8f88
    resource: repo://packages/ee/FEATURES
  - id: openwiki-source-6a12c6e8ef9e4a8405d87f08
    resource: repo://packages/ee/package.json
  - id: openwiki-source-a13b0248be95f93ac1075999
    resource: repo://packages/email/mailer.ts
  - id: openwiki-source-d59386ea975acf4badd7225e
    resource: repo://packages/lib/client-only/providers/session.tsx
  - id: openwiki-source-7d9340e7c832b68d52cc785a
    resource: repo://packages/lib/constants/app.ts
  - id: openwiki-source-29b3da8e4a32c5386ab41924
    resource: repo://packages/lib/jobs/client.ts
  - id: openwiki-source-d43df5ba024d6a63503a0739
    resource: repo://packages/lib/jobs/client/client.ts
  - id: openwiki-source-369a4f99bdfdd7dc77060572
    resource: repo://packages/lib/jobs/client/local.ts
  - id: openwiki-source-58cfef873f2295640f5894ec
    resource: repo://packages/lib/jobs/definitions/internal/seal-document.handler.ts
  - id: openwiki-source-4842fd5e9e157f8195769110
    resource: repo://packages/lib/jobs/definitions/internal/sync-email-domains.handler.ts
  - id: openwiki-source-8a6b9672d6ca325e946caec0
    resource: repo://packages/lib/package.json
  - id: openwiki-source-3fbb7675b9a7f6421232528a
    resource: repo://packages/lib/server-only/license/assert-licensed-for.ts
  - id: openwiki-source-2a91b02999442717140f1242
    resource: repo://packages/lib/server-only/license/license-client.ts
  - id: openwiki-source-c64a5d1953880a96a3254d7f
    resource: repo://packages/lib/server-only/team/get-team-members.ts
  - id: openwiki-source-d95f636d2adf002445f1bfbf
    resource: repo://packages/lib/universal/upload/put-file.server.ts
  - id: openwiki-source-f5886d4dd77b1e33e199c0fc
    resource: repo://packages/prisma/index.ts
  - id: openwiki-source-0577340d3cd06ac8abe52c6e
    resource: repo://packages/prisma/package.json
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-a14cdf2e72eeea1e5d8c0dff
    resource: repo://packages/signing/index.ts
  - id: openwiki-source-d07f4bad101bd8474e5fe34b
    resource: repo://packages/signing/package.json
  - id: openwiki-source-3fee00e3ab02f5230b635d63
    resource: repo://packages/trpc/package.json
  - id: openwiki-source-a99206a8e74fc28b082d30e3
    resource: repo://packages/trpc/server/context.ts
  - id: openwiki-source-5308933632a386736cc451bc
    resource: repo://packages/trpc/server/open-api.ts
  - id: openwiki-source-594c342edf7c1dc702598489
    resource: repo://packages/trpc/server/router.ts
  - id: openwiki-source-15b2f7706d0c12f68dc31709
    resource: repo://packages/trpc/server/trpc.ts
  - id: openwiki-source-a89b49e4b50a12dfda1999b3
    resource: repo://packages/ui/package.json
  - id: openwiki-source-440ae1e215cb02721dda855c
    resource: repo://turbo.json
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# System architecture overview

Documenso is an npm-workspaces monorepo orchestrated by Turborepo. One server process, the Remix app in `apps/remix`, serves the React UI and every HTTP surface through a single Hono application. The business logic lives in `packages/lib`; `packages/trpc` and `packages/api` are thin adapters that expose it over HTTP; `packages/prisma` owns persistence.

This repository is a PSD401 fork of Documenso. Fork-only changes are described in [fork/changes.md](../fork/changes.md). The repository's own [ARCHITECTURE.md](../../ARCHITECTURE.md) is a broader reference; this page re-verifies its claims against source and records where the source differs.

## Monorepo layout

`apps/` contains three applications:

| App | Package name | Role |
|---|---|---|
| `apps/remix` | `@documenso/remix` | The deployed app: React Router (Remix) SSR UI plus the Hono server in `apps/remix/server`. |
| `apps/openpage-api` | `@documenso/openpage-api` | A separate Next.js app, not part of the main request path. |
| `apps/docs` | `@documenso/docs` | The documentation site. |

`packages/` contains the shared libraries. The ones that matter for request handling and layering:

| Package | Role |
|---|---|
| `@documenso/lib` | Core logic. Subfolders `server-only/`, `client-only/`, `universal/`, plus `jobs/` (background job system) and `constants/`. |
| `@documenso/trpc` | tRPC routers under `server/` (`router.ts` merges them), used for both the internal API and the v2 OpenAPI API. |
| `@documenso/api` | Hono-mounted REST API v1 built on ts-rest (`hono.ts`, `v1/`). |
| `@documenso/prisma` | `schema.prisma`, migrations, seeds, the Prisma client and a Kysely instance over the same datasource. |
| `@documenso/auth` | Sessions, OAuth via Arctic, WebAuthn passkeys. Mounted at `/api/auth`. |
| `@documenso/signing` | PDF signing transports: local P12 file or Google Cloud KMS. |
| `@documenso/email` | Email templates and the Nodemailer transport selection. |
| `@documenso/ee` | Enterprise Edition feature code under a commercial license. |
| `@documenso/ui` | Shared React component library. |

Supporting packages are `@documenso/assets`, `@documenso/app-tests` (Playwright end-to-end tests), `@documenso/tailwind-config`, and `@documenso/tsconfig`.

Root `package.json` declares the workspaces as `apps/*` and `packages/*`. `turbo.json` makes `build` depend on `prebuild` and on `^build` of workspace dependencies, and marks `dev` and `start` as persistent tasks.

## Layered architecture

```mermaid
flowchart TD
    Client["Browser or API client"] --> Hono["Hono server in apps/remix/server"]
    Hono --> UI["React Router SSR routes"]
    Hono --> V1["/api/v1 ts-rest in packages/api"]
    Hono --> V2["/api/v2 and /api/v2-beta tRPC OpenAPI"]
    Hono --> IntTrpc["/api/trpc internal tRPC"]
    Hono --> Jobs["/api/jobs job callback"]
    UI --> Trpc["appRouter in packages/trpc"]
    IntTrpc --> Trpc
    V2 --> Trpc
    V1 --> Lib["@documenso/lib core logic"]
    Trpc --> Lib
    Jobs --> Lib
    Auth["@documenso/auth"] --> Lib
    Ee["@documenso/ee enterprise code"] --> Lib
    Lib --> Prisma["@documenso/prisma Prisma and Kysely"]
    Lib --> Signing["@documenso/signing"]
    Lib --> Email["@documenso/email"]
```

Caption: request surfaces (top) reach core logic only through `@documenso/trpc` or `@documenso/api`; `@documenso/lib` is the common core; persistence is reached only through `@documenso/prisma`.

The layering is a convention with exceptions. See [Package dependencies](#package-dependencies) below.

## Package dependencies

Declared workspace dependencies, read from each `package.json`:

- `@documenso/lib` depends on `@documenso/assets`, `@documenso/email`, `@documenso/prisma`, and `@documenso/signing`.
- `@documenso/trpc`, `@documenso/api`, `@documenso/auth`, and `@documenso/ee` each depend on `@documenso/lib` and `@documenso/prisma`.
- `@documenso/ui` depends on `@documenso/lib`.
- `@documenso/prisma` declares no workspace dependency.
- `@documenso/remix` depends on the adapter, feature and UI packages (`api`, `auth`, `ee`, `lib`, `prisma`, `trpc`, `ui`, and others).

Source imports go further than the declarations:

- `@documenso/lib` imports runtime code from `@documenso/ee` in internal job handlers (for example `seal-document.handler.ts` and the email-domain and seat-sync handlers). `@documenso/ee` depends on `@documenso/lib`, so this is a two-way relationship. `lib/package.json` does not declare `@documenso/ee`.
- `@documenso/lib` imports types from `@documenso/trpc` on the server (for example `get-team-members.ts`), and client providers under `client-only/` import runtime `trpc` clients from `@documenso/trpc`. `@documenso/trpc` is not declared in `lib/package.json`.
- `@documenso/signing` imports `@documenso/lib/constants/app`, but does not declare `@documenso/lib`.
- `@documenso/api/hono.ts` imports the type `HonoEnv` from `@documenso/remix/server/router`.

These resolve because npm workspaces hoist every package. When you move code between packages, treat the declared graph as the intended layering and check the imports as well.

## Request surfaces

Every request enters the Hono app built in `apps/remix/server/router.ts`, which is the default export for the build. Hono middleware runs first (context storage, per-request security headers and nonce, request ID, request logger). Then the routes below are mounted in this order. Paths are shown without the optional `NEXT_PUBLIC_BASE_PATH` prefix.

| Prefix | Mount in `router.ts` | Handler | Notes |
|---|---|---|---|
| `/api/auth` | `app.route('/api/auth', auth)` | `@documenso/auth` | Sign-in and OAuth flows. |
| `/api/files` | `app.route('/api/files', filesRoute)` | `server/api/files` | Upload-PDF is rate-limited. |
| `/api/ai` | `app.route('/api/ai', aiRoute)` | `server/api/ai` | AI routes, rate-limited. |
| `/api/csc` | `app.route('/api/csc', csc)` | `@documenso/ee` | CSC OAuth routes. |
| `/api/v1` | `app.route('/api/v1', tsRestHonoApp)` | ts-rest `ApiContractV1` | REST v1, CORS and rate limit. |
| `/api/jobs/*` | `app.use('/api/jobs/*', jobsClient.getApiHandler())` | active job provider | Job callback, see [Background jobs](#background-jobs). |
| `/api/trpc/*` | `app.use('/api/trpc/*', reactRouterTrpcServer)` | `appRouter` via `@hono/trpc-server` | Internal tRPC for the UI, endpoint `/api/trpc`. |
| `/api/v2` and `/api/v2-beta` | `app.route('/api/v2', downloadRoute)` then `openApiTrpcServerHandler` | `appRouter` via trpc-to-openapi | Public v2 API, CORS and rate limit. |
| everything else | `handle(build, server, { getLoadContext })` in `server/main.js` | React Router SSR | UI routes under `apps/remix/app/routes`. |

Points to know:

- **REST v1** (`packages/api/hono.ts`): `/openapi` redirects to an external documentation site, `/openapi.json` returns the generated `OpenAPIV1` document, `/me` checks API credentials, and `/zapier/*` provides three Zapier endpoints. All other v1 paths go through `fetchRequestHandler` with the `ApiContractV1` contract. `ARCHITECTURE.md` labels v1 "deprecated but maintained"; the source has no deprecation marker of its own.
- **Public v2 API** (`apps/remix/server/trpc/hono-trpc-open-api.ts`): `/api/v2/openapi.json` and `/api/v2-beta/openapi.json` both return `openApiDocument`, generated from the same `appRouter` by `trpc-to-openapi` and titled "Documenso v2 API". `/api/v2-beta` differs from `/api/v2` only in its endpoint prefix; `isBeta` changes the URL used, not the router. Routes registered before the generic `/api/v2/*` catch-all, such as the download routes, take precedence because tRPC-to-OpenAPI cannot express their return types.
- **Internal tRPC** (`apps/remix/server/trpc/hono-trpc-remix.ts`): `reactRouterTrpcServer` uses the same `appRouter`, with `requestSource: 'app'`. The `endpoint` must include the base path because the adapter slices the URL pathname.
- **Base path**: `NEXT_PUBLIC_BASE_PATH` sets the Hono `basePath` and is prefixed by `formatPath` for internal fetches, for example the local job callback and the upload request.

Several of these routes are also summarized in [integrations/api-and-n8n.md](../integrations/api-and-n8n.md).

## Request lifecycle inside the server

1. The Remix root loader (`apps/remix/app/root.tsx`) calls `getOptionalSession(request)`. For an authenticated user it then loads organisations with `getOrganisationSession`. Route groups such as `_authenticated+`, `_unauthenticated+`, `_recipient+` (signing links), `_profile+`, `_share+`, `embed+`, and `api+` live under `apps/remix/app/routes`.
2. tRPC calls build their context in `packages/trpc/server/context.ts`. `createTrpcContext` resolves the session with `getOptionalSession`, reads an optional `x-team-id` header (non-numeric values become `undefined`), and records the `requestSource` (`app`, `apiV1`, or `apiV2`).
3. The middlewares in `packages/trpc/server/trpc.ts` pick the authentication path:
   - `authenticatedProcedure` accepts an API token from the `Authorization` header only on OpenAPI v2 procedures (procedures whose `meta.openapi` is set). Otherwise it requires a session. Disabled users are rejected.
   - `maybeAuthenticatedProcedure` treats a disabled session as anonymous, but rejects a presented API token for a disabled user.
   - `adminProcedure` requires a session whose user passes `isAdmin`.
   - `procedure` attaches a child logger with the request metadata for every call.
4. Procedures call into `@documenso/lib/server-only`, which owns the rules. The REST v1 implementation under `packages/api/v1/` follows the same pattern with its own `authenticated` middleware.

`packages/trpc/server/router.ts` merges fifteen domain routers: `enterprise`, `envelope`, `auth`, `profile`, `document`, `field`, `folder`, `recipient`, `admin`, `organisation`, `apiToken`, `team`, `template`, `webhook`, and `embeddingPresign`. The `envelope`, `recipient`, `field`, and `folder` routers carry the newer envelope-based model, while `document` and `template` remain registered for compatibility.

## Vocabulary

The other architecture pages use these terms, which match the Prisma schema in [`packages/prisma/schema.prisma`](../../packages/prisma/schema.prisma). The full model is in [data-model.md](data-model.md).

- **Envelope**: the umbrella row for a signing document and a template (`model Envelope`). Documents and templates are distinguished by a type column rather than separate tables.
- **EnvelopeItem**: one PDF in an envelope's packet (`model EnvelopeItem`).
- **Recipient**: a signer or other party who receives an envelope (`model Recipient`).
- **Field**: a placed form element such as a signature or date, attached to an envelope and filled by a recipient (`model Field`).
- **Folder**: a team-scoped container that holds envelopes (`model Folder`).

## Swappable providers

Provider choices are read from environment variables. Each selection is implemented in source:

| Concern | Variable | Values in source | Implementation |
|---|---|---|---|
| Upload storage | `NEXT_PUBLIC_UPLOAD_TRANSPORT` | `s3` and `azure-blob` use object storage; any other value stores base64 in the database as `BYTES_64` | `packages/lib/universal/upload/put-file.server.ts` |
| PDF signing | `NEXT_PRIVATE_SIGNING_TRANSPORT` | `local`, `gcloud-hsm`; anything else throws | `packages/signing/index.ts` |
| Email | `NEXT_PRIVATE_SMTP_TRANSPORT` | `mailchannels`, `resend`, `smtp-api`; the default is SMTP | `packages/email/mailer.ts` |
| Background jobs | `NEXT_PRIVATE_JOBS_PROVIDER` | `inngest`, `bullmq`; anything else selects `local` | `packages/lib/jobs/client/client.ts` |

`ARCHITECTURE.md` lists `database` and `s3` as the storage values. The source also supports `azure-blob`, and it uses the database as the fallback for any other value. The values this deployment uses are in [operations/deployment.md](../operations/deployment.md).

## Background jobs

`jobsClient` (`packages/lib/jobs/client.ts`) defines every job and is shared by the server. `JobClient` resolves the active provider asynchronously; `getApiHandler()` delegates POST callbacks to that provider, and `startCron()` starts scheduled work.

The default `LocalJobProvider` keeps job rows in Postgres (`BackgroundJob`). `triggerJob` writes a pending row and then POSTs to `NEXT_PRIVATE_INTERNAL_WEBAPP_URL/api/jobs/{jobDefinitionId}/{jobId}`. The handler at `/api/jobs/*` therefore runs in the same web process over loopback. The [jobs and PDF pipeline](jobs-and-pdf-pipeline.md) page covers the lifecycle, retries, and cron in detail.

## Enterprise edition and licensing

`packages/ee` holds the enterprise feature code. Its `FEATURES` file lists the licensed features: the Stripe billing module, the organisation authentication portal, document action reauthentication (passkeys and 2FA), 21 CFR, email domains, and embed authoring (including white label). `packages/ee/package.json` declares a `COMMERCIAL` license; the other packages declare MIT or AGPLv3.

The gate is `assertLicensedFor(flag)` in `packages/lib/server-only/license/assert-licensed-for.ts`. It has three outcomes:

- No `NEXT_PRIVATE_DOCUMENSO_LICENSE_KEY` set: it throws.
- Key set, no positively verified license cached: it passes (fail-open).
- Key set and a cached license is loaded: it throws unless the derived status is `ACTIVE` or `PAST_DUE` and the flag is granted.

In this source tree, `LicenseClient.getCachedLicense()` always returns `license: null`, so the flag check never denies. Only the presence of the license key is enforced. The gate is called from the CSC signing transport in `packages/ee/server-only/signing/csc/transport.ts`. Operators should not assume that a license key alone restricts features to a verified license.

## Boot-time behavior

At startup `router.ts`:

- starts the telemetry client unless `NODE_ENV` is `development`;
- starts the license client;
- calls `jobsClient.startCron()` without awaiting it. A failure there is intentionally left as an unhandled rejection, which crashes the process rather than running without scheduled sweeps (`packages/lib/jobs/client/client.ts`);
- runs two service-account migrations (deleted-account and legacy).

## Build, test, and configuration

- Build: `npm run build` runs `turbo run build`. The Remix app's build script runs typecheck and the React Router build, then a Rollup build for the server entry.
- Start: `npm start` in `apps/remix` runs `build/server/main.js`, which serves static assets from `build/client` and the Hono server.
- Unit tests: Vitest runs in `packages/lib` and `packages/signing`.
- End-to-end tests: `packages/app-tests` runs Playwright. The root `ci` script runs them with `turbo run test:e2e` (which depends on `^build`).
- Environment variables used by Turborepo are listed in `globalEnv` in `turbo.json`. Copy values from `.env.example`.

## Related pages

- [Core data model](data-model.md): Prisma entities and invariants.
- [Jobs and PDF pipeline](jobs-and-pdf-pipeline.md): job lifecycle and the signing pipeline.
- [API and n8n integration](../integrations/api-and-n8n.md): how external clients call the REST and v2 APIs.
- [Quickstart](../quickstart.md): local setup.
- [Deployment](../operations/deployment.md): environment values used by this deployment.
- [Fork changes](../fork/changes.md): PSD401-specific changes.
