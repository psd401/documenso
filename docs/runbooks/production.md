# Production runbook

Production is `https://documenso.psd401.net`. Root `CLAUDE.md` is gitignored, so a fresh clone does not have it, and the `openwiki/` links that point at it do not resolve. Start here instead.

The full procedures are in the district BookStack, book "Documenso" (book 76, listed in [`docs/bookstack.page-ids.json`](../bookstack.page-ids.json)):

- Page 336, the Emergency Operations Runbook (dev + AWS prod): restart, logs, failure modes, where credentials live.
- Page 275, Production Environment: host, SSH, backups, maintenance mode and rollback.
- Page 278, Updating & Redeploying: build, deploy, rollback, and the v2.18.0 rollback shim.
- Page 367, Network Access: the n8n IP gate and the SSH lockdown.

Pages 275, 278 and 336 were last verified against main `ca681feb1` on 2026-09-24.

## Where production runs

- One EC2 host in the INFRA-CORE VPC runs a Docker Compose stack in `/home/ubuntu/psd401-stack/`.
- The stack runs `documenso`, `postgres` (which also holds the n8n database), `caddy` and `n8n`.
- The live `docker-compose.yml` exists only on the host. `docker/production/compose.yml` in this repo is the upstream default, not the prod reference.
- Containers run with `restart: unless-stopped`, so Docker brings them back after a host reboot.
- SSH is open only to the district public egress addresses and the FortiClient VPN egress. Never allowlist the surrounding /16 blocks, which cover the whole WA-state school network. The SSH command is in [`docs/superpowers/plans/2026-04-30-aws-cutover.md`](../superpowers/plans/2026-04-30-aws-cutover.md).
- Since 2026-12-01 the host is registered with AWS Systems Manager. EC2 Instance Connect works with OS user `ubuntu` from a district address.
- Make prod changes (deploys, restarts, database writes) only after school hours. Run `date` first. Read-only queries are fine at any time.

## Unattended jobs

### The documenso container

The container serves the app and runs the background job sweeps, including the directory-sync sweep below.

Prod has no Docker healthcheck, so `docker compose ps` never shows `(unhealthy)`. Check the container state and the health endpoint instead:

```bash
sudo docker inspect --format '{{.State.Status}} restarts={{.State.RestartCount}}' psd401-stack-documenso-1
curl -s https://documenso.psd401.net/api/health
```

- `/api/health` returns 500 when the database check fails or the certificate check throws ([`apps/remix/app/routes/api+/health.ts`](../../apps/remix/app/routes/api+/health.ts)).
- A missing signing certificate still returns 200, with `certificate: warning`. Check `/api/certificate-status` to confirm signing works.
- Port 3000 is not published to the host, so `curl localhost:3000` returns nothing. Test through Caddy or `docker exec`.

To stop the app only, run `sudo docker compose stop documenso` from the stack directory. `sudo docker compose down` stops the whole stack, including n8n and the database it shares with Documenso.

Logs: `sudo docker compose logs documenso --tail 50`. Caddy writes HTTP access logs for the n8n site only, so there are no HTTP access logs for Documenso.

### Nightly directory-sync sweep

The sweep runs inside the documenso container at 09:00 UTC (cron `0 9 * * *` in [`packages/lib/jobs/definitions/internal/directory-sync-sweep.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.ts)). For each user with a Google account it re-reads directory data, ensures baseline membership, and applies the `DirectoryGroupMapping` rules.

- Prod runs `DIRECTORY_SYNC_REVOKE_MODE=log`. Planned revocations are recorded and nothing is removed.
- In log mode a tripped revocation circuit breaker removes nothing either.

To check the last run, read the summary line:

```bash
sudo docker compose logs documenso --since 24h | grep 'directory-sync-sweep'
```

The line reads `processed=... syncFailures=... granted=...`. If `syncFailures` equals `processed`, the Google directory call failed for every user. That happened on 2026-10-27 (`invalid_grant`) and cleared the next night with no action. The cause was not found. The audit table has the per-type counts:

```sql
SELECT type, count(*) FROM "DirectorySyncAuditLog"
WHERE "createdAt" > now() - interval '1 day' GROUP BY type;
```

To stop it safely, change one env value in the host `docker-compose.yml`, then run `sudo docker compose up -d documenso` after school hours:

- `DIRECTORY_SYNC_REVOKE_MODE=off` stops all revocations.
- `GOOGLE_DIRECTORY_SYNC_ENABLED` set to anything but `true` limits the sweep to baseline membership.

Do not set `DIRECTORY_SYNC_REVOKE_MODE=enforce` on prod until #219 is deployed there. Under enforce, the image prod runs revokes at login without the circuit breaker.

### Nightly backup

A host cron job runs `/home/ubuntu/psd401-stack/backup.sh` at 08:00 UTC. It uploads a `pg_dump`, the n8n data and the stack config to `s3://psd401-documenso-backups/`. Uploads are stored in Postgres (`NEXT_PUBLIC_UPLOAD_TRANSPORT=database`), so the dump is the document backup.

- If the bucket has no object from the last day, the backup did not run.
- Before a risky change, run `sudo bash backup.sh` from the stack directory for an extra snapshot.

## Deploy

Deploy to on-prem dev first, verify, then promote to prod.

1. Build: `gh workflow run build-psd401.yml -R psd401/documenso --ref main`. The workflow pushes `ghcr.io/psd401/documenso:latest` and `:<short sha>` only after its soffice, qpdf and font checks pass.
2. Find the digest of the new tag:

   ```bash
   gh api '/orgs/psd401/packages/container/documenso/versions?per_page=5' \
     --jq '.[] | [.name, .created_at, (.metadata.container.tags | join(","))] | @tsv'
   ```

3. Deploy to dev and verify. Dev pulls `:latest` through `.env` `DOCUMENSO_IMAGE` (BookStack page 278). If `DOCUMENSO_IMAGE` names a local build, the pull fails and the old container keeps running.
4. On prod, after school hours, from `/home/ubuntu/psd401-stack/`:

   ```bash
   date
   cp docker-compose.yml docker-compose.yml.bak-pre-<change>-$(date +%Y%m%d-%H%M)
   # edit the ghcr.io/psd401/documenso@sha256:<digest> pin to the new digest
   sudo docker compose pull documenso && sudo docker compose up -d documenso
   ```

5. Run the two checks under "The documenso container". `/api/health` returns 502 for 15 to 25 seconds while the app boots, then 200.

Each compose `.bak` copy holds the same secrets as the live file. Run `chmod 600` on it, and delete it once the change is verified.

## Roll back

1. From the stack directory, restore the saved compose file and recreate the app:

   ```bash
   cp docker-compose.yml docker-compose.yml.bak-pre-rollback-$(date +%Y%m%d-%H%M)
   cp docker-compose.yml.bak-pre-<change>-<timestamp> docker-compose.yml
   sudo docker compose up -d documenso
   ```

2. Run the same checks as after a deploy.

- An image built before the v2.18.0 upstream sync (#169, merged 2026-09-23) needs the SQL shim `~/psd401-stack/rollback-shim-v2.18.sql` first. BookStack page 278 has the command. Image `341a7bc` already contains #169.
- A release with a destructive migration needs a database restore from the pre-deploy dump. BookStack page 278, "Full rollback with database restore", has the steps.

## What prod is missing

Prod pins an image by digest, so main can be ahead of prod. Before a deploy, list the app changes on main that the pinned image does not have. Changes to CI, tests, development tooling or docs need no deploy.

```bash
# on the prod host: the pinned digest
grep -n 'documenso@sha256' /home/ubuntu/psd401-stack/docker-compose.yml
# locally: map the digest to its tag with the gh api command under Deploy, then
git log --oneline <tag>..origin/main
```

## Hand-made prod membership changes

The support membership router (`membership.sh` in the `documenso-support` repo) refuses admin-tier groups by design. Record any membership change made outside it in the district BookStack, book "Documenso", not in this public repo.
