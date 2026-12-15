# Files

- [Core Data Model](data-model.md) - Reference for the Prisma core entities (Envelope, EnvelopeItem, Recipient, Field, Folder, Organisation, Team, OrganisationClaim, ApiToken, BackgroundJob), their relations, and the invariants that break when persistence code changes without respecting them.

- [Background Jobs and PDF Pipeline](jobs-and-pdf-pipeline.md) - How background jobs are provided (local Postgres-backed, BullMQ, Inngest), how the local provider claims, retries, and cron-schedules work, why the seal-document sweep retries without an upper bound, and how DOCX-to-PDF, encrypted-PDF, and flattening steps depend on LibreOffice and qpdf.

- [System Architecture Overview](overview.md) - Map of the Documenso monorepo's apps and packages, the four request surfaces (REST v1, tRPC v2, internal tRPC, jobs callback) and the React Router UI, how the core packages depend on each other, and the vocabulary used by the other architecture pages.

