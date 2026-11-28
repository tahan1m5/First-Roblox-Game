export type Vec = [number, number, number];
export type Matrix = [number, number, number, number, number, number, number, number, number];
export const identity: Matrix = [1, 0, 0, 0, 1, 0, 0, 0, 1];
export const shapes = ['Block', 'Ball', 'Cylinder', 'Wedge', 'CornerWedge'] as const;
export type Shape = typeof shapes[number];
export const materials = ['Plastic','SmoothPlastic','Wood','WoodPlanks','Marble','Slate','Concrete','Granite','Brick','Pebble','Cobblestone','Rock','Sandstone','Limestone','Pavement','Basalt','CrackedLava','Ground','Grass','LeafyGrass','Sand','Mud','Snow','Ice','Glacier','Metal','DiamondPlate','CorrodedMetal','Foil','Glass','Neon','Fabric','ForceField','Asphalt','Salt','Cardboard','Carpet','CeramicTiles','ClayRoofTiles','RoofShingles','Leather','Plaster','Rubber'] as const;
export type Material = typeof materials[number];
export type Fields = {
  name: string; position: Vec; rotation: Matrix; size: Vec; color: Vec; shape: Shape;
  material: Material; transparency: number; reflectance: number; anchored: boolean; collide: boolean; shadow: boolean;
};
export type Group = { id: string; parent: string; kind: 'group'; name: string; editable: boolean };
export type Metadata = { tags?: string[]; attributes?: Record<string, string | boolean | number> };
export type Part = Fields & Metadata & { id: string; parent: string; kind: 'part'; editable: boolean };
export type WorldNode = Group | Part;
export type Lighting = {
  time: number; brightness: number; ambient: Vec; outdoor: Vec; haze: number; density: number;
  tint: Vec; contrast: number; saturation: number; exposure: number; bloom: number;
};
export type Terrain = { origin: number; step: number; side: number; heights: number[]; materials: number[] };
export type Snapshot = { format: 'darling-snapshot'; version: 1; base: string; nodes: WorldNode[]; lighting: Lighting; terrain: Terrain };
export type Changes = {
  format: 'darling-changes'; version: 1; base: string; updates: Record<string, Partial<Fields>>;
  removed: string[]; added: WorldNode[]; lighting?: Lighting;
};
export type Project = { format: 'darling-project'; version: 1; snapshot: Snapshot; changes: Changes };
export const maxBytes = 8 * 1024 * 1024;
export const empty = (base: string): Changes => ({format:'darling-changes', version:1, base, updates:{}, removed:[], added:[]});
const validBase = (v: unknown): v is string => typeof v === 'string' && /^[a-f\d]{64}$/.test(v);
export function assert(ok: unknown, problem: string): asserts ok { if (!ok) throw new Error(problem); }
const record = (v: unknown): v is Record<string, unknown> => !!v && typeof v === 'object' && !Array.isArray(v);
const number = (v: unknown, min: number, max: number): v is number => typeof v === 'number' && Number.isFinite(v) && v >= min && v <= max;
const tuple = (v: unknown, length: number, min: number, max: number) =>
  Array.isArray(v) && v.length === length && v.every(n => number(n,min,max));
const name = (v: unknown) => typeof v === 'string' && !!v.trim() && v.length <= 80 && !/[\u0000-\u001f]/.test(v);
const originalId = (v: unknown): v is string => typeof v === 'string' && v.startsWith('/') && v.length <= 650;
const newId = (v: unknown): v is string => typeof v === 'string' && /^e-[a-f\d-]{36}$/.test(v);
const lightingValues = {
  time: [0, 23.999], brightness: [0, 5], haze: [0,10], density: [0,1],
  contrast: [-1,1], saturation: [-1,1], exposure: [-3,3], bloom: [0,2],
} as const;

function validateLighting(v: unknown): asserts v is Lighting {
  assert(record(v), 'Lighting must be an object.');
  for (const [key, range] of Object.entries(lightingValues)) assert(number(v[key], range[0], range[1]), 'Invalid lighting value: ' + key);
  for (const key of ['ambient','outdoor','tint']) assert(tuple(v[key],3,0,1), 'Invalid light colour: ' + key);
}
const isRotation = (v: unknown) => {
  if (!tuple(v,9,-1.001,1.001)) return false;
  const m = v as number[];
  const a = m.slice(0,3), b = m.slice(3,6), c = m.slice(6,9);
  const dot = (x: number[], y: number[]) => x.reduce((sum, n, i) => sum + n*y[i], 0);
  const cross = [a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
  return [a,b,c].every(row=>Math.abs(dot(row,row)-1)<0.003) &&
    Math.abs(dot(a,b))<0.003 && Math.abs(dot(a,c))<0.003 && Math.abs(dot(b,c))<0.003 &&
    Math.abs(dot(cross,c)-1)<0.004;
};
const checks: Record<keyof Fields,(v: unknown)=>unknown> = {
  name, position:v=>tuple(v,3,-8192,8192), size:v=>tuple(v,3,0.05,2048), rotation:isRotation,
  color:v=>tuple(v,3,0,1), shape:v=>shapes.includes(v as Shape), material:v=>materials.includes(v as Material),
  transparency:v=>number(v,0,1), reflectance:v=>number(v,0,1),
  anchored:v=>typeof v==='boolean', collide:v=>typeof v==='boolean', shadow:v=>typeof v==='boolean'
};
function validateFields(v: Record<string, unknown>, partial = false) {
  const keys = partial ? Object.keys(v) : Object.keys(checks);
  for (const key of keys) {
    assert(Object.hasOwn(checks,key) && checks[key as keyof Fields](v[key]), 'Invalid part property: ' + key);
  }
}
function validateTree(v: unknown, added: boolean): asserts v is WorldNode[] {
  assert(Array.isArray(v) && v.length <= (added ? 1800 : 8500),'Too many objects in this file.');
  const ids = new Map<string, {parent: string; kind: string}>();
  for (const node of v) {
    assert(record(node) && (added ? newId(node.id) : originalId(node.id)), 'Invalid object ID.');
    const id = node.id as string;
    assert(!ids.has(id) && typeof node.parent==='string' && (node.kind==='part' || node.kind==='group') &&
      typeof node.editable==='boolean' && (!added || node.editable) && name(node.name), 'Invalid object or duplicate ID.');
    if (node.kind==='part') validateFields(node);
    if (added) {
      const allowed=new Set(['id','parent','kind','name','editable',...(node.kind==='part'?[...Object.keys(checks),'tags','attributes']:[])]);
      assert(Object.keys(node).every(key=>allowed.has(key)), 'Unsupported native object property.');
      if(node.tags!==undefined) {
        assert(Array.isArray(node.tags) && node.tags.length<=24 && new Set(node.tags).size===node.tags.length &&
          node.tags.every(tag=>typeof tag==='string' && /^[A-Za-z0-9_ -]{1,48}$/.test(tag)), 'Invalid tags.');
      }
      if(node.attributes!==undefined) {
        assert(record(node.attributes) && Object.keys(node.attributes).length<=24 &&
          Object.entries(node.attributes).every(([key,value])=>/^[A-Za-z][A-Za-z0-9_]{0,47}$/.test(key) &&
            !key.startsWith('RBX') && key!=='EditorId' &&
            (typeof value==='boolean'||number(value,-1e9,1e9)||typeof value==='string'&&value.length<=200)), 'Invalid attributes.');
      }
    }
    ids.set(id, {parent:node.parent, kind:node.kind});
  }
  for (const node of ids.values()) {
    let ancestor = node.parent;
    for (let depth=0; ancestor; depth++) {
      const parent = ids.get(ancestor);
      assert(depth<32 && parent?.kind==='group','Invalid, cyclic or over-deep group.');
      ancestor = parent.parent;
    }
  }
}
export function validateSnapshot(v: unknown): Snapshot {
  assert(record(v) && v.format==='darling-snapshot' && v.version===1 && validBase(v.base), 'Choose a version 1 Darling snapshot.');
  validateTree(v.nodes,false); validateLighting(v.lighting);
  const t=v.terrain;
  assert(record(t) && Number.isInteger(t.side) && number(t.side,2,257) && number(t.origin,-4096,0) && number(t.step,4,64) &&
    tuple(t.heights,t.side*t.side,-100,1000) && tuple(t.materials,t.side*t.side,0,2) &&
    (t.materials as number[]).every(Number.isInteger), 'Invalid terrain preview.');
  return v as Snapshot;
}
export function validateChanges(v: unknown, snapshot: Snapshot): Changes {
  assert(record(v) && v.format==='darling-changes' && v.version===1 && v.base===snapshot.base,'Changes need their matching world snapshot.');
  validateTree(v.added,true);
  assert(record(v.updates) && Array.isArray(v.removed) && v.removed.length<=1800,'Invalid update list.');
  const permitted = new Set(snapshot.nodes.filter(n=>n.editable && n.kind==='part').map(n=>n.id));
  const removed = new Set(v.removed);
  assert(removed.size===v.removed.length,'Duplicate deletion.');
  for (const id of removed) assert(permitted.has(id as string),'Cannot delete a protected object.');
  for (const [id, fields] of Object.entries(v.updates)) {
    assert(permitted.has(id) && !removed.has(id) && record(fields),'Cannot change a protected or deleted object.');
    validateFields(fields,true);
  }
  if (v.lighting!==undefined) validateLighting(v.lighting);
  return v as Changes;
}
export function validateProject(v: unknown): Project {
  assert(record(v) && v.format==='darling-project' && v.version===1,'Choose a Darling project file.');
  const snapshot=validateSnapshot(v.snapshot);
  return {format:'darling-project', version:1, snapshot, changes:validateChanges(v.changes,snapshot)};
}
export function resolved(snapshot: Snapshot, changes: Changes): WorldNode[] {
  const removed=new Set(changes.removed);
  return [...snapshot.nodes.filter(n=>!removed.has(n.id)).map(n=>({...n,...changes.updates[n.id]})),...changes.added];
}
export function makePart(title: string, position: Vec, shape: Shape = 'Block', fields: Partial<Fields> & Metadata & {parent?: string} = {}): Part {
  return {id:'e-'+crypto.randomUUID(), parent:'', kind:'part', editable:true, name:title, position, shape,
    size:[5,4,5], color:[0.72,0.65,0.55], rotation:[...identity], material:'Marble',
    transparency:0, reflectance:0, anchored:true, collide:true, shadow:true,...fields};
}
export function setFields(changes: Changes, id: string, props: Partial<Fields>): void {
  const added=changes.added.find(n=>n.id===id);
  if (added) Object.assign(added,props);
  else changes.updates[id]={...changes.updates[id],...props};
}
export function removeNodes(changes: Changes, nodes: WorldNode[], ids: string[]): void {
  const doomed=new Set(ids);
  for (const id of doomed) for (const n of nodes) if (n.parent===id && n.editable) doomed.add(n.id);
  changes.added=changes.added.filter(n=>!doomed.has(n.id));
  for (const id of doomed) if (originalId(id)) {
    if (!changes.removed.includes(id)) changes.removed.push(id);
    delete changes.updates[id];
  }
}
export class History {
  current: Changes;
  private past: Changes[] = [];
  private future: Changes[] = [];
  constructor(initial: Changes) {this.current=initial;}
  get canUndo() {return this.past.length>0;}
  get canRedo() {return this.future.length>0;}
  edit(action: (draft: Changes)=>void) {
    const next=structuredClone(this.current);
    action(next);
    if (JSON.stringify(next)===JSON.stringify(this.current)) return;
    this.past.push(this.current);
    if (this.past.length>30) this.past.shift();
    this.current=next; this.future=[];
  }
  undo() {const prior=this.past.pop();if(prior){this.future.push(this.current);this.current=prior;}}
  redo() {const next=this.future.pop();if(next){this.past.push(this.current);this.current=next;}}
}
