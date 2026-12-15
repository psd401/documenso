---
type: Reference
title: Public API v2 and n8n
description: >
  Public REST v1 and tRPC-based v2 API surfaces, team-bound API token resolution, the envelope folderId query contract external callers must respect, and the fact that this repository contains no n8n-specific integration code.
tags: [integrations, api, n8n, tokens]
verified:
  - by: openwiki/0.7.2
    at: 2026-12-14T08:15:33.500Z
sources:
  - id: openwiki-source-8037e2358a2c4f9b2c722a11
    resource: repo://AGENTS.md
  - id: openwiki-source-eff06c686490878c63aaf026
    resource: repo://apps/remix/server/router.ts
  - id: openwiki-source-48970ba94ad65be1c09d84b2
    resource: repo://apps/remix/server/trpc/hono-trpc-open-api.ts
  - id: openwiki-source-5a3d87c17134aecc2bcb3beb
    resource: repo://docs/bookstack.page-ids.json
  - id: openwiki-source-0d0509ff27a8d75dcf168d18
    resource: repo://docs/superpowers/plans/2026-04-30-aws-cutover.md
  - id: openwiki-source-5368b34b21045a6f2af62e00
    resource: repo://docs/superpowers/specs/2026-04-29-team-merge-design.md
  - id: openwiki-source-cd9167ee87349623e1cbbed1
    resource: repo://packages/api/hono.ts
  - id: openwiki-source-744e08231e1b88f4dfdc7945
    resource: repo://packages/api/v1/contract.ts
  - id: openwiki-source-cbd09f1d48453de8eb6ff545
    resource: repo://packages/api/v1/middleware/authenticated.ts
  - id: openwiki-source-4ee17b5dccb8d5fd78376e8c
    resource: repo://packages/api/v1/openapi.ts
  - id: openwiki-source-fb9c58aa6424a56aa194abd9
    resource: repo://packages/app-tests/e2e/api/v2/find-documents.spec.ts
  - id: openwiki-source-9287f9acd2780fccdd5e35e6
    resource: repo://packages/app-tests/e2e/api/v2/find-envelopes.spec.ts
  - id: openwiki-source-4da85d95a0d8380390e47e65
    resource: repo://packages/lib/jobs/definitions/internal/execute-webhook.handler.ts
  - id: openwiki-source-ddef99d065eef92445d0b191
    resource: repo://packages/lib/server-only/admin/admin-find-documents.ts
  - id: openwiki-source-88d1440164381829a53596eb
    resource: repo://packages/lib/server-only/envelope/find-envelopes.ts
  - id: openwiki-source-59f6e40d29d48852d8eae2be
    resource: repo://packages/lib/server-only/public-api/create-api-token.ts
  - id: openwiki-source-b5995e05be29f020ee9fd9ff
    resource: repo://packages/lib/server-only/public-api/get-api-token-by-token.ts
  - id: openwiki-source-e7b4d0b50a2fb183aa35810a
    resource: repo://packages/lib/server-only/rate-limit/rate-limits.ts
  - id: openwiki-source-6ec486ede82dcd79d3f3ec7c
    resource: repo://packages/lib/server-only/team/get-team.ts
  - id: openwiki-source-cd45a36aad410407405daa24
    resource: repo://packages/lib/server-only/webhooks/execute-webhook-call.ts
  - id: openwiki-source-b7607d598d778c97e54aa715
    resource: repo://packages/lib/server-only/webhooks/get-all-webhooks-by-event-trigger.ts
  - id: openwiki-source-f152316625dd5d238c936121
    resource: repo://packages/lib/server-only/webhooks/trigger/trigger-webhook.ts
  - id: openwiki-source-13348c96c574a899c861151e
    resource: repo://packages/lib/server-only/webhooks/zapier/subscribe.ts
  - id: openwiki-source-06be6eab8cfcb326123e5ec1
    resource: repo://packages/lib/server-only/webhooks/zapier/validateApiToken.ts
  - id: openwiki-source-dab125be2e5297fb966354b3
    resource: repo://packages/lib/utils/teams.ts
  - id: openwiki-source-b45e053c307246e596652b2b
    resource: repo://packages/prisma/schema.prisma
  - id: openwiki-source-3b31b280266eee09fa6dea16
    resource: repo://packages/trpc/server/admin-router/find-documents.ts
  - id: openwiki-source-a99206a8e74fc28b082d30e3
    resource: repo://packages/trpc/server/context.ts
  - id: openwiki-source-c12ec47e80266c11c8dca043
    resource: repo://packages/trpc/server/envelope-router/bulk-move-envelopes.ts
  - id: openwiki-source-0852e75ad171985932daf375
    resource: repo://packages/trpc/server/envelope-router/find-envelopes.ts
  - id: openwiki-source-c8d7816145799297f67da682
    resource: repo://packages/trpc/server/envelope-router/find-envelopes.types.ts
  - id: openwiki-source-5308933632a386736cc451bc
    resource: repo://packages/trpc/server/open-api.ts
  - id: openwiki-source-15b2f7706d0c12f68dc31709
    resource: repo://packages/trpc/server/trpc.ts
generated: { by: "openwiki/0.7.2", at: "2026-12-14T08:15:33.500Z" }
---

# Public API v2 and n8n

External callers reach Documenso through two HTTP surfaces: a deprecated REST API (`/api/v1`, ts-rest) and the current v2 API (`/api/v2`, plus a `/api/v2-beta` alias), which is generated from tRPC procedures. Both authenticate with a bearer API token, and that token is bound to exactly one team. This page covers those surfaces, the team-binding rules, the `folderId` filtering contract for envelope search, and where automation-platform code (n8n, Zapier, outbound webhooks) actually lives.

## Public API surfaces

| Mount | Implementation | Status in code |
| --- | --- | --- |
| `/api/v1/*` | ts-rest contract `ApiContractV1` served by `tsRestHonoApp` in `packages/api/hono.ts` | Every operation is marked deprecated in the contract, but the route stays mounted and rate limited |
| `/api/v2/*` | tRPC procedures with OpenAPI metadata, served by `openApiTrpcServerHandler` | Current API, titled "Documenso v2 API" |
| `/api/v2-beta/*` | Same tRPC handler with `isBeta: true` | Same router; only the endpoint prefix differs |

The v2 API is mounted in `apps/remix/server/router.ts`. The `openapi.json` routes and the download routes are registered before the generic `/api/v2/*` catch-all, because tRPC-to-OpenAPI cannot express the download routes' return types. Both `/api/v2/openapi.json` and `/api/v2-beta/openapi.json` return the same `openApiDocument` object ([`open-api.ts`](../../packages/trpc/server/open-api.ts)), whose `baseUrl` is always built from `/api/v2`, so the beta document advertises the stable prefix. The v2 document's security scheme is an `apiKey` in the `Authorization` header.

The v1 deprecation status is visible only in metadata. The contract sets `deprecated: true` on each operation with the text "This endpoint is deprecated, but will continue to be supported" ([`contract.ts`](../../packages/api/v1/contract.ts)), and the v1 OpenAPI description says "API V1 has been deprecated" ([`openapi.ts`](../../packages/api/v1/openapi.ts)). There is no runtime gate: `/api/v1/*` gets CORS and the `apiV1RateLimit` middleware in the same router. The v1 surface also includes `/api/v1/me` (a credential check) and three Zapier endpoints under `/api/v1/zapier/*`.

Rate limits on the public surfaces are configured in [`rate-limits.ts`](../../packages/lib/server-only/rate-limit/rate-limits.ts): `apiV2RateLimit` and `apiV1RateLimit` each allow 1000 requests per minute. The v2 limiter applies to both `/api/v2/*` and `/api/v2-beta/*`. Separately, token resolution asserts an organisation-level API limit unless a caller bypasses it (see below).

```mermaid
sequenceDiagram
  participant C as API client
  participant R as Hono router
  participant M as tRPC middleware
  participant T as getApiTokenByToken
  participant P as Procedure
  C->>R: HTTP request with Authorization header
  R->>M: route to OpenAPI procedure
  M->>T: hash token and load ApiToken with team
  T-->>M: token row or rejection
  M->>P: ctx with teamId from token
  P-->>C: response scoped to token team
```

Caption: how a v2 request with a bearer token reaches a procedure. Token resolution and team binding happen before the procedure runs.

## Token lifecycle and resolution

Tokens are created through the tRPC `apiToken` router ([`router.ts`](../../packages/trpc/server/api-token-router/router.ts)). `createApiToken` ([`create-api-token.ts`](../../packages/lib/server-only/public-api/create-api-token.ts)) generates an `api_`-prefixed value, stores only its hash, and returns the raw value once. The creator must hold the `MANAGE_TEAM` role on the target team; the check uses `buildTeamWhereQuery`, which resolves membership through organisation groups.

The `ApiToken` model ([`schema.prisma`](../../packages/prisma/schema.prisma)) has a required `teamId` foreign key to `Team` and a nullable `userId` foreign key to `User`. Both relations cascade on delete. The model has no override column that lets a token reach a second team.

`getApiTokenByToken` ([`get-api-token-by-token.ts`](../../packages/lib/server-only/public-api/get-api-token-by-token.ts)) is the single resolver used by the v2 tRPC middleware, the v1 middleware, and the Zapier and credential handlers. It:

- hashes the presented value and looks up the row with its `team`, organisation owner and `user` relations; an unknown value gets `UNAUTHORIZED` with the message "Invalid token";
- rejects when the token's user or the organisation owner is disabled;
- rejects expired tokens with `EXPIRED_CODE`;
- asserts the organisation API limit unless `bypassRateLimit` is set (the Zapier validation path sets it);
- if the token has no `userId`, substitutes the organisation owner as the acting user;
- updates `lastUsedAt` at most once per minute, as a fire-and-forget write whose failure is only logged.

Authorization headers may use either `Bearer api_…` or a bare `api_…` value; both middlewares split on `Bearer ` before resolving.

## Team binding: one token, one team

A token-authenticated request is bound to the team stored on the token row, not to anything the caller sends.

- In the v2 tRPC path, `authenticatedMiddleware` and `maybeAuthenticatedMiddleware` in [`trpc.ts`](../../packages/trpc/server/trpc.ts) take the token branch only when an `Authorization` header is present and the procedure has OpenAPI metadata. That branch sets `teamId` to `apiToken.teamId`, sets `user` to the token user, and clears `session`. The `x-team-id` header is not read on this branch.
- The `x-team-id` header is parsed in [`context.ts`](../../packages/trpc/server/context.ts) into `ctx.teamId`. It is only used on the session branch, where `authenticatedMiddleware` uses `ctx.teamId || -1`. A value of `-1` matches no team, so a session caller without the header gets no team data from team-scoped queries.
- In the v1 path, [`authenticated.ts`](../../packages/api/v1/middleware/authenticated.ts) passes `apiToken.team` into each handler and builds the audit user from the team name when a team is present.
- Membership is still checked on every call. `findEnvelopes` resolves the team through `getTeamById` for the token's user ([`find-envelopes.ts`](../../packages/lib/server-only/envelope/find-envelopes.ts)), and that lookup only returns teams the user reaches through organisation groups ([`get-team.ts`](../../packages/lib/server-only/team/get-team.ts), [`teams.ts`](../../packages/lib/utils/teams.ts)). A token therefore stops returning data if its user loses team access.

Consequences for integrators:

- A single key only sees its own team's envelopes. A district-wide or multi-team workflow needs one token per team.
- Admin search (`adminFindDocuments`) has no team parameter, but it is reachable only through `adminProcedure`, which requires a session and `isAdmin`. Bearer tokens cannot reach it.
- Team merges discard the source teams' API tokens. The team-merge design lists API tokens among the items deleted with source teams ([design spec](../../docs/superpowers/specs/2026-04-29-team-merge-design.md)), and integrations using those tokens stop working. See [Teams and access](../identity/teams-and-access.md).

## The folderId contract every external caller must respect

The v2 envelope search is `GET /envelope` (meta path in [`find-envelopes.types.ts`](../../packages/trpc/server/envelope-router/find-envelopes.types.ts)). Its `folderId` query parameter is an optional string. The tRPC router ([`envelope-router/find-envelopes.ts`](../../packages/trpc/server/envelope-router/find-envelopes.ts)) passes it unchanged to the business function in `packages/lib/server-only/envelope/find-envelopes.ts`, which is the file that owns the filtering logic.

The folder filter in that function is a ternary:

```ts
// Folder filter
qb =
  folderId !== undefined
    ? qb.where('Envelope.folderId', '=', folderId)
    : qb.where('Envelope.folderId', 'is', null);
```

So:

- Omitting `folderId` does not search every folder. It filters to `folderId IS NULL`, which returns root-level envelopes only.
- Passing `folderId` returns only envelopes in that folder.
- The route has no way to ask for "all folders", and the function's `folderId` type is `string`, so a caller cannot express a null filter either.

The filter is combined with other rules: soft-deleted envelopes are excluded, the team must match, and an envelope is visible only if its visibility is within the caller's team role threshold or the caller owns it. A caller searching by title or external ID without `folderId` gets zero rows for envelopes that were filed into folders, with no error. Any integration that looks envelopes up by criteria must pass the folder it expects.

Folder assignment is done by `bulk/move` ([`bulk-move-envelopes.ts`](../../packages/trpc/server/envelope-router/bulk-move-envelopes.ts)). It checks that the target folder belongs to the team and is visible to the caller (or owned by them) before setting `folderId`. The procedure's OpenAPI metadata is commented out in source, so the generated v2 document does not describe it, and the bearer-token branch requires OpenAPI metadata. Treat bearer-token access to that route as unsupported unless the code changes.

## n8n: where the integration actually lives

There is no n8n integration module in this repository. A search of the source tree finds no n8n code under `packages/` or `apps/`. The only mentions are documentation and deployment notes:

- [`docs/superpowers/plans/2026-04-30-aws-cutover.md`](../../docs/superpowers/plans/2026-04-30-aws-cutover.md) runs n8n as a separate container beside the Documenso stack, with its own database and reverse-proxy hostname. Its open-items list notes that an automation token was scoped to a personal team instead of the team that n8n workflows needed, and that the scoping had to be fixed.
- [`docs/bookstack.page-ids.json`](../../docs/bookstack.page-ids.json) lists a documentation page titled "Network Access: n8n IP Gate & SSH Lockdown", which is outside this repository's code.

So n8n is an external client of the v2 API, and the repository's responsibility is limited to the contract above: team-bound tokens and explicit `folderId` on folder-scoped searches. The repository does provide two mechanisms that automation platforms use:

- **Outbound webhooks.** When an event fires, `triggerWebhook` ([`trigger-webhook.ts`](../../packages/lib/server-only/webhooks/trigger/trigger-webhook.ts)) finds enabled webhooks subscribed to that event within the team ([`get-all-webhooks-by-event-trigger.ts`](../../packages/lib/server-only/webhooks/get-all-webhooks-by-event-trigger.ts)) and enqueues an `internal.execute-webhook` job for each one. The job POSTs a JSON body with an `X-Documenso-Secret` header ([`execute-webhook-call.ts`](../../packages/lib/server-only/webhooks/execute-webhook-call.ts)). The call rejects private URLs, does not follow redirects, times out after 10 seconds, and records a `WebhookCall` row with the response ([`execute-webhook.handler.ts`](../../packages/lib/jobs/definitions/internal/execute-webhook.handler.ts)). An n8n webhook trigger can receive these calls.
- **Zapier endpoints.** `/api/v1/zapier/list-documents`, `/subscribe` and `/unsubscribe` are the only automation-platform-specific routes in `packages/api/hono.ts`. `subscribe` validates the token, re-checks `MANAGE_TEAM` for the token's team, and then creates a webhook scoped to that team ([`zapier/subscribe.ts`](../../packages/lib/server-only/webhooks/zapier/subscribe.ts)).

## Failure modes

- Unknown token: 401 with "Invalid token".
- Disabled token user or organisation owner: 401, even when the token is otherwise valid.
- Expired token: `EXPIRED_CODE` with status 401.
- Missing team membership for the token user: the team lookup returns no team, so team-scoped queries fail rather than falling back to another team.
- Unfiltered folder search: no error, just missing rows (see the `folderId` contract).
- Session requests with no `x-team-id` header: `teamId` becomes `-1`, so team-scoped queries return nothing.

## Extension points

New public v2 procedures must be added as tRPC procedures with OpenAPI metadata, and only `GET` and `POST` methods may be used in that metadata ([`AGENTS.md`](../../AGENTS.md)). Only procedures with that metadata accept bearer tokens and appear in the generated document. Changes to token resolution belong in `getApiTokenByToken`, which the v1, v2 and Zapier paths all share.

## Tests that matter

- [`find-envelopes.spec.ts`](../../packages/app-tests/e2e/api/v2/find-envelopes.spec.ts) covers root-only results without `folderId`, folder filtering, cross-team `folderId` returning nothing (lines around 869-915), and `x-team-id` spoofing being rejected on session requests (lines around 797-848).
- [`find-documents.spec.ts`](../../packages/app-tests/e2e/api/v2/find-documents.spec.ts) covers the same `folderId` behavior on the document search (lines around 408-470 and 1348-1400).
- [`test-unauthorized-api-access.spec.ts`](../../packages/app-tests/e2e/api/v2/test-unauthorized-api-access.spec.ts) covers unauthorized access and folder-filtered envelope listing (around lines 3075-3115 and 3292-3330). Its bulk-move cases call a route whose OpenAPI metadata is commented out, so verify those expectations before relying on them.
- [`bulk-move-envelopes.test.ts`](../../packages/trpc/server/envelope-router/bulk-move-envelopes.test.ts) is the unit test for folder moves.

For the wider data model behind tokens and envelopes, see [Data model](../architecture/data-model.md). For the overall API architecture, see [Architecture overview](../architecture/overview.md). Deployment of the n8n container is outside this repository's code; see [Deployment](../operations/deployment.md).
