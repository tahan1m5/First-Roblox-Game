import * as T from 'three';
import {matrix,rotation,Viewport} from './view.ts';
import {asHex,fromHex,kit,kits,palettes,preset,presets,readNativeModel} from './tools.ts';
import {historyFor,recover,save} from './storage.ts';
import {assert,empty,History,makePart,materials,maxBytes,removeNodes,resolved,setFields,shapes,validateChanges,validateProject,validateSnapshot,type Changes,type Fields,type Lighting,type Part,type Shape,type Snapshot,type Vec,type WorldNode} from './world.ts';
import './style.css';

const icons: Record<string,string> = {
  mouse:'M5 3l14 9-7 1-3 7L5 3Z',move:'M12 3v18M3 12h18M9 6l3-3 3 3M9 18l3 3 3-3M6 9l-3 3 3 3m12-6 3 3-3 3',
  rotate:'M20 10a8 8 0 1 0 0 5m0-10v5h-5',scale:'M9 3H3v6m12 12h6v-6M3 3l7 7m11 11-7-7',
  undo:'M9 5l-5 5 5 5m-5-5h11a5 5 0 0 1 0 10',redo:'M15 5l5 5-5 5m5-5H9a5 5 0 0 0 0 10',
  box:'M12 2l9 5v10l-9 5-9-5V7l9-5Zm9 5-9 5-9-5m9 5v10',
  sun:'M12 3v3m0 12v3M3 12h3m12 0h3M5 5l2 2m10 10 2 2M5 19l2-2M17 7l2-2m-3 5a4 4 0 1 1-8 0 4 4 0 1 1 8 0',
  folder:'M3 19V5h7l2 3h9v11H3Z',pin:'M12 21s6-6 6-11a6 6 0 1 0-12 0c0 5 6 11 6 11Zm0-13v4',
  layers:'m12 3 9 5-9 5-9-5 9-5Zm9 9-9 5-9-5m18 9-9 5-9-5',play:'m8 5 12 7-12 7V5Z',
  grid:'M4 4h16v16H4Zm0 8h16M12 4v16',chevron:'m6 9 6 6 6-6',plus:'M12 5v14M5 12h14',
  export:'M12 3v12m-4-4 4 4 4-4m-12 4v5h16v-5',search:'M15 15l5 5m-3-9a6 6 0 1 1-12 0 6 6 0 0 1 12 0',
  expand:'M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6',panels:'M3 5h18v14H3Zm5 0v14m8-14v14',
  help:'M9 9a3 3 0 1 1 4 3c-1 1-1 1-1 3m0 3h.01m9-6a9 9 0 1 1-18 0 9 9 0 0 1 18 0',
  lock:'M7 10V7a5 5 0 0 1 10 0v3M5 10h14v11H5Z',eye:'M2 12s4-6 10-6 10 6 10 6-4 6-10 6-10-6-10-6Zm13 0a3 3 0 1 1-6 0 3 3 0 0 1 6 0',
  crown:'m3 7 4 4 5-7 5 7 4-4-2 11H5L3 7Zm2 14h14',clock:'M12 7v5l3 2m6-2a9 9 0 1 1-18 0 9 9 0 0 1 18 0'
};
const svg=(name:string,size=17)=>`<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.65" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${icons[name]??icons.box}"/></svg>`;
const button=(id:string,label:string,icon:string,style='',title=label)=>`<button id="${id}" class="${style}" type="button" title="${title}" aria-label="${label}">${svg(icon)}<span>${label}</span></button>`;
document.querySelector('#app')!.innerHTML=`
<header class="top">
  <div class="brand"><div class="crest">${svg('crown',24)}</div><div><strong>Darling Kingdom</strong><small>WORLD EDITOR</small></div></div>
  <div class="top-divider"></div><div class="project"><span class="project-dot"></span><span id="project-name">No world open</span></div>
  <div class="spacer"></div><span id="saved" class="saved">Browser workspace</span>
  ${button('open','Open','folder','top-action')}${button('save','Save','export','top-action')}${button('export','Export changes','export','primary')}
</header>
<nav class="toolbar" aria-label="Editing tools">
  <div class="toolgroup">${button('select','Select','mouse','tool active','Select · Q')}${button('translate','Move','move','tool','Move · W')}${button('rotate','Rotate','rotate','tool','Rotate · E')}${button('scale','Scale','scale','tool','Scale · R')}</div>
  <div class="toolgroup">${button('undo','Undo','undo','icon-only','Undo · Ctrl+Z')}${button('redo','Redo','redo','icon-only','Redo · Ctrl+Shift+Z')}</div>
  <div class="toolgroup">${button('snap','Snap','grid','tool active','Toggle 1 stud and 15° snapping')}${button('space','World','layers','tool','Switch between world and local axes')}</div>
  <div class="spacer"></div>${button('toggle-panels','Panels','panels','icon-only')}${button('help','Help','help','icon-only')}${button('play','Play preview','play','play-button')}
</nav>
<main class="workspace">
  <aside class="left-panel">
    <div class="panel-head"><strong>${svg('layers')} Explorer</strong>${button('collapse-tree','Toggle Explorer','chevron','icon-only')}</div>
    <section id="explorer"><label class="search">${svg('search',14)}<input id="tree-filter" aria-label="Search objects" placeholder="Search objects…"></label><div id="tree" class="tree"></div></section>
    <div class="panel-head toolbox-head"><strong>${svg('box')} Toolbox</strong>${button('collapse-tools','Toggle Toolbox','chevron','icon-only')}</div>
    <section id="toolbox"><div class="mini-tabs"><button id="parts-tab" class="active">Parts</button><button id="kits-tab">Kits</button><button id="assets-tab">Assets</button><button id="land-tab">Land</button></div><div id="tool-content"></div></section>
  </aside>
  <div id="left-grip" class="grip" aria-hidden="true"></div>
  <section id="viewport" class="viewport" aria-label="World scene">
    <div class="viewport-bar"><span>${svg('pin',15)} <strong id="location">Market Square</strong></span><div class="viewport-actions"><button id="market" title="Frame Market Square">Market</button><button id="island" title="Frame Darling Kingdom">Island</button><button id="grid" title="Toggle viewport grid" aria-label="Toggle grid">${svg('grid',15)}</button><button id="fullscreen" title="Fullscreen viewport" aria-label="Fullscreen">${svg('expand',15)}</button></div></div>
    <div id="empty" class="empty"><div class="empty-card"><div class="crest">${svg('crown',32)}</div><h1>Open Darling Kingdom</h1><p>Choose a world snapshot from GitHub Actions or reopen an editor project.</p><button id="empty-open" class="primary">${svg('folder')} Open world</button></div></div>
    <div class="axes"><span>Y</span><i></i><span>X</span><span>Z</span></div>
    <div id="viewport-note" class="viewport-note">Drag to orbit <b>·</b> Right drag to pan <b>·</b> Scroll to zoom</div>
    <div id="play-controls" hidden><strong>Browser play preview</strong><button id="camera-mode">Change camera</button><button id="pause">Pause</button><button id="reset-play">Reset</button><button id="stop-play">Exit preview</button></div>
    <div id="context" class="context" hidden></div>
  </section>
  <div id="right-grip" class="grip" aria-hidden="true"></div>
  <aside class="right-panel">
    <div class="pane-tabs"><button id="properties-tab" class="active">${svg('panels',15)} Properties</button><button id="lighting-tab">${svg('sun',15)} Lighting</button></div>
    <label id="prop-search" class="search">${svg('search',14)}<input id="prop-filter" aria-label="Search properties" placeholder="Search properties…"></label>
    <div id="inspector"></div>
  </aside>
</main>
<footer class="status"><span class="status-ready"><i></i><span id="message" role="status">Ready</span></span><span id="total">0 objects</span><div class="spacer"></div><span id="fps">FPS —</span><span id="draw">Draws —</span><span id="triangles">Triangles —</span><span id="memory">Heap —</span><select id="quality" aria-label="Graphics quality"><option>Low</option><option>Medium</option><option>High</option></select><button id="theme" title="Switch light or dark theme" aria-label="Switch theme">${svg('sun',15)}</button></footer>
<input id="file" type="file" accept=".json,.rbxmx" hidden>
<dialog id="dialog"><div id="dialog-body"></div><form method="dialog"><button>Close</button></form></dialog>`;

const el=<T extends HTMLElement=HTMLElement>(id:string)=>document.getElementById(id) as T;
const click=(id:string,fn:()=>void)=>el(id).addEventListener('click',fn);
const escape=(value:string)=>value.replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]!));
const viewport=el('viewport');
let view:Viewport|undefined;
try{ view=new Viewport(viewport); } catch {el('message').textContent='WebGL 2 is unavailable in this browser';}
let snapshot:Snapshot|undefined, history:History|undefined;
let nodes:WorldNode[]=[], selected:string[]=[];
let hierarchy=new Map<string,WorldNode[]>();
let target:Vec=[26,48.35,806], snap=true, local=false, grid=false, playing=false;
let panel='properties',toolbox='parts', timer:number|undefined, clipboard:Part[]=[];
let brush:'Laurel tree'|'Rose planter'|undefined;
const expanded=new Set<string>(),locked=new Set<string>(),hidden=new Set<string>();
const cachedAssets:{name:string; nodes:WorldNode[]; favorite:boolean}[]=[];

function notify(message:string){el('message').textContent=message;el('message').title=message;}
function error(err:unknown){notify(err instanceof Error?err.message:String(err));}
function autoSave(){
  clearTimeout(timer);
  if(!snapshot||!history)return;
  const base=snapshot,changes=history.current;
  el('saved').textContent='Saving…';
  timer=window.setTimeout(()=>{void save(base,changes).then(()=>{el('saved').textContent='Saved in browser';}).catch(()=>{el('saved').textContent='Autosave unavailable';});},250);
}
function open(base:Snapshot,changes=empty(base.base)){
  if(playing)stop();
  snapshot=base;history=new History(changes);selected=[];expanded.clear();locked.clear();hidden.clear();cachedAssets.length=0;
  for(const node of base.nodes) if(node.name==='DarlingKingdomIsland'||node.name==='MarketArtCourt')expanded.add(node.id);
  el('project-name').textContent='Darling Kingdom';el('empty').hidden=!!view;
  if(!view)el('empty').querySelector('p')!.textContent='WebGL 2 is disabled here. Open this project in a browser with hardware acceleration to use the viewport.';
  view?.open(base);render();notify('World opened');autoSave();
}
function edit(action:(changes:Changes)=>void,label:string){
  if(!history||!snapshot){notify('Open a world first');return;}
  try{
    history.edit(next=>{action(next);validateChanges(next,snapshot!);});
    render();notify(label);autoSave();
  }catch(err){error(err);render();}
}
function setSelection(id?:string,extend=false){
  if(id)selected=extend?(selected.includes(id)?selected.filter(n=>n!==id):[...selected,id]):[id];
  else if(!extend) selected=[];
  render();
}
function selectionParts(editable=false):Part[]{
  const selectedSet=new Set(selected);
  for(const id of selectedSet)for(const node of hierarchy.get(id)??[])selectedSet.add(node.id);
  return nodes.filter((n):n is Part=>n.kind==='part'&&selectedSet.has(n.id)&&(!editable||(n.editable&&!locked.has(n.id))));
}
function render(){
  nodes=snapshot&&history?resolved(snapshot,history.current):[];
  const ids=new Set(nodes.map(n=>n.id));
  selected=selected.filter(id=>ids.has(id));
  hierarchy=new Map();
  for(const node of nodes){
    const group=hierarchy.get(node.parent);
    if(group)group.push(node);else hierarchy.set(node.parent,[node]);
  }
  renderTree();renderInspector();
  const parts=nodes.filter((n):n is Part=>n.kind==='part'&&!hidden.has(n.id)).map(p=>locked.has(p.id)?{...p,editable:false}:p);
  const selectedNode=selected.length===1?nodes.find(n=>n.id===selected[0]):undefined;
  const visualSelection=selectionParts(selectedNode?.kind==='group'&&!selectedNode.editable);
  view?.setParts(parts,visualSelection.map(p=>p.id));
  if(snapshot&&history)view?.light(history.current.lighting??snapshot.lighting);
  for(const id of ['save','export','play'])el<HTMLButtonElement>(id).disabled=!snapshot||id==='play'&&!view;
  el<HTMLButtonElement>('undo').disabled=!history?.canUndo;el<HTMLButtonElement>('redo').disabled=!history?.canRedo;
  el('total').textContent=`${nodes.length.toLocaleString()} objects${selected.length?' · '+selected.length+' selected':''}`;
}
const filterText=(id:string)=>el<HTMLInputElement>(id).value.toLowerCase().trim();
function renderTree(){
  const tree=el('tree'), f=filterText('tree-filter');
  if(!nodes.length){tree.innerHTML='<p class="hint">Open a world to see its objects.</p>';return;}
  const children=hierarchy;
  const rows: {n:WorldNode;depth:number}[]=[];
  const dive=(id:string,depth:number)=>{
    for(const n of children.get(id)??[]){
      rows.push({n,depth});
      if(expanded.has(n.id))dive(n.id,depth+1);
    }
  };
  if(f)nodes.filter(n=>n.name.toLowerCase().includes(f)).slice(0,300).forEach(n=>rows.push({n,depth:0}));else dive('',0);
  tree.innerHTML=rows.map(({n,depth},i)=>`<div class="tree-row ${selected.includes(n.id)?'chosen':''}" style="--indent:${Math.min(depth,8)}" data-row="${i}"><button class="tree-chevron" tabindex="-1" aria-label="Expand ${escape(n.name)}">${n.kind==='group'?(expanded.has(n.id)?'▾':'▸'):''}</button><button class="tree-name" title="${escape(n.name)}">${svg(n.kind==='group'?'folder':'box',14)} <span>${escape(n.name)}</span>${locked.has(n.id)||!n.editable&&n.kind==='part'?svg('lock',12):''}</button></div>`).join('')||'<p class="hint">No matching objects.</p>';
  for(const row of tree.querySelectorAll<HTMLElement>('[data-row]')){
    const n=rows[Number(row.dataset.row)].n;
    row.querySelector('.tree-chevron')!.addEventListener('click',()=>{if(n.kind==='group'){if(!expanded.delete(n.id))expanded.add(n.id);renderTree();}});
    row.querySelector('.tree-name')!.addEventListener('click',event=>{const e=event as MouseEvent;setSelection(n.id,e.shiftKey||e.metaKey||e.ctrlKey);});
    row.addEventListener('dblclick',()=>focus());
    row.addEventListener('contextmenu',event=>{event.preventDefault();if(!selected.includes(n.id))setSelection(n.id);context(event);});
    row.draggable=n.id.startsWith('e-')&&!locked.has(n.id);
    row.addEventListener('dragstart',e=>e.dataTransfer?.setData('application/x-world-object',n.id));
    if(n.kind==='group'&&n.id.startsWith('e-')){
      row.addEventListener('dragover',e=>{if(e.dataTransfer?.types.includes('application/x-world-object'))e.preventDefault();});
      row.addEventListener('drop',e=>{
        const id=e.dataTransfer?.getData('application/x-world-object');if(!id)return;
        e.preventDefault();e.stopPropagation();edit(c=>{const part=c.added.find(x=>x.id===id);if(part)part.parent=n.id;},'Moved into '+n.name);
      });
    }
  }
}
function row(label:string,inner:string){return `<label class="field" data-label="${escape(label.toLowerCase())}"><span>${escape(label)}</span>${inner}</label>`;}
const input=(name:string,value:string|number,type='text',attrs='')=>`<input data-val="${name}" aria-label="${name}" type="${type}" value="${escape(String(value))}" ${attrs}>`;
function menu(values:readonly string[],current:string,key:string){
  return `<select data-val="${key}" aria-label="${key}">${values.map(v=>`<option ${v===current?'selected':''}>${escape(v)}</option>`).join('')}</select>`;
}
function vecRow(field:string,v:Vec){
  return row(field,`<div class="vector">${v.map((n,i)=>`<label><small>${'XYZ'[i]}</small>${input(field+' '+ 'XYZ'[i],Number(n.toFixed(2)),'number','step="0.1"')}</label>`).join('')}</div>`);
}
function filterProps(){
  const f=filterText('prop-filter');
  for(const row of el('inspector').querySelectorAll<HTMLElement>('[data-label]'))row.hidden=panel==='properties'&&!row.dataset.label!.includes(f);
}
function renderInspector(){
  const target=el('inspector');el('prop-search').hidden=panel!=='properties';
  if(panel==='lighting'){renderLighting();return;}
  const p=selectionParts()[0], editable=selectionParts(true);
  if(!p){target.innerHTML='<div class="property-empty">'+svg('mouse',27)+'<strong>No selection</strong><p>Select an object in Explorer or in the viewport.</p></div>';return;}
  const euler=new T.Euler().setFromRotationMatrix(rotation(p.rotation));
  const degrees=[euler.x,euler.y,euler.z].map(T.MathUtils.radToDeg) as Vec;
  const group=nodes.find(n=>selected.includes(n.id)&&n.kind==='group');
  target.innerHTML=`<div class="selected-label">${svg(group?'folder':'box',19)}<div><strong>${escape(group?.name??p.name)}</strong><small>${editable.length?selectionParts().length+' selected':'Protected world geometry'}</small></div></div>
  <fieldset ${editable.length?'':'disabled'}>
  <h3>Transform</h3>${vecRow('Position',p.position)}${vecRow('Rotation',degrees)}${vecRow('Size',p.size)}
  <h3>Appearance</h3>${row('Name',input('Name',p.name))}${row('Shape',menu(shapes,p.shape,'Shape'))}${row('Material',menu(materials,p.material,'Material'))}
  ${row('Colour',input('Colour',asHex(p.color),'color'))}${row('Transparency',input('Transparency',p.transparency,'number','min="0" max="1" step="0.05"'))}
  ${row('Reflectance',input('Reflectance',p.reflectance,'number','min="0" max="1" step="0.05"'))}
  <div class="swatches">${palettes.map(([name,hex],i)=>`<button data-swatch="${i}" aria-label="${name}" title="${name}" style="--swatch:${hex}"></button>`).join('')}</div>
  <h3>Physics</h3>${(['Anchored','Collision','Cast shadow'] as const).map((key,i)=>row(key,`<input type="checkbox" data-val="${key}" aria-label="${key}" ${[p.anchored,p.collide,p.shadow][i]?'checked':''}>`)).join('')}
  ${p.id.startsWith('e-')&&editable.length===1?`<h3>Roblox metadata</h3>
  ${row('Tags',input('Tags',(p.tags??[]).join(', ')))}${row('Attributes JSON',input('Attributes JSON',JSON.stringify(p.attributes??{})))}
  <p class="hint">Separate tags with commas. Attributes accept strings, numbers and true/false.</p>`:''}
  </fieldset>`;
  const change=(props:Partial<Fields>,label:string)=>edit(c=>{for(const item of editable)setFields(c,item.id,props);},label);
  const entries:Record<string,keyof Fields>={Name:'name',Shape:'shape',Material:'material',Colour:'color',Transparency:'transparency',Reflectance:'reflectance',Anchored:'anchored',Collision:'collide','Cast shadow':'shadow'};
  for(const field of target.querySelectorAll<HTMLInputElement|HTMLSelectElement>('[data-val]'))field.addEventListener('change',()=>{
    const key=field.dataset.val!, property=entries[key];
    if(key==='Tags'||key==='Attributes JSON'){
      try{
        const value=key==='Tags'?field.value.split(',').map(t=>t.trim()).filter(Boolean):JSON.parse(field.value);
        edit(c=>{const part=c.added.find(n=>n.id===p.id);if(part?.kind==='part'){
          if(key==='Tags')part.tags=value;else part.attributes=value;
        }},'Updated Roblox metadata');
      }catch(err){error(err);renderInspector();}
      return;
    }
    if(property){
      const value=field instanceof HTMLInputElement&&field.type==='checkbox'?field.checked:key==='Colour'?fromHex(field.value):field instanceof HTMLInputElement&&field.type==='number'?field.valueAsNumber:field.value;
      change({[property]:value},'Updated '+key.toLowerCase());return;
    }
    const [prop,axis]=key.split(' '),i='XYZ'.indexOf(axis), value=Number(field.value);
    if(prop==='Position'){
      const distance=value-p.position[i];
      edit(c=>{for(const item of editable){const next=[...item.position] as Vec;next[i]+=distance;setFields(c,item.id,{position:next});}},'Moved selection');
    } else if(prop==='Size'){
      const ratio=value/p.size[i];
      edit(c=>{for(const item of editable){const next=[...item.size] as Vec;next[i]*=ratio;setFields(c,item.id,{size:next});}},'Resized selection');
    } else {
      const angle=T.MathUtils.degToRad(value-degrees[i]);
      const axisVector=new T.Vector3().setComponent(i,1);
      const delta=new T.Quaternion().setFromAxisAngle(axisVector,angle);
      edit(c=>{for(const item of editable)setFields(c,item.id,{rotation:matrix(delta.clone().multiply(new T.Quaternion().setFromRotationMatrix(rotation(item.rotation))))});},'Rotated selection');
    }
  });
  for(const item of target.querySelectorAll<HTMLButtonElement>('[data-swatch]'))item.onclick=()=>{
    const [label,hex,material]=palettes[Number(item.dataset.swatch)];
    change({color:fromHex(hex),material},'Applied '+label);
  };
  filterProps();
}
function renderLighting(){
  const target=el('inspector');
  if(!snapshot||!history){target.innerHTML='<p class="hint">Open a world to edit its lighting.</p>';return;}
  const light=history.current.lighting??snapshot.lighting;
  target.innerHTML=`<div class="selected-label">${svg('sun',21)}<div><strong>World lighting</strong><small>Native Roblox effects</small></div></div><h3>Preset</h3>
  ${row('Look',menu(['Custom',...presets.map(p=>p[0])],'Custom','Preset'))}
  <h3>Environment</h3>
  ${([['Time of day','time',0,23.99],['Brightness','brightness',0,5],['Haze','haze',0,10],['Density','density',0,1],['Exposure','exposure',-3,3]] as const).map(([label,key,min,max])=>row(label,input(key,Number(light[key].toFixed(3)),'number',`min="${min}" max="${max}" step="0.05"`))).join('')}
  ${row('Ambient',input('ambient',asHex(light.ambient),'color'))}${row('Outdoor ambient',input('outdoor',asHex(light.outdoor),'color'))}
  <h3>Colour correction</h3>${row('Tint',input('tint',asHex(light.tint),'color'))}${row('Contrast',input('contrast',light.contrast,'number','min="-1" max="1" step="0.05"'))}${row('Saturation',input('saturation',light.saturation,'number','min="-1" max="1" step="0.05"'))}${row('Bloom (Roblox)',input('bloom',light.bloom,'number','min="0" max="2" step="0.05"'))}
  <p class="hint">The viewport approximates light and haze. Bloom is inspected in the generated Roblox place.</p>
  <button id="reset-light" class="wide">Reset to island lighting</button>`;
  for(const item of target.querySelectorAll<HTMLInputElement|HTMLSelectElement>('[data-val]'))item.onchange=()=>{
    const key=item.dataset.val!;
    if(key==='Preset'){const index=presets.findIndex(p=>p[0]===item.value);if(index>=0)edit(c=>{c.lighting=preset(light,index);},'Applied '+item.value);return;}
    const value=item instanceof HTMLInputElement&&item.type==='color'?fromHex(item.value):Number(item.value);
    edit(c=>{c.lighting={...light,[key]:value} as Lighting;},'Updated lighting');
  };
  click('reset-light',()=>edit(c=>{delete c.lighting;},'Restored island lighting'));
}
function focus(){
  const part=selectionParts()[0];if(part){const size=Math.min(120,Math.max(6,...part.size));view?.focus(part.position,[size*1.4,size*1.2,size*1.45]);}
}
function addParts(parts:WorldNode[],label:string){
  if(!history){notify('Open a world first');return;}
  selected=parts.filter(n=>!n.parent).map(n=>n.id);
  edit(c=>{c.added.push(...parts);},label);
}
function addShape(shape:Shape,at=target){
  addParts([makePart(shape==='Ball'?'Sphere':shape,[at[0],at[1]+2,at[2]],shape)],'Added '+shape);
}
function translatePicked(axis:0|1|2,kind:'align'|'distribute'){
  const parts=selectionParts(true).sort((a,b)=>a.position[axis]-b.position[axis]);
  if(parts.length<(kind==='align'?2:3)){notify('Select more editable objects');return;}
  edit(c=>parts.forEach((p,i)=>{
    const v=[...p.position] as Vec;
    v[axis]=kind==='align'?parts[0].position[axis]:parts[0].position[axis]+(parts.at(-1)!.position[axis]-parts[0].position[axis])*i/(parts.length-1);
    setFields(c,p.id,{position:v});
  }),kind==='align'?'Aligned selection':'Distributed selection');
}
function snapToCursor(){
  const parts=selectionParts(true);
  if(!parts.length){notify('Select an editable object first');return;}
  const bottom=Math.min(...parts.map(p=>p.position[1]-p.size[1]/2));
  const center=[parts.reduce((sum,p)=>sum+p.position[0],0)/parts.length,bottom,parts.reduce((sum,p)=>sum+p.position[2],0)/parts.length];
  edit(c=>{for(const part of parts)setFields(c,part.id,{position:part.position.map((n,i)=>n+target[i]-center[i]) as Vec});},'Snapped to the surface');
}
function duplicate(){
  const parts=selectionParts(true);
  if(!parts.length){notify('Select an editable object first');return;}
  addParts(parts.map(p=>makePart(p.name+' copy',[p.position[0]+3,p.position[1],p.position[2]+3],p.shape,{size:p.size,rotation:p.rotation,color:p.color,material:p.material,transparency:p.transparency,reflectance:p.reflectance,anchored:p.anchored,collide:p.collide,shadow:p.shadow,tags:p.tags,attributes:p.attributes})),'Duplicated selection');
}
function copy(){clipboard=structuredClone(selectionParts());notify(clipboard.length+' objects copied');}
function paste(){
  if(!clipboard.length){notify('Copy objects in this workspace first');return;}
  const delta=[target[0]-clipboard[0].position[0],target[1]+2-clipboard[0].position[1],target[2]-clipboard[0].position[2]];
  addParts(clipboard.map(p=>({...p,id:'e-'+crypto.randomUUID(),parent:'',editable:true,position:p.position.map((n,i)=>n+delta[i]) as Vec})),'Pasted selection');
}
function remove(){
  const editable=selected.filter(id=>nodes.some(n=>n.id===id&&n.editable)&&!locked.has(id));
  if(!editable.length){notify('Select an editable object first');return;}
  edit(c=>removeNodes(c,nodes,editable),'Deleted selection');
}
function group(){
  const ids=selected.filter(id=>id.startsWith('e-')&&!locked.has(id));
  if(!ids.length){notify('Select new objects to group');return;}
  const id='e-'+crypto.randomUUID();
  selected=[id];expanded.add(id);
  edit(c=>{c.added.push({id,parent:'',kind:'group',name:'Group',editable:true});for(const n of c.added)if(ids.includes(n.id))n.parent=id;},'Grouped new objects');
}
function ungroup(){
  const ids=selected.filter(id=>nodes.some(n=>n.id===id&&n.kind==='group'&&n.editable)&&!locked.has(id));
  if(!ids.length){notify('Select an editor group to ungroup');return;}
  edit(c=>{
    const parents=new Map(c.added.map(n=>[n.id,n.parent]));
    for(const n of c.added){while(ids.includes(n.parent))n.parent=parents.get(n.parent)??'';}
    selected=c.added.filter(n=>ids.includes(parents.get(n.id)??'')&&!ids.includes(n.id)).map(n=>n.id);
    c.added=c.added.filter(n=>!ids.includes(n.id));
  },'Ungrouped new objects');
}
const contextActions:[string,()=>void][]=[
  ['Frame selection · F',focus],['Duplicate · Ctrl+D',duplicate],['Copy · Ctrl+C',copy],['Paste here · Ctrl+V',paste],
  ['Group new objects · Ctrl+G',group],['Ungroup new objects',ungroup],
  ['Align X',()=>translatePicked(0,'align')],['Align Y',()=>translatePicked(1,'align')],['Align Z',()=>translatePicked(2,'align')],
  ['Distribute X',()=>translatePicked(0,'distribute')],['Distribute Z',()=>translatePicked(2,'distribute')],
  ['Snap selection to cursor',snapToCursor],
  ['Lock / unlock for editing',()=>{for(const n of selectionParts())if(!locked.delete(n.id))locked.add(n.id);render();}],
  ['Hide / show in viewport',()=>{for(const n of selectionParts())if(!hidden.delete(n.id))hidden.add(n.id);render();}],
  ['Delete selection',remove]
];
function context(event:MouseEvent){
  const menu=el('context'),rect=viewport.getBoundingClientRect();
  menu.innerHTML=contextActions.map(([name],i)=>`<button data-action="${i}">${escape(name)}</button>`).join('');
  menu.hidden=false;menu.style.left=Math.max(0,Math.min(rect.width-210,event.clientX-rect.left))+'px';
  menu.style.top=Math.max(40,Math.min(rect.height-menu.offsetHeight-12,event.clientY-rect.top))+'px';
  for(const item of menu.querySelectorAll<HTMLButtonElement>('[data-action]'))item.onclick=()=>{menu.hidden=true;contextActions[Number(item.dataset.action)][1]();};
}
document.addEventListener('click',event=>{if(!el('context').contains(event.target as Node))el('context').hidden=true;});
function renderToolbox(){
  for(const tab of ['parts','kits','assets','land'])el(tab+'-tab').classList.toggle('active',tab===toolbox);
  const content=el('tool-content');
  if(toolbox==='land'){
    content.innerHTML='<p class="hint">Choose a brush, then click an open patch of land to plant three native decorations. Choose Select or Escape to stop.</p><button id="plant-trees" class="wide">Laurel grove</button><button id="plant-roses" class="wide">Rose planters</button>';
    const equip=(name:'Laurel tree'|'Rose planter')=>{
      el('select').click();brush=name;notify('Brush ready: '+name+' · click the ground');
    };
    click('plant-trees',()=>equip('Laurel tree'));click('plant-roses',()=>equip('Rose planter'));
    return;
  }
  if(toolbox==='assets'){
    content.innerHTML=`<p class="hint">Add native Roblox XML models. Each file is limited to 600 objects and 2 MB.</p>
    ${button('browse-asset','Import RBXMX','folder','wide')}${button('url-asset','Import via HTTPS','export','wide')}<label class="search">${svg('search',14)}<input id="asset-filter" aria-label="Search assets" placeholder="Search session library…"></label><div id="asset-list"></div>`;
    click('browse-asset',choose);click('url-asset',showImport);
    const list=el('asset-list');
    const show=()=>{
      list.innerHTML=cachedAssets.map((asset,i)=>({asset,i})).filter(({asset})=>asset.name.toLowerCase().includes(filterText('asset-filter'))).sort((a,b)=>Number(b.asset.favorite)-Number(a.asset.favorite)).map(({asset,i})=>`<div class="library-row"><button data-copy="${i}" title="Insert another instance">${escape(asset.name)}</button><button data-star="${i}" aria-label="Favourite ${escape(asset.name)}">${asset.favorite?'★':'☆'}</button></div>`).join('');
      for(const button of list.querySelectorAll<HTMLButtonElement>('[data-copy]'))button.onclick=()=>{const asset=cachedAssets[Number(button.dataset.copy)];placeAsset(asset.nodes,asset.name);};
      for(const button of list.querySelectorAll<HTMLButtonElement>('[data-star]'))button.onclick=()=>{const asset=cachedAssets[Number(button.dataset.star)];asset.favorite=!asset.favorite;show();};
    };
    el('asset-filter').oninput=show;show();
  } else {
    content.innerHTML=`<div class="part-grid">${(toolbox==='parts'?shapes:kits).map((shape,i)=>`<button draggable="true" data-part="${i}" aria-label="${shape==='Ball'?'Sphere':shape.replace('CornerWedge','Corner wedge')}" title="Click to add or drag into the viewport"><b aria-hidden="true" class="piece piece-${i%5}">${toolbox==='parts'?['◆','●','⬭','◢','◣'][i]:['⌒','Ⅱ','⌂','▟','▤','╫','▰','♣','✿','▦','♜'][i]}</b><span>${shape==='Ball'?'Sphere':shape.replace('CornerWedge','Corner wedge')}</span></button>`).join('')}</div>`;
    for(const item of content.querySelectorAll<HTMLButtonElement>('[data-part]')){
      const i=Number(item.dataset.part), tab=toolbox;
      item.onclick=()=>spawnTool(tab,i,target);
      item.ondragstart=e=>e.dataTransfer?.setData('application/x-world-tool',tab+':'+i);
    }
  }
}
function spawnTool(tab:string,i:number,at:Vec){
  if(snap)at=at.map((n,j)=>j===1?n:Math.round(n)) as Vec;
  if(tab==='parts'&&shapes[i]) addShape(shapes[i],at);
  if(tab==='kits'&&kits[i])addParts(kit(kits[i],at),'Added '+kits[i]);
}
function placeAsset(template:WorldNode[],label:string){
  const parts=template.filter((n):n is Part=>n.kind==='part');
  const center:Vec=[parts.reduce((sum,p)=>sum+p.position[0],0)/parts.length,Math.min(...parts.map(p=>p.position[1]-p.size[1]/2)),parts.reduce((sum,p)=>sum+p.position[2],0)/parts.length];
  const ids=new Map(template.map(n=>[n.id,'e-'+crypto.randomUUID()]));
  addParts(template.map(n=>({...n,id:ids.get(n.id)!,parent:ids.get(n.parent)??'',
    ...(n.kind==='part'?{position:n.position.map((v,i)=>v-center[i]+target[i]) as Vec}:{})})),'Imported '+label);
}
function importModel(raw:string,name:string){
  assert(snapshot,'Open a world before importing a model.');
  const imported=readNativeModel(raw,snapshot);
  cachedAssets.push({name,nodes:imported,favorite:false});
  placeAsset(imported,name);renderToolbox();
}
function showImport(){
  const body=el('dialog-body');
  body.innerHTML='<h2>Import native Roblox XML</h2><p>Use an HTTPS address that permits browser cross-origin downloads. You can also download the .rbxmx file yourself and use Open.</p><form id="url-form"><input id="asset-url" type="url" aria-label="Model HTTPS address" placeholder="https://…/model.rbxmx" required><button class="primary">Import</button></form><p id="url-message" role="status"></p>';
  el<HTMLDialogElement>('dialog').showModal();
  el<HTMLFormElement>('url-form').onsubmit=async event=>{
    event.preventDefault();
    const status=el('url-message');status.textContent='Reading model…';
    try{
      const url=new URL(el<HTMLInputElement>('asset-url').value);
      assert(url.protocol==='https:'&&!url.username&&!url.password&&url.pathname.toLowerCase().endsWith('.rbxmx'),'Use a direct HTTPS link ending in .rbxmx.');
      const response=await fetch(url,{credentials:'omit',referrerPolicy:'no-referrer',redirect:'error',signal:AbortSignal.timeout(12000)});
      assert(response.ok&&response.body,'The file could not be downloaded.');
      const reader=response.body.getReader();const decoder=new TextDecoder();let received=0,raw='';
      try{while(true){const result=await reader.read();if(result.done)break;received+=result.value.length;assert(received<=2_000_000,'The file exceeds 2 MB.');raw+=decoder.decode(result.value,{stream:true});}raw+=decoder.decode();}
      finally{await reader.cancel();}
      importModel(raw,url.pathname.split('/').at(-1)??'Native model');
      el<HTMLDialogElement>('dialog').close();
    }catch(err){status.textContent=err instanceof Error?err.message+' If the host blocks CORS, use a downloaded file.':'Import failed.';}
  };
}
function download(name:string,value:unknown){
  const url=URL.createObjectURL(new Blob([JSON.stringify(value)],{type:'application/json'}));
  const a=document.createElement('a');a.href=url;a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(url),1500);
}
const choose=()=>el<HTMLInputElement>('file').click();
async function openFile(file:File){
  assert(file.size<=maxBytes,'The file exceeds 8 MiB.');
  if(file.name.toLowerCase().endsWith('.rbxmx')){assert(file.size<=2_000_000,'The model exceeds 2 MB.');importModel(await file.text(),file.name);return;}
  assert(file.name.toLowerCase().endsWith('.json'),'Open a Darling JSON snapshot/project, or a native Roblox .rbxmx model.');
  const data=JSON.parse(await file.text());
  if(data.format==='darling-project'){const project=validateProject(data);open(project.snapshot,project.changes);}
  else if(data.format==='darling-changes'){assert(snapshot,'Open the matching snapshot first.');open(snapshot,validateChanges(data,snapshot));}
  else open(validateSnapshot(data));
}
function stepHistory(redo:boolean){
  if(!history)return;
  if(redo)history.redo();else history.undo();
  render();autoSave();notify(redo?'Redo':'Undo');
}
function stop(){
  playing=false;view?.stopPlay();el('play-controls').hidden=true;
  el('viewport-note').textContent='Drag to orbit · Right drag to pan · Scroll to zoom';
  el('play').classList.remove('active');
}
for(const id of ['select','translate','rotate','scale'] as const)click(id,()=>{
  if(playing)stop();
  brush=undefined;
  for(const other of ['select','translate','rotate','scale'])el(other).classList.toggle('active',other===id);
  view?.setMode(id);
});
click('undo',()=>stepHistory(false));click('redo',()=>stepHistory(true));
click('snap',()=>{snap=!snap;view?.setSnap(snap);el('snap').classList.toggle('active',snap);});
click('grid',()=>{grid=!grid;view?.setGrid(grid);el('grid').classList.toggle('active',grid);});
click('space',()=>{local=!local;view?.setLocal(local);el('space').querySelector('span')!.textContent=local?'Local':'World';});
click('open',choose);click('empty-open',choose);
el<HTMLInputElement>('file').onchange=()=>{
  const picker=el<HTMLInputElement>('file'),file=picker.files?.[0];if(file)void openFile(file).catch(error);picker.value='';
};
click('save',()=>{
  if(!snapshot||!history)return;
  const project={format:'darling-project',version:1,snapshot,changes:history.current};
  download('Darling-Kingdom.project.json',project);
  void save(snapshot,history.current,true).then(()=>notify('Project saved and downloaded')).catch(()=>notify('Project downloaded; browser storage is unavailable'));
});
click('export',()=>{
  if(!snapshot||!history)return;
  try{download('Darling-Kingdom.changes.json',validateChanges(history.current,snapshot));notify('Changes exported for GitHub review');}
  catch(err){error(err);}
});
click('market',()=>{view?.focus([47,49,816],[75,63,91]);el('location').textContent='Market Square';});
click('island',()=>{view?.focus([0,60,0],[1240,2590,1800]);el('location').textContent='Darling Kingdom';});
click('fullscreen',()=>{void (document.fullscreenElement?document.exitFullscreen():viewport.requestFullscreen()).catch(error);});
click('toggle-panels',()=>document.body.classList.toggle('focus-mode'));
click('collapse-tree',()=>{el('explorer').hidden=!el('explorer').hidden;});
click('collapse-tools',()=>{el('toolbox').hidden=!el('toolbox').hidden;});
click('play',()=>{
  if(!snapshot||!view)return;
  if(playing){stop();return;}
  brush=undefined;el('pause').textContent='Pause';
  playing=true;el('play').classList.add('active');el('play-controls').hidden=false;view.startPlay();
  el('viewport-note').textContent='WASD or arrows to walk · Space to jump · Drag to look';
  view.renderer.domElement.focus();
});
click('stop-play',stop);click('camera-mode',()=>view?.playCommand('camera'));
click('pause',()=>{view?.playCommand('pause');el('pause').textContent=el('pause').textContent==='Pause'?'Resume':'Pause';});
click('reset-play',()=>view?.playCommand('reset'));
el('quality').onchange=()=>view?.setQuality(el<HTMLSelectElement>('quality').value as 'Low'|'Medium'|'High');
click('theme',()=>{document.body.classList.toggle('light');try{localStorage.setItem('darling-editor-theme',document.body.classList.contains('light')?'light':'dark');}catch{/* optional preference */}});
try{document.body.classList.toggle('light',localStorage.getItem('darling-editor-theme')==='light');}catch{/* unavailable */}
for(const t of ['properties','lighting'])click(t+'-tab',()=>{panel=t;el('properties-tab').classList.toggle('active',t==='properties');el('lighting-tab').classList.toggle('active',t==='lighting');renderInspector();});
for(const tab of ['parts','kits','assets','land'])click(tab+'-tab',()=>{toolbox=tab;renderToolbox();});
el('tree-filter').oninput=renderTree;el('prop-filter').oninput=filterProps;
click('help',()=>{
  const dialog=el<HTMLDialogElement>('dialog');
  el('dialog-body').innerHTML=`<h2>World Editor</h2><p>Use the viewport, Explorer or right-click menu to work on parts. Select several objects with Shift.</p>
  <p><kbd>Q</kbd> Select &nbsp; <kbd>W</kbd> Move &nbsp; <kbd>E</kbd> Rotate &nbsp; <kbd>R</kbd> Scale &nbsp; <kbd>F</kbd> Frame</p>
  <p><kbd>Ctrl+Z</kbd> Undo &nbsp; <kbd>Ctrl+Shift+Z</kbd> Redo &nbsp; <kbd>Ctrl+D</kbd> Duplicate &nbsp; <kbd>Delete</kbd> Delete</p>
  <p>Save downloads a portable project backup. Export changes prepares a small review file. Press Play preview for browser walking and jumping.</p><button id="versions">Saved versions</button><button id="compare">Compare with base</button><div id="version-list"></div>`;
  click('compare',()=>{
    if(!history||!snapshot){el('version-list').textContent='Open a world first.';return;}
    const changes=history.current;
    const list=[...Object.entries(changes.updates).map(([id,fields])=>'Changed '+(snapshot!.nodes.find(n=>n.id===id)?.name??id)+' · '+Object.keys(fields).join(', ')),
      ...changes.removed.map(id=>'Removed '+(snapshot!.nodes.find(n=>n.id===id)?.name??id)),
      ...changes.added.filter(n=>!n.parent).map(n=>'Added '+n.name),...changes.lighting?['Changed Lighting']:[]];
    el('version-list').innerHTML=list.length?'<ul>'+list.map(line=>'<li>'+escape(line)+'</li>').join('')+'</ul>':'<p>The world matches the baseline.</p>';
  });
  click('versions',async()=>{
    if(!snapshot){notify('Open a world first');return;}
    const versions=await historyFor(snapshot.base).catch(()=>undefined);
    el('version-list').innerHTML=versions?.map((v,i)=>`<button data-version="${i}">${escape(new Date(v.time).toLocaleString())}</button>`).join('')||'<p>No manual saves for this world yet.</p>';
    for(const b of el('version-list').querySelectorAll<HTMLButtonElement>('[data-version]'))b.onclick=()=>{if(snapshot&&versions){const restore=versions[Number(b.dataset.version)].changes;edit(c=>Object.assign(c,{...restore,lighting:restore.lighting}),'Restored a saved version');dialog.close();}};
  });
  dialog.showModal();
});
for(const [id,side] of [['left-grip','left'],['right-grip','right']] as const)el(id).addEventListener('pointerdown',event=>{
  const grip=el(id);grip.setPointerCapture(event.pointerId);
  grip.onpointermove=e=>{const width=side==='left'?e.clientX:innerWidth-e.clientX;document.documentElement.style.setProperty('--'+side,Math.max(160,Math.min(420,width))+'px');};
  grip.onpointerup=()=>{grip.onpointermove=null;};
});
viewport.addEventListener('dragover',event=>event.preventDefault());
viewport.addEventListener('drop',event=>{
  event.preventDefault();
  const data=event.dataTransfer;if(!data)return;
  const hit=view?.hit(event);if(hit)target=hit.location;
  if(data.files[0])void openFile(data.files[0]).catch(error);
  else{const [tab,index]=data.getData('application/x-world-tool').split(':');spawnTool(tab,Number(index),target);}
});
document.addEventListener('keydown',event=>{
  if(event.target instanceof HTMLInputElement||event.target instanceof HTMLSelectElement||event.target instanceof HTMLTextAreaElement||el<HTMLDialogElement>('dialog').open)return;
  if(playing){if(event.code==='Escape')stop();else if(view?.key(event.code,true))event.preventDefault();return;}
  const ctrl=event.ctrlKey||event.metaKey;
  const actions:Record<string,()=>void>=ctrl?{KeyZ:()=>stepHistory(event.shiftKey),KeyY:()=>stepHistory(true),KeyD:duplicate,KeyG:event.shiftKey?ungroup:group,KeyC:copy,KeyV:paste,KeyS:()=>el('save').click()}:{KeyQ:()=>el('select').click(),KeyW:()=>el('translate').click(),KeyE:()=>el('rotate').click(),KeyR:()=>el('scale').click(),KeyF:focus,Delete:remove,Escape:()=>{brush=undefined;setSelection();}};
  if(actions[event.code]){event.preventDefault();actions[event.code]();}
});
document.addEventListener('keyup',e=>{if(playing)view?.key(e.code,false);});
if(view){
  view.onPick=(hit,extend)=>{
    target=hit.location;
    if(!brush){setSelection(hit.id,extend);return;}
    if(!snapshot||!view)return;
    const name=brush;
    if(hit.id||target[1]<=0){notify('Choose open ground away from roads and existing objects');return;}
    const offsets=name==='Laurel tree'?[[0,0],[-7,6],[8,-5]]:[[0,0],[-3,3],[4,2]];
    const additions=offsets.flatMap(([x,z])=>{
      const px=target[0]+x,pz=target[2]+z,py=view!.heightAt(px,pz);
      if(Math.abs(py-target[1])>2)return [];
      return kit(name,[px,py,pz]);
    });
    if(additions.length)addParts(additions,'Planted '+name.toLowerCase()+' cluster');
    else notify('Choose flatter ground for planting');
  };
  view.onContext=(event,hit)=>{target=hit.location;if(hit.id&&!selected.includes(hit.id))setSelection(hit.id);context(event);};
  view.onTransform=fields=>edit(c=>{for(const [id,update] of fields)if(!locked.has(id))setFields(c,id,update);},'Transformed selection');
  view.onMetrics=(fps,calls,triangles)=>{
    el('fps').textContent='FPS '+fps;el('draw').textContent='Draws '+calls;
    el('triangles').textContent='Triangles '+triangles.toLocaleString();
    const browser=performance as Performance&{memory?:{usedJSHeapSize:number}};
    el('memory').textContent=browser.memory?'Heap '+Math.round(browser.memory.usedJSHeapSize/1048576)+' MB':'Heap unavailable';
  };
  view.setMode('select');view.setSnap(true);
}
renderToolbox();render();
void recover().then(local=>{if(!snapshot&&local)open(validateSnapshot(local.snapshot),validateChanges(local.changes,local.snapshot));}).catch(()=>{});
