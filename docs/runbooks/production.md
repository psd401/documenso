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

- `/api/health` returns 500 only when the database check fails ([`apps/remix/app/routes/api+/health.ts`](../../apps/remix/app/routes/api+/health.ts)).
- A missing signing certificate still returns 200, with `certificate: warning`. Check `/api/certificate-status` to confirm signing works.
- Port 3000 is not published to the host, so `curl localhost:3000` returns nothing. Test through Caddy or `docker exec`.

To stop the app only, run `sudo docker compose stop documenso` from the stack directory. `sudo docker compose down` stops the whole stack, including n8n and the database it shares with Documenso.

Logs: `sudo docker compose logs documenso --tail 50`. Caddy writes HTTP access logs for the n8n site only, so there are no HTTP access logs for Documenso.

### Nightly directory-sync sweep

The sweep runs inside the documenso container at 09:00 UTC (cron `0 9 * * *` in [`packages/lib/jobs/definitions/internal/directory-sync-sweep.ts`](../../packages/lib/jobs/definitions/internal/directory-sync-sweep.ts)). For each user with a Google account it re-reads directory data, ensures baseline membership, and applies the `DirectoryGroupMapping` rules.

- Prod runs `DIRECTORY_SYNC_REVOKE_MODE=log`. Planned revocations are recorded and nothing is removed.
- Prod has had 24 active mappings since 2026-10-30.
- The revocation circuit breaker tripped on every night checked (2026-10-31 to 2026-11-02, 11 planned revocations). In log mode that removes nothing.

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

Each compose `.bak` copy holds the same secrets as the live file.

## Roll back

1. From the stack directory, restore the saved compose file and recreate the app:

   ```bash
   cp docker-compose.yml.bak-pre-<change>-<timestamp> docker-compose.yml
   sudo docker compose up -d documenso
   ```

2. Run the same checks as after a deploy.

- An image built before the v2.18.0 upstream sync (#169, merged 2026-09-23) needs the SQL shim `~/psd401-stack/rollback-shim-v2.18.sql` first. BookStack page 278 has the command. Image `341a7bc` already contains #169.
- A release with a destructive migration needs a database restore from the pre-deploy dump. BookStack page 278, "Full rollback with database restore", has the steps.

## Waiting for prod (as of 2026-12-03)

- The newest image is `6f241bc` (digest `sha256:2da3fbf4150c7e82640fdc1faa20602290ee07822f6a5e4e270bc035a57f11f0`). `build-psd401.yml` run 41519846202 built it on 2026-11-02 from the #219 merge. No image has been built since.
- Dev moved to `6f241bc` on 2026-11-02.
- The last recorded prod deploy is 2026-09-29, to `341a7bc` (digest `sha256:c8526f353a6c68f0f5585b8648d5571e602d1fddd373314fc79492297298918d`). Confirm on the host before relying on this.

App changes on main that prod does not have:

| PR | Change | In an image |
|---|---|---|
| #201 | Removes the dead `/api/webhook/trigger` route | `6f241bc` |
| #219 | Directory sync: login only grants, and directory data can never confer admin | `6f241bc` |
| #202 | Parallel signers keep their shared signing slot (`use-editor-recipients.ts`) | none |
| #202 | A folder creator can bulk-move documents into their own ADMIN-tier folder (`bulk-move-envelopes.ts`) | none |
| #202 | Teamless dashboard text uses "organization" consistently | none |

The #202 fixes need a new build from main, then dev, then prod. The rest of #202 and the other commits since `341a7bc` change CI, tests, development tooling or docs.

To recompute this list:

```bash
# on the prod host: the pinned digest
grep -n 'documenso@sha256' /home/ubuntu/psd401-stack/docker-compose.yml
# locally: map the digest to its tag with the gh api command under Deploy, then
git log --oneline <tag>..origin/main
```

## Hand-made prod membership changes

The support membership router cannot grant team ADMIN. The router is the `documenso-support` skill's `membership.sh`, which calls `documenso-provision.sh` on the host. Its `add-group` and `remove-group` refuse any group that:

- is `INTERNAL_ORGANISATION`,
- has `organisationRole = ADMIN`, or
- is linked to a team with `teamRole = ADMIN`.

A team ADMIN grant therefore needs a direct `OrganisationGroupMember` insert on the prod database. To revert one, delete its row: `DELETE FROM "OrganisationGroupMember" WHERE id = '<row id>';`.

Changes made since late October:

- **CTE (team 112) and Bookkeeper (team 114) team ADMIN.** One row in `org_group_cte_admin` (2026-11-17) and one in `org_group_bookkeeper_admin` (2026-11-03). Both are for one of the support staff who hold the system admin role. No directory mapping targets a CTE group. Find the rows:

  ```sql
  SELECT id, "groupId", "organisationMemberId" FROM "OrganisationGroupMember"
  WHERE "groupId" IN ('org_group_cte_admin', 'org_group_bookkeeper_admin');
  ```

- **Health Rooms (team 125, `/t/health-rooms`), created 2026-10-28.** Document visibility is EVERYONE. `org_group_health_admin` is team ADMIN and sees every folder. Each of 17 buildings has a CUSTOM group `org_group_health_<code>` (team MEMBER) and a folder `health_folder_<code>`. Each folder's `allowedGroupIds` are its building group plus the admin group. Building codes: aes, des, ees, ghhs, gms, hhe, hrms, hbhs, kpms, kms, mes, phs, pie, pes, swe, ves, vge.
- **Health Rooms, pending.** Five health techs (PHS, VGE, AES, SWE, PIE) had never signed in on 2026-10-28, so they were not added. After each one signs in once, run `membership.sh add-group <email> org_group_health_<code>`. The request is Freshservice ticket 167710.
- **Health Rooms, folder lock.** The lock is UI-only. Documents left at the team root are visible to the whole team.
