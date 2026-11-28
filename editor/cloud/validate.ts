import { readFile, writeFile, stat } from 'node:fs/promises';
import { maxBytes, validateChanges, validateSnapshot } from '../src/world.ts';

const [snapshotPath, changesPath, destination] = process.argv.slice(2);
try {
  if ((await stat(changesPath)).size > maxBytes) throw new Error('Changes file exceeds 8 MiB.');
  const snapshot = validateSnapshot(JSON.parse(await readFile(snapshotPath,'utf8')));
  const changes = validateChanges(JSON.parse(await readFile(changesPath,'utf8')),snapshot);
  await writeFile(destination, JSON.stringify(changes));
  console.log('Verified world revision, native fields, identities and protected objects.');
} catch (error) {
  console.error('Editor validation failed:', error instanceof Error ? error.message : error);
  process.exitCode=1;
}
