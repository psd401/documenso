---
type: guide
title: Testing Strategy
description: Explains the test layers in the Documenso repository (vitest unit and integration projects in packages/lib, the sharded Playwright E2E suite in packages/app-tests, binary-dependent tests that skip when soffice or qpdf are missing, and the CI gates), and how to choose the narrowest test for a change.
tags: [testing, vitest, playwright, e2e, ci, integration-tests]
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
  - id: openwiki-source-7f1ca00753e95588bc8efa39
    resource: repo://docker/Dockerfile
  - id: openwiki-source-5b54a58d1b51cd490b0e7162
    resource: repo://package.json
  - id: openwiki-source-98128b7b4b83ed9b745cd8d0
    resource: repo://packages/app-tests/e2e/api/v1/organisation-rate-limits.spec.ts
  - id: openwiki-source-e3ba1a734938827479927db9
    resource: repo://packages/app-tests/e2e/envelopes/envelope-alignment.spec.ts
  - id: openwiki-source-8db32f8a2f8c78acdeca0d31
    resource: repo://packages/app-tests/e2e/envelopes/envelope-overflow.spec.ts
  - id: openwiki-source-1372fc380280b5019b3fd2f5
    resource: repo://packages/app-tests/e2e/fixtures/authentication.ts
  - id: openwiki-source-d9e2a31645691c9bf2f81db9
    resource: repo://packages/app-tests/e2e/license/license-status-banner.spec.ts
  - id: openwiki-source-54050b801595c99bd9a27c92
    resource: repo://packages/app-tests/e2e/recipient/report-sender.spec.ts
  - id: openwiki-source-252285a898cac9f89198e986
    resource: repo://packages/app-tests/e2e/teams/manage-team.spec.ts
  - id: openwiki-source-497ad08c69cd2c323dfc4330
    resource: repo://packages/app-tests/e2e/user/auth-flow.spec.ts
  - id: openwiki-source-96d4c62df51088f0839b70c5
    resource: repo://packages/app-tests/package.json
  - id: openwiki-source-e2d851d101ba7d2c79e7aee8
    resource: repo://packages/app-tests/playwright.config.ts
  - id: openwiki-source-7597bf162a0785de064d83df
    resource: repo://packages/lib/jobs/client/client.test.ts
  - id: openwiki-source-d41caaf1606510833a35d7e9
    resource: repo://packages/lib/jobs/definitions/internal/directory-sync-sweep.handler.test.ts
  - id: openwiki-source-8a6b9672d6ca325e946caec0
    resource: repo://packages/lib/package.json
  - id: openwiki-source-9cf323bb0652a755dfbaa431
    resource: repo://packages/lib/server-only/utils/convert-to-pdf.integration.test.ts
  - id: openwiki-source-82b2d6329594d0b9eaea4ca9
    resource: repo://packages/lib/server-only/utils/decrypt-pdf.integration.test.ts
  - id: openwiki-source-d3cfa0c4abcb5b2a2ead26d0
    resource: repo://packages/lib/server-only/utils/find-binary.integration.test.ts
  - id: openwiki-source-c214c5a427d7d40d47a516ec
    resource: repo://packages/lib/server-only/utils/find-binary.ts
  - id: openwiki-source-3a17be8e94f8234a7cec0c27
    resource: repo://packages/lib/server-only/utils/test-helpers.ts
  - id: openwiki-source-32da020aaec152650a89492f
    resource: repo://packages/lib/vitest.config.ts
  - id: openwiki-source-8c06247b768267cc2fa8d1c5
    resource: repo://packages/prisma/seed/initial-seed.ts
  - id: openwiki-source-74464960c80b3d7b5a945a6c
    resource: repo://packages/prisma/seed/users.ts
  - id: openwiki-source-d07f4bad101bd8474e5fe34b
    resource: repo://packages/signing/package.json
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Testing Strategy

This repository has three test layers and a small set of CI gates. Each layer has a different cost and a different failure signal, so the practical question for any change is which layer is the narrowest one that proves the behaviour you changed. The [quickstart](../quickstart.md) covers local setup; this page covers what to run and what CI actually enforces.

## Layers at a glance

| Layer | Location | Runner | What it proves | Run by CI? |
| --- | --- | --- | --- | --- |
| Unit | `packages/lib/**/*.test.ts` (excluding `*.integration.test.ts`) | vitest, `unit` project | Pure logic and module behaviour with mocked boundaries | No workflow invokes vitest |
| Integration | `packages/lib/**/*.integration.test.ts` | vitest, `integration` project | Behaviour against real system binaries or real I/O | No workflow invokes vitest |
| E2E | `packages/app-tests/e2e/**/*.spec.ts` | Playwright against a running Remix server | End-to-end UI and API flows against seeded data | Yes, sharded on pull requests |
| Visual baselines | `packages/app-tests/visual-regression/*.png` | Read by specs during E2E runs | Rendered PDF and image output for alignment and overflow scenarios | Only as part of E2E |

No root-level `test` script exists. The root `package.json` defines `lint`, `format`, `build`, `dev`, `ci`, and Prisma and translation helpers, but no `test` entry. Run unit and integration tests from the workspace that owns them, and run E2E tests through the `app-tests` workspace scripts.

## Unit and integration tests (vitest)

The vitest configuration in `packages/lib` splits tests into two projects that share the root plugins (Lingui macros) and esbuild JSX settings:

- **unit** includes `**/*.test.ts`, excludes `**/*.integration.test.ts`, and sets a per-test timeout of 5 seconds.
- **integration** includes `**/*.integration.test.ts` and gives each test 60 seconds and each hook 30 seconds, because these tests shell out to LibreOffice or qpdf.

The split is by filename suffix only. A new test file is classified by its name, so a test that touches a real binary must end in `.integration.test.ts` or it will run under the 5-second unit timeout.

Run them with the workspace scripts in `packages/lib/package.json`: `npm run test -w @documenso/lib` runs `vitest run` once, and `npm run test:watch -w @documenso/lib` runs vitest in watch mode. The `packages/signing` package declares a `test` script that runs `vitest`, but no vitest configuration file exists in that package, so it uses vitest defaults.

Representative unit tests show the house style:

- `packages/lib/jobs/client/client.test.ts` mocks the local job provider and the env helper with `vi.mock`, then asserts that a provider initialisation failure during `startCron` is logged and rethrown rather than swallowed. This is the test to read before changing job startup error handling (see [Jobs and PDF Pipeline](../architecture/jobs-and-pdf-pipeline.md)).
- `packages/lib/jobs/definitions/internal/directory-sync-sweep.handler.test.ts` mocks Prisma and the directory sync modules, then checks sweep behaviour such as logging active mappings it ignores because their target group grants admin. Directory sync rules are described in [SSO and Provisioning](../identity/sso-and-provisioning.md).

### Binary-dependent integration tests

Some integration tests need system binaries. They use `describe.skipIf(!binaryExists(name))`, where `binaryExists` runs `which` and returns whether the name is on `PATH`:

- `convert-to-pdf.integration.test.ts` converts a real `.docx` fixture from `test-fixtures/` with `soffice`. Its validation test (rejecting bytes that are not a DOCX) is not gated and always runs.
- `decrypt-pdf.integration.test.ts` depends on `qpdf` in the same way.
- `find-binary.integration.test.ts` checks `findBinary` for `qpdf` and `soffice` under the same skip rule, and always checks that a nonexistent binary throws `DEPENDENCY_MISSING`.

Two consequences matter when you read a green run:

- A skipped block is not a pass. On a machine without `soffice` or `qpdf`, these suites report as skipped and say nothing about conversion or decryption.
- The skip check uses `PATH` only, while the production resolver `findBinary` also tries known install locations such as `/usr/bin/soffice` and `/opt/homebrew/bin/qpdf`. A binary installed only at a known path will make the production code work while the skip guard still skips the test.

## E2E tests (Playwright)

The E2E suite lives in `packages/app-tests` and is organised by feature area under `e2e/`: documents, envelopes, templates, teams, organisations, user, webhooks, license, and `api/` (tRPC and v1/v2 REST). Shared helpers live in `e2e/fixtures/`.

### Scripts

The `packages/app-tests/package.json` scripts are:

- `test:e2e` runs `start-server-and-test` against `npm run start -w @documenso/remix` on `http://localhost:3000`, then runs `playwright test $E2E_TEST_PATH`. It sets `NODE_ENV=test` and a logger file path. This is the script CI uses through the root `ci` script.
- `test:dev` runs `playwright test` with `tsx` loaded. Passing a spec path after `--` restricts the run, for example `npm run test:dev -w @documenso/app-tests -- e2e/user/auth-flow.spec.ts`. Without a path it runs the whole suite.
- `test-ui:dev` runs the same command with `--ui` for Playwright's interactive runner.

The root `ci` script builds the Remix app with turbo and then runs `test:e2e` across workspaces. Building is slow, so `AGENTS.md` asks agents not to run `npm run build` to verify a change unless asked.

### Projects and runner settings

`packages/app-tests/playwright.config.ts` defines three projects:

- `api` matches `e2e/api/**/*.spec.ts` and runs with 10 workers because the database connections become flaky beyond that.
- `license` matches `e2e/license/**/*.spec.ts`, uses desktop Chrome at 1920x1200, and runs with one worker because the specs share a license file.
- `ui` matches every other spec, excludes the license folder, uses desktop Chrome, and runs with a worker count derived from CPU count and capped at 3.

Shared settings matter when a test fails:

- Tests run fully parallel. On CI, `maxFailures` is 1 and `forbidOnly` is on, so a committed `test.only` fails the build.
- Retries are 4 on CI and 1 locally.
- Each test has a 60-second timeout. Action timeouts are 15 seconds and navigation timeouts are 30 seconds.
- Traces and video are retained only on failure.
- Animations are disabled through a `__disable_animations` cookie and `reducedMotion` is set to `reduce`, which keeps screenshots and waits stable.
- The base URL comes from `NEXT_PUBLIC_WEBAPP_URL`, falling back to `http://localhost:3000`.

### Authentication fixture

`e2e/fixtures/authentication.ts` does not use the browser login form. `apiSignin` fetches a CSRF token from `/api/auth/csrf`, posts the email and password to `/api/auth/email-password/authorize` through the page's request context, and then navigates to the requested path. The default credentials are `example@documenso.com` and `password`, which match the seed data. `apiSignout` posts to `/api/auth/signout`. `checkSessionValid` reads `/api/auth/session`.

Because login goes through the email and password endpoint, a spec that needs an authenticated page should call `apiSignin` with its own seeded user rather than reproduce the sign-in UI. Specs that need the unauthenticated state override storage state, as `e2e/user/auth-flow.spec.ts` does. That spec also expects `/signup` to redirect to `/signin` and the sign-in page to show the SSO-only copy, which reflects the production-style configuration described below.

### Test data

Specs create their own data with the `seedUser` helper in `packages/prisma/seed/users.ts`. It creates a verified user with the password `password` (hashed), a personal organisation, and optional admin role or team email. The CI workflow also runs `prisma:migrate-dev` and `prisma:seed` before tests, so the shared seed user exists. `auth-flow.spec.ts` shows a spec that seeds a user, deletes the organisation to test an empty state, and signs in as that user.

### Visual baselines

Two spec families compare rendered output against PNG baselines in `packages/app-tests/visual-regression/`. `envelope-alignment.spec.ts` and `envelope-overflow.spec.ts` read these files with `fs`, using the stored images for comparison and the blank certificate baseline. Changing field rendering, certificate layout, or PDF generation can break these specs without any assertion text changing, so read the failing image diff before updating a baseline.

### Skips that are intentional

Several E2E specs skip themselves under certain environment settings. Know which skips are expected:

- Rate-limit specs (`e2e/api/v1/organisation-rate-limits.spec.ts` and the v2 counterpart) skip when `DANGEROUS_BYPASS_RATE_LIMITS` is `true`. Because CI sets that flag, rate limiting is not exercised in CI. These specs are meant to run locally with the bypass off.
- `e2e/recipient/report-sender.spec.ts` skips for the same reason.
- `e2e/teams/manage-team.spec.ts` skips when `NEXT_PUBLIC_FEATURE_BILLING_ENABLED` is `true`.
- Several other specs are marked `test.skip` unconditionally, typically seed or download helpers that are run by hand, such as `seed alignment test document` in `envelope-alignment.spec.ts`.

## CI gates

Three GitHub workflows matter for tests. Each one is narrow.

- `.github/workflows/ci.yml` runs on pull requests to `main`. The `build_app` job copies `.env.example` to `.env` and runs `npm run build`. The `build_docker` job builds the runtime image from `docker/Dockerfile` and then runs a smoke step.
- `.github/workflows/e2e-tests.yml` runs on pull requests to `main` as a matrix of eight Playwright shards (`--shard=N/8`). Each shard starts the development services with `npm run dx:up`, migrates and seeds the database, installs Playwright browsers with `npx playwright install --with-deps`, and runs `npm run ci`. It uploads `packages/app-tests/**/test-results/*` as an artifact on every run for seven days.

The E2E job sets environment flags that change behaviour, and they matter when you reproduce a CI failure locally:

- `DANGEROUS_BYPASS_RATE_LIMITS` is `true`, which disables the rate-limit paths that rate-limit specs test.
- `NEXT_PUBLIC_UPLOAD_TRANSPORT` is `database`, so uploads go to Postgres and MinIO is not started.
- `NEXT_PUBLIC_DISABLE_SIGNUP` is `true`, so `/signup` redirects to `/signin`.
- `NEXT_PRIVATE_SIGNING_LOCAL_FILE_PATH` points at `./example/cert.p12` for signing certificates.

The dependency guard is the Docker smoke step in `ci.yml`. It runs three commands against the freshly built image and fails the job if any is missing: `command -v soffice`, `command -v qpdf`, and `fc-list | grep -iq liberation`. The comment in that step ties these checks to the upload paths that depend on them. Without LibreOffice, `.docx` and `.doc` uploads fail with `DEPENDENCY_MISSING`. Without qpdf, encrypted PDF uploads fail. Without Liberation fonts, Word documents lose their metric-compatible substitutes. The runner stage of `docker/Dockerfile` installs `libreoffice-writer`, `font-liberation`, and `qpdf` with `apk`, which is what the guard verifies.

Important: no workflow in `.github/workflows` runs vitest. Unit and integration suites are not a CI gate in this repository. The only automated test gate is the E2E shard matrix, plus the build and image smoke checks. A pull request that breaks a unit test will not fail CI on its own, so run the affected vitest suite locally before merging.

## Choosing the narrowest test

Pick the narrowest layer that observes the behaviour you changed. Use the following decision flow.

```mermaid
flowchart TD
  A["Changed behaviour"] --> B{"Pure logic or module wiring in packages/lib?"}
  B -- Yes --> C{"Does it call soffice or qpdf?"}
  C -- No --> D["Run the single unit file with vitest"]
  C -- Yes --> E["Run the .integration.test.ts file and confirm it did not skip"]
  B -- No --> F{"Does it need the browser or the API surface?"}
  F -- "Single screen or route" --> G["Run one spec with test:dev and a file path"]
  F -- "Rendering or PDF output" --> H["Run the spec and inspect visual-regression diffs"]
  F -- "Rate limits" --> I["Run the rate-limit spec locally with the bypass flag unset"]
```

Practical rules that follow from the repository's guidance:

- Run one test file at a time before running a directory. For vitest, pass the file path to `vitest run` from `packages/lib`. For Playwright, pass the spec path through `test:dev`.
- Keep output quiet while iterating, but when a run fails, keep the full failure output. `AGENTS.md` asks for the narrowest quiet validation that proves the change, and for complete failure output when something breaks.
- Do not run `npm run build` to check a change unless asked; it takes about two minutes. Use `npx tsc --noEmit` for type checking a specific package when needed.
- When a change touches a binary-dependent path, confirm `soffice` or `qpdf` is available locally, or accept that the corresponding integration block will skip and rely on the CI image smoke step for the runtime dependency.
- For a change to job handlers, add or update the handler's unit test next to it, following the mock style in the directory sync sweep test. Keep Prisma mocked in unit tests; integration tests should not reuse those mocks.

## Related pages

- [Quickstart](../quickstart.md) for local services and the first run.
- [Deployment](../operations/deployment.md) for the runtime image and the dependencies it must include.
- [Jobs and PDF Pipeline](../architecture/jobs-and-pdf-pipeline.md) for the code paths behind the conversion and decryption integration tests.
- [SSO and Provisioning](../identity/sso-and-provisioning.md) for the sign-in behaviour that the authentication and sign-up E2E specs assert.
