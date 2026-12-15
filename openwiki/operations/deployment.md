---
type: Operations
title: Deployment and Environments
description: >
  How the PSD401 Documenso fork is run locally, on the on-prem dev container stack, built into a GHCR image with smoke tests, deployed to AWS production, and backed up. Separates repository-verifiable facts from environment facts documented only outside the repo.
tags: [operations, deployment, environments, docker, aws, ghcr, backups]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-5f5b95b3d6a215fa02ceb945
    resource: repo://.env.example
  - id: openwiki-source-1a4bf8079de22f3b073c76e3
    resource: repo://.github/workflows/build-psd401.yml
  - id: openwiki-source-164e2da859b5277df81c7d94
    resource: repo://.github/workflows/ci.yml
  - id: openwiki-source-6766b7a0c14857435d2077c9
    resource: repo://.github/workflows/deploy.yml
  - id: openwiki-source-95b6dc7c567aa3f9d679b80a
    resource: repo://.github/workflows/e2e-tests.yml
  - id: openwiki-source-f2608d0d515da097485b6ec5
    resource: repo://.github/workflows/publish.yml
  - id: openwiki-source-b7ed7030ff675f7d2fea0739
    resource: repo://deploy/docker-compose.dev.yml
  - id: openwiki-source-6743b7d2e4b6d4062b3c4972
    resource: repo://docker/development/compose.yml
  - id: openwiki-source-7f1ca00753e95588bc8efa39
    resource: repo://docker/Dockerfile
  - id: openwiki-source-ad99dbce29255d5b252c9b33
    resource: repo://docker/production/compose.yml
  - id: openwiki-source-d1c4fcb225c665ae3c2ed98c
    resource: repo://docker/start.sh
  - id: openwiki-source-21cbb1c5f9fc6f503b084f9f
    resource: repo://docker/testing/compose.yml
  - id: openwiki-source-7f3eebc2a0eabc9668aef36d
    resource: repo://docs/feature-backlog.md
  - id: openwiki-source-0d0509ff27a8d75dcf168d18
    resource: repo://docs/superpowers/plans/2026-04-30-aws-cutover.md
  - id: openwiki-source-320c7aa125e0b597d1b56a78
    resource: repo://docs/superpowers/plans/2026-08-12-directory-sync-phase2.md
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-1372fc380280b5019b3fd2f5
    resource: repo://packages/app-tests/e2e/fixtures/authentication.ts
  - id: openwiki-source-8fe81da9e7b6f086d9fe6ead
    resource: repo://packages/lib/constants/document-conversion.ts
  - id: openwiki-source-369a4f99bdfdd7dc77060572
    resource: repo://packages/lib/jobs/client/local.ts
  - id: openwiki-source-735296a345c508132a2a2069
    resource: repo://packages/lib/server-only/2fa/email/generate-2fa-credentials-from-email.ts
  - id: openwiki-source-35d5bf76965302b6ec8ccdb4
    resource: repo://packages/lib/server-only/2fa/get-backup-code.ts
  - id: openwiki-source-d002cebacf50febf963d6c4d
    resource: repo://packages/lib/server-only/2fa/setup-2fa.ts
  - id: openwiki-source-c673ceee7845113864cfec91
    resource: repo://packages/lib/server-only/crypto/encrypt.ts
  - id: openwiki-source-051524d223e0bfd0a91bf63d
    resource: repo://packages/lib/server-only/crypto/sign.ts
  - id: openwiki-source-8bfa2405a9eb8a3515af0723
    resource: repo://packages/lib/server-only/document-conversion/docx-to-pdf.ts
  - id: openwiki-source-3425691a67f0a71b141e07be
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.ts
  - id: openwiki-source-d95f636d2adf002445f1bfbf
    resource: repo://packages/lib/universal/upload/put-file.server.ts
  - id: openwiki-source-f47e92dec14f4e9d9714bc64
    resource: repo://packages/trpc/server/envelope-router/create-envelope.ts
  - id: openwiki-source-0f7600e0d2d7c91e381ed675
    resource: repo://railway.toml
  - id: openwiki-source-f70156010a8eb5325870bfc6
    resource: repo://render.yaml
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Deployment and Environments

This page covers the four contexts the fork runs in: a local developer stack, an
on-prem dev container stack, the GHCR image build with its smoke tests, and the
AWS production host. It ends with secrets rotation and backups. Each section
says whether its facts can be verified from the repository or come from
environment notes outside it.

Project planning notes in
[`docs/superpowers/plans/2026-08-12-directory-sync-phase2.md`](../../docs/superpowers/plans/2026-08-12-directory-sync-phase2.md)
state that this repository's convention is to verify changes on on-prem dev
before AWS production. No workflow in the repository enforces that order.
[`deploy.yml`](../../.github/workflows/deploy.yml) only moves the `release`
branch, and no workflow in the repository deploys to a host.

## Environment map

| Environment | Defined by | Postgres | Verifiable in repo |
|---|---|---|---|
| Local developer stack | [`docker/development/compose.yml`](../../docker/development/compose.yml), `npm run dx` | 15 | Yes |
| On-prem dev container stack | [`deploy/docker-compose.dev.yml`](../../deploy/docker-compose.dev.yml) | 17-alpine | Compose file yes; the host itself no |
| Published image (GHCR) | [`build-psd401.yml`](../../.github/workflows/build-psd401.yml) | n/a | Yes |
| AWS production | Compose stack on an EC2 host, outside the repo | 17-alpine (per cutover plan) | No; see [AWS production](#aws-production-environment-specific) |

The repository also contains `docker/production/compose.yml` and
`docker/testing/compose.yml`, and root `railway.toml` and `render.yaml`. They
are covered below. None of them is the AWS production file.

### Postgres version mismatch

The on-prem dev stack in `deploy/docker-compose.dev.yml` uses `postgres:17-alpine`.
The local developer stack in `docker/development/compose.yml`, which this page
and [quickstart.md](../quickstart.md) tell developers to run, uses `postgres:15`.
So do `docker/production/compose.yml` and `docker/testing/compose.yml`. The
AWS cutover plan records `postgres:17-alpine` for the production database. A
dump taken from one major version should be restored with tooling from a
matching major version. Keep this in mind when moving data between
environments.

## Local development

```bash
docker compose -f docker/development/compose.yml up -d
npm ci
npm run prisma:migrate-dev
npm run prisma:seed
npm run dev
```

`npm run dx` runs `npm ci`, `dx:up` (the same compose file), `prisma:migrate-dev`
and `prisma:seed` in one step. `dx:down` stops the stack. See
[quickstart.md](../quickstart.md) for the full command list.

The developer compose file runs these services:

- Postgres 15 on host port 54320, with a named volume.
- Inbucket as a local SMTP catcher (SMTP 2500, web UI 9000, POP3 1100).
- Redis 8 on host port 63790.
- Gotenberg, built from `docker/development/Dockerfile.gotenberg` and exposed on
  port 3005. It runs with HTTP basic auth, `--libreoffice-deny-private-ips`,
  and `--webhook-disable`. Its health endpoint is checked by the compose file.
- MinIO, available only under the `s3` compose profile. The file's own comment
  says PSD401 uses database uploads, so MinIO is not started by default.

The Gotenberg service is not on the server-side DOCX path that the code shows
(see [Container image](#container-image)). Treat it as an optional conversion
service.

## On-prem dev container stack

[`deploy/docker-compose.dev.yml`](../../deploy/docker-compose.dev.yml) builds
the fork's own `docker/Dockerfile` locally, rather than pulling a published
image. It runs that image against a Postgres 17-alpine container and an
Inbucket SMTP catcher. No real email is sent. The file sets these notable
options:

- `NEXT_PUBLIC_UPLOAD_TRANSPORT: database`. Uploads are stored in Postgres,
  matching the production storage choice.
- `NEXT_PRIVATE_SIGNING_LOCAL_FILE_PATH` points at a P12 file bind-mounted
  read-only from `./cert.p12`. Signing uses a local certificate, not Google KMS.
- `NEXT_PUBLIC_FEATURE_BILLING_ENABLED: 'true'`. Billing is left on so that
  enterprise feature gates can be exercised. Production runs it as `false`;
  see [fork/changes.md](../fork/changes.md).
- `extra_hosts` maps upstream's license-check host to loopback.

The file also contains literal development values for the Postgres password,
the NextAuth secret, the two encryption keys, and the signing passphrase. Those
values are public placeholders. A real environment must not reuse any of them
(see [Secrets and rotation](#secrets-and-rotation)).

The on-prem dev host details (hostname, VM, SSH access, database commands) are
not in the repository. The wiki does not duplicate them.

### Playwright E2E sign-in (dev only)

`packages/app-tests/e2e/fixtures/authentication.ts` signs in through
`/api/auth/email-password/authorize`, bypassing Google OAuth. Playwright specs
use this against a running dev environment. The test user values are in
`.env.example` under the E2E section. They are test-only.

## Container image

[`docker/Dockerfile`](../../docker/Dockerfile) has four stages, all built from
`node:24-alpine3.23`:

- `base` sets proxy variables to empty and installs `openssl`,
  `ca-certificates` and `font-freefont`.
- `builder` installs the turbo version pinned in `package-lock.json`, then runs
  `turbo prune --scope=@documenso/remix --docker`.
- `installer` runs `npm ci` on the pruned tree and then
  `npx turbo run build --filter=@documenso/remix...`. It sets
  `NODE_OPTIONS` to `--max-old-space-size=8192`.
- `runner` is the final image. It installs `libreoffice-writer`,
  `font-liberation` and `qpdf`, creates a non-root `nodejs` user (uid and gid
  1001), installs production dependencies, runs `prisma generate` for the
  client, and copies in the built app, the Prisma schema and migrations, and
  `docker/start.sh`. Its `CMD` is `sh start.sh` from `apps/remix`.

### Runtime dependencies that the image must ship

The runner stage carries comments that tie each package to the code that needs
it:

- `libreoffice-writer` provides `soffice`. The in-process DOCX and DOC
  conversion in `packages/lib/server-only/utils/convert-to-pdf.ts` runs
  `soffice --headless`, and it resolves the binary with `findBinary('soffice')`.
  `font-liberation` supplies metric-compatible fonts.
- `qpdf` is used by `decrypt-pdf.ts` on encrypted or password-protected PDF uploads.

If either binary is missing, uploads fail with `DEPENDENCY_MISSING`. The image
guard in the build workflows checks for both (see
[Image builds and smoke tests](#image-builds-and-smoke-tests)).

### Container start sequence

```mermaid
flowchart TD
  A["Container starts start.sh"] --> B["Check signing certificate file"]
  B -- "found and readable" --> C["Log signing ready"]
  B -- "missing or unreadable" --> D["Log warning and continue"]
  C --> E["Run prisma migrate deploy"]
  D --> E
  E --> F["Start node build/server/main.js on 0.0.0.0"]
```

Caption: `start.sh` checks the signing certificate, applies pending migrations on
every container start, and then starts the server.

- A missing or unreadable certificate is not fatal. The script warns that
  document signing will be unavailable. Its own output points to
  `/api/certificate-status` for detail.
- Migrations run on every start, through `prisma migrate deploy`. The script
  has no `set -e`, so a failed migration does not stop the server from
  starting. Check migration output after a deploy.
- The health endpoint named in the script's output is `/api/health`.

### Build-time settings to know about

- The `builder`, `installer` and `runner` stages disable Node TLS verification.
  They set `NODE_TLS_REJECT_UNAUTHORIZED=0` and `npm config set strict-ssl
  false`. The `base` stage, which the other stages build on, rewrites the Alpine
  repository URLs from `https://` to `http://`. The Dockerfile gives no reason
  for these settings. Treat any image built from this file as built without
  TLS verification.
- `installer` declares build args with placeholder defaults for
  `NEXT_PRIVATE_ENCRYPTION_KEY` and `NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY`. The
  `runner` stage starts from `base`, so these installer values do not carry
  into the final image. Real keys must come from the runtime environment.
- `NEXT_PUBLIC_BASE_PATH` is a build arg. It is baked into the client bundle
  at build time, and it is also needed at runtime for SSR. Set it at build time
  when the app is served under a sub-path.
- Telemetry key and host build args are optional and default to empty.

## Image builds and smoke tests

```mermaid
flowchart TD
  A["Manual dispatch of build-psd401.yml"] --> B["docker build of docker/Dockerfile"]
  B --> C["Smoke checks for soffice, qpdf and Liberation fonts"]
  C -- "all pass" --> D["Push latest and short SHA to ghcr.io/psd401/documenso"]
  C -- "any fails" --> E["Nothing is pushed"]
  F["Tag push"] --> G["deploy.yml fast-forwards release to main"]
  G --> H["publish.yml runs on push to release"]
  H --> I["Multi-arch build pushed to documenso namespaces"]
```

Caption: the PSD401 image path is the top half. The bottom half is the
upstream-style release chain, which targets the `documenso` namespaces.

### PSD401 GHCR build

[`build-psd401.yml`](../../.github/workflows/build-psd401.yml) runs on
`workflow_dispatch` only. It is not triggered by pushes. It builds
`docker/Dockerfile` and tags the image `ghcr.io/psd401/documenso:latest` and
`ghcr.io/psd401/documenso:<short SHA>`.

Before it pushes either tag, it runs three checks against the new image:
`command -v soffice`, `command -v qpdf`, and `fc-list | grep -iq liberation`.
If any check fails, the workflow stops and nothing is pushed. The comments
cite earlier regressions (issues #95, #96 and #28). The job summary lists the
pushed tags.

### CI smoke test

The `build_docker` job in [`ci.yml`](../../.github/workflows/ci.yml) runs on
pull requests to `main`. It builds the same Dockerfile with `push: false` and
`load: true`, then runs the same three checks. The `build_app` job copies
`.env.example` to `.env` and runs `npm run build`.

### Upstream publish chain

[`deploy.yml`](../../.github/workflows/deploy.yml) runs on any tag push. It
fast-forwards the `release` branch to `main`. It does not deploy anywhere.

[`publish.yml`](../../.github/workflows/publish.yml) runs on pushes to
`release`, or by manual dispatch with a tag. It builds amd64 and arm64 images
and tags them under `documenso/documenso-*` on Docker Hub and
`ghcr.io/documenso/documenso-*` on GHCR. Those namespaces are upstream's. The
PSD401 image is the `ghcr.io/psd401/documenso` image from the workflow above.
The repository does not document whether `publish.yml` is in use for this
fork.

## AWS production (environment-specific)

The repository does not contain the AWS production compose file. What it
contains:

- `docker/production/compose.yml` is a template. It uses
  `documenso/documenso:latest` (the upstream image), Postgres 15, and env
  variables taken from the host environment. It is not the file that runs in
  AWS.
- [`docs/superpowers/plans/2026-04-30-aws-cutover.md`](../../docs/superpowers/plans/2026-04-30-aws-cutover.md)
  is a cutover plan for replacing the upstream image on AWS with the fork's
  image from `ghcr.io/psd401/documenso`. Its status and the host's current
  configuration are not in the repository.

The cutover plan's required changes for the fork image are:

- `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` set to `false`. The fork strips
  billing, and leaving it on breaks subscription-based limits.
- `NEXT_PUBLIC_DISABLE_SIGNUP` set to `true`. This prevents external
  self-registration and auto-join through the create-user hook. See
  [fork/changes.md](../fork/changes.md) and
  [identity/sso-and-provisioning.md](../identity/sso-and-provisioning.md).
- Two Prisma migrations applied before the new container starts:
  `20260401000000_add_reminder_settings` and
  `20260408052212_add_set_null_for_audit_log_foreign_key`. Both are additive.

The plan runs the cutover in this order: take a pre-cutover backup; switch
Caddy to a maintenance page; stop the Documenso container while Postgres keeps
running; update the image and flags; run `prisma migrate deploy` as a one-shot
container before starting Documenso; verify row counts and functional checks;
restore the normal Caddy config. Rollback restores the previous compose and
Caddy files. For a full rollback it also restores the pre-cutover
custom-format `pg_dump` with `pg_restore --clean --if-exists --no-owner`.

The plan says the migrations are additive, so the previous upstream image
still runs against the migrated schema.

Environment facts that come from notes and not from the repository:

- The EC2 host, SSH access, and the reverse proxy and stack layout.
- Whether production pins the image by digest or by `:latest`. The plan uses
  `:latest` in its procedure. Earlier wiki text said prod is digest-pinned.
  That claim came from project notes that are not in this repository.
- The on-prem dev host name, IP, and access path.

## Secrets and rotation

[`.env.example`](../../.env.example) is the template for every variable the
app reads. It uses placeholder values, and CI copies it to `.env`. Groups in
that file cover auth, crypto, URLs, database, signing, storage, SMTP, jobs,
features, telemetry, and document conversion. The conversion URL is commented
out by default. When it is unset, DOCX uploads are disabled.

Two encryption keys have different roles:

- `NEXT_PRIVATE_ENCRYPTION_KEY` is the primary key. It derives the HMAC secret for
  email 2FA credentials. It encrypts and decrypts TOTP secrets and backup
  codes (`packages/lib/server-only/2fa/setup-2fa.ts`,
  `packages/lib/server-only/2fa/get-backup-code.ts`).
- `NEXT_PRIVATE_ENCRYPTION_SECONDARY_KEY` is the secondary key. It encrypts
  miscellaneous data, and it signs background-job dispatch requests. The
  dispatcher adds the resulting `X-Job-Signature` header to requests sent to
  `/api/jobs/...` (`packages/lib/server-only/crypto/sign.ts`,
  `packages/lib/jobs/client/local.ts`).

Rotation requirements:

- No environment may reuse the literal values in the committed compose files
  or in `.env.example`. That covers the two encryption keys, the NextAuth
  secret, the signing passphrase, and the database, SMTP and storage
  passwords.
- The cutover plan records that the signing passphrase (still the upstream
  default) and the encryption keys were the committed development values in
  production until they were rotated on 2026-10-12. The plan also says a new
  passphrase requires re-exporting `cert.p12` and updating the compose file.
- Both encryption keys protect stored data. Changing one changes how existing
  2FA secrets and other encrypted values are read. The repository documents no
  re-encryption procedure. Plan any rotation of an in-use key with that in
  mind.
- Secrets for production live on the host, not in the repository. The cutover
  plan marks them "do not commit".

## Backups and recovery

The repository contains no backup script and no cron definition. What it
documents:

- The cutover plan says `backup.sh` on the production stack dumps to the S3
  bucket `psd401-documenso-backups` daily. The plan's pre-cutover procedure
  takes an extra `pg_dump -Fc` to a local file and checks the dump with
  `pg_restore --list` before any change.
- The feature backlog records a 2026-07-08 incident. Staff hard-deleted four
  pending documents through the bulk delete action. Pending documents are
  deleted without recovery. Only completed documents are soft-deleted. Recovery
  required rows restored from the nightly `pg_dump`. See
  [`docs/feature-backlog.md`](../../docs/feature-backlog.md).
- A planning note says `DirectoryGroupMapping` and `DirectorySyncAuditLog`
  rows are covered by the existing nightly `pg_dump` in `backup.sh`.

The exact schedule, script path and retention are environment facts. They are
not in the repository. Confirm them on the host before relying on them.

## Tests that gate deployment-related changes

- `ci.yml` (`build_app`, `build_docker`) covers the build and the image guard.
- [`e2e-tests.yml`](../../.github/workflows/e2e-tests.yml) runs on pull requests
  to `main`. It starts the developer compose stack with `npm run dx:up`, then
  runs Playwright in eight shards. It sets `NEXT_PUBLIC_DISABLE_SIGNUP` to
  `true` to match production, and `DANGEROUS_BYPASS_RATE_LIMITS` to `true`.
- For the converter itself, see
  [architecture/jobs-and-pdf-pipeline.md](../architecture/jobs-and-pdf-pipeline.md).

## Other platform configs

- [`railway.toml`](../../railway.toml) selects the Dockerfile builder at
  `/docker/Dockerfile`.
- [`render.yaml`](../../render.yaml) defines a Node service on the free plan.
  Its build command is `npm i && npm run build`, and its start command runs
  `prisma migrate deploy` before `turbo run start`. It sets `NODE_VERSION` to
  `22.13.0`, which does not match the Node 24 base in the Dockerfile.
- The repository gives no evidence that either platform is in use. Do not
  treat these files as the production path without confirming it.

## Items to confirm outside the repository

- The AWS production host's compose file, its image reference, and its
  current migration status.
- The backup schedule, the backup script's location, and the restore test
  history.
- Which signing certificate and signing passphrase production uses, and when
  they were last rotated.
- Whether `publish.yml` runs for this fork, and which registry it targets.
