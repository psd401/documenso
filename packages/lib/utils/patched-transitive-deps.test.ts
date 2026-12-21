// ABOUTME: Guards the root lockfile against transitive dependencies with known advisories.
// ABOUTME: Each entry is the first patched version from the matching Dependabot alert.
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';

const LOCKFILE_PATH = path.resolve(__dirname, '../../../package-lock.json');

type AdvisoryRange = { introducedIn: string; patched: string };

// Vulnerable when introducedIn <= version < patched. A package patched on
// several major lines lists one range per line.
const ADVISORY_RANGES: Record<string, AdvisoryRange | AdvisoryRange[]> = {
  fflate: { introducedIn: '0.7.0', patched: '0.7.5' },
  'adm-zip': { introducedIn: '0.0.0', patched: '0.6.1' },
  '@opentelemetry/core': { introducedIn: '0.0.0', patched: '2.8.0' },
  '@opentelemetry/propagator-jaeger': { introducedIn: '0.0.0', patched: '2.9.0' },
  'deepmerge-ts': { introducedIn: '0.0.0', patched: '8.0.0' },
  'ts-deepmerge': { introducedIn: '0.0.0', patched: '8.0.0' },
  // tar 8 changed extract() to return a promise, which breaks inngest-cli's
  // postinstall; the 8.0.x advisories stay open until inngest-cli moves to tar 8.
  tar: { introducedIn: '7.0.0', patched: '7.5.24' },
  'cross-spawn': { introducedIn: '7.0.0', patched: '7.1.1' },
  'follow-redirects': { introducedIn: '1.16.0', patched: '1.16.2' },
  next: { introducedIn: '16.0.0', patched: '16.4.1' },
  effect: { introducedIn: '0.0.0', patched: '3.22.1' },
  joi: { introducedIn: '18.0.0', patched: '18.3.1' },
  systeminformation: { introducedIn: '0.0.0', patched: '5.33.16' },
  undici: { introducedIn: '7.0.0', patched: '7.30.1' },
  // zod 3.x has no patched release (fix needs zod 4); this guards the 4.x copies.
  zod: { introducedIn: '4.0.0', patched: '4.6.6' },
  'body-parser': { introducedIn: '2.0.0', patched: '2.4.0' },
  sharp: { introducedIn: '0.0.0', patched: '0.35.5' },
  'source-map-js': { introducedIn: '1.0.0', patched: '1.2.2' },
  'proxy-addr': { introducedIn: '1.1.0', patched: '2.0.8' },
  compression: { introducedIn: '0.0.0', patched: '1.8.2' },
  'brace-expansion': [
    { introducedIn: '0.0.0', patched: '1.1.20' },
    { introducedIn: '2.0.0', patched: '2.1.6' },
    { introducedIn: '4.0.0', patched: '5.0.11' },
  ],
  '@grpc/grpc-js': { introducedIn: '1.14.0', patched: '1.14.5' },
  axios: { introducedIn: '1.13.0', patched: '1.20.0' },
};

const compareVersions = (left: string, right: string): number => {
  const leftParts = left.split('.').map(Number);
  const rightParts = right.split('.').map(Number);

  for (let index = 0; index < 3; index++) {
    const difference = (leftParts[index] ?? 0) - (rightParts[index] ?? 0);

    if (difference !== 0) {
      return difference;
    }
  }

  return 0;
};

describe('patched transitive dependencies', () => {
  const lockfile = JSON.parse(readFileSync(LOCKFILE_PATH, 'utf8')) as {
    packages: Record<string, { version?: string }>;
  };

  const ranges = Object.entries(ADVISORY_RANGES).flatMap(([name, range]) =>
    (Array.isArray(range) ? range : [range]).map((entry) => ({ name, ...entry })),
  );

  for (const { name, introducedIn, patched } of ranges) {
    it(`installs no ${name} in [${introducedIn}, ${patched})`, () => {
      const vulnerable = Object.entries(lockfile.packages)
        .filter(([installPath]) => installPath.endsWith(`node_modules/${name}`))
        .filter(
          ([, entry]) =>
            entry.version &&
            compareVersions(entry.version, introducedIn) >= 0 &&
            compareVersions(entry.version, patched) < 0,
        )
        .map(([installPath, entry]) => `${installPath}@${entry.version}`);

      expect(vulnerable).toEqual([]);
    });
  }
});
