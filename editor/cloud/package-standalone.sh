#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."

npm --prefix editor test
npm --prefix editor run build
bash editor/cloud/snapshot.sh

staging="$(mktemp -d "$PWD/build/.editor-download.XXXXXXXX")"
trap 'rm -rf -- "$staging"' EXIT
node editor/cloud/standalone.mjs "$staging/Darling-World-Editor.html"
node --input-type=module <<'JS'
import {readFileSync} from 'node:fs';
import {validateSnapshot} from './editor/src/world.ts';
const snapshot = validateSnapshot(JSON.parse(readFileSync('build/Darling-Kingdom.snapshot.json', 'utf8')));
console.log(`Verified the downloadable snapshot with ${snapshot.nodes.length} objects.`);
JS

cp build/Darling-Kingdom.snapshot.json "$staging/"
cp editor/START-HERE.txt "$staging/"
cp editor/README.md "$staging/USER-GUIDE.md"
cp editor/COMPATIBILITY.md editor/dist/THREE-LICENSE.txt "$staging/"
(
  cd "$staging"
  zip -q -9 Darling-World-Editor.zip Darling-World-Editor.html Darling-Kingdom.snapshot.json \
    START-HERE.txt USER-GUIDE.md COMPATIBILITY.md THREE-LICENSE.txt
)
unzip -t "$staging/Darling-World-Editor.zip"
mv "$staging/Darling-World-Editor.zip" build/Darling-World-Editor.zip
