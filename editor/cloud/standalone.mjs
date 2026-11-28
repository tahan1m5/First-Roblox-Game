import {readFile,writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';

const dist=new URL('../dist/',import.meta.url);
const file=await readFile(new URL('index.html',dist),'utf8');
const license=await readFile(new URL('THREE-LICENSE.txt',dist),'utf8');
const scriptTag=/<script type="module" crossorigin src="([^"]+)"><\/script>/;
const styleTag=/<link rel="stylesheet" crossorigin href="([^"]+)">/;
const scriptPath=file.match(scriptTag)?.[1], stylePath=file.match(styleTag)?.[1];
if(!scriptPath||!stylePath)throw new Error('Expected one Vite script and style.');
const js=(await readFile(new URL(scriptPath,dist),'utf8')).replace(/<\/script/gi,'<\\/script');
const css=await readFile(new URL(stylePath,dist),'utf8');
const hash=createHash('sha256').update(js).digest('base64');
const policy=`default-src 'none'; script-src 'sha256-${hash}'; style-src 'unsafe-inline'; connect-src https:; img-src blob: data:; base-uri 'none'; object-src 'none'; form-action 'none'`;
const html=file.replace(scriptTag,()=>`<script type="module">${js}</script>`).replace(styleTag,()=>`<style>${css}</style>`)
    .replace(/<meta http-equiv="Content-Security-Policy"[^>]*>/i,'')
  .replace('<head>',`<head><meta http-equiv="Content-Security-Policy" content="${policy}">`);
await writeFile(process.argv[2]??'build/Darling-World-Editor.html',html.replace('<!doctype html>','<!doctype html>\n<!--\n'+license+'-->'));
