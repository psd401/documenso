# Files

- [Testing Strategy](test-strategy.md) - Explains the test layers in the Documenso repository (vitest unit and integration projects in packages/lib, the sharded Playwright E2E suite in packages/app-tests, binary-dependent tests that skip when soffice or qpdf are missing, and the CI gates), and how to choose the narrowest test for a change.
