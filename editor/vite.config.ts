import {readFileSync} from 'node:fs';
import {defineConfig} from 'vite';

const license=readFileSync(new URL('./node_modules/three/LICENSE',import.meta.url),'utf8');
const csp="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; connect-src https:; img-src 'self' blob: data:; base-uri 'none'; object-src 'none'; form-action 'none'";
export default defineConfig({
  base:'./',
  build:{assetsInlineLimit:0},
  server:{fs:{strict:true}},
  plugins:[{
    name:'editor-distribution',
    apply:'build',
    generateBundle(){this.emitFile({type:'asset',fileName:'THREE-LICENSE.txt',source:license});},
    transformIndexHtml(){
      return [{tag:'meta',attrs:{'http-equiv':'Content-Security-Policy',content:csp},injectTo:'head-prepend'}];
    },
  }],
});
