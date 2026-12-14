// ABOUTME: Guards the root lockfile: one copy of react-router, at the same version as every @react-router/* package.
// ABOUTME: A second copy breaks nuqs SSR; a version skew breaks the typegen output from @react-router/dev.
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';

const LOCKFILE_PATH = path.resolve(__dirname, '../../../package-lock.json');

describe('react-router lockfile resolution', () => {
  it('installs exactly one copy of react-router', () => {
    const lockfile = JSON.parse(readFileSync(LOCKFILE_PATH, 'utf8')) as {
      packages: Record<string, { version?: string }>;
    };

    const installs = Object.entries(lockfile.packages)
      .filter(([installPath]) => installPath.endsWith('node_modules/react-router'))
      .map(([installPath, entry]) => `${installPath}@${entry.version}`);

    expect(installs).toHaveLength(1);
  });

  it('keeps every @react-router/* package at the react-router version', () => {
    const lockfile = JSON.parse(readFileSync(LOCKFILE_PATH, 'utf8')) as {
      packages: Record<string, { version?: string }>;
    };

    const routerVersion = lockfile.packages['node_modules/react-router']?.version;

    const skewed = Object.entries(lockfile.packages)
      .filter(([installPath]) => /node_modules\/@react-router\/[^/]+$/.test(installPath))
      .filter(([, entry]) => entry.version !== routerVersion)
      .map(([installPath, entry]) => `${installPath}@${entry.version}`);

    expect(routerVersion).toBeDefined();
    expect(skewed).toEqual([]);
  });
});
