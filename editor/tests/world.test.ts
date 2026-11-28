import assert from 'node:assert/strict';
import {test} from 'node:test';
import {empty,History,makePart,removeNodes,resolved,setFields,validateChanges,validateProject,type Snapshot} from '../src/world.ts';
import {kit,kits,preset,presets} from '../src/tools.ts';

const base='ab'.repeat(32);
const original={...makePart('Fountain ornament',[47,50,816]),id:'/Market#1/Finial#1'};
const locked={...makePart('Road',[0,48,800]),id:'/Road#1',editable:false};
const snapshot:Snapshot={format:'darling-snapshot',version:1,base,nodes:[original,locked],
  lighting:{time:17,brightness:2,ambient:[.3,.3,.3],outdoor:[.5,.5,.5],haze:1,density:.2,tint:[1,1,1],contrast:0,saturation:0,bloom:0,exposure:0},
  terrain:{origin:-16,step:16,side:2,heights:[0,0,0,0],materials:[0,0,0,0]}};
test('a project reopens with stable IDs and partial edits',()=>{
  const changes=empty(base);
  setFields(changes,original.id,{position:[50,51,820]});
  changes.added.push(makePart('Decorative wedge',[15,48,820],'Wedge'));
  const project=validateProject(JSON.parse(JSON.stringify({format:'darling-project',version:1,snapshot,changes})));
  assert.deepEqual(resolved(project.snapshot,project.changes),[
    {...original,position:[50,51,820]},locked,changes.added[0],
  ]);
  assert.deepEqual(Object.keys(changes.updates[original.id]),['position']);
});
test('rejects protected roads, stale bases, malicious fields, non-rotations and cycles',()=>{
  const changes=empty(base);
  changes.updates[locked.id]={position:[0,0,0]};
  assert.throws(()=>validateChanges(changes,snapshot),/protected/);
  delete changes.updates[locked.id];
  assert.throws(()=>validateChanges({...changes,base:'f'.repeat(64)},snapshot),/matching/);
  changes.updates[original.id]=JSON.parse('{"__proto__":{"Source":"script"}}');
  assert.throws(()=>validateChanges(changes,snapshot),/__proto__/);
  changes.updates[original.id]={rotation:[0,0,0,0,0,0,0,0,0]};
  assert.throws(()=>validateChanges(changes,snapshot),/rotation/);
  changes.updates={};
  const arch=kit('Limestone arch',[0,50,800]);
  arch[0].parent=arch[0].id;changes.added=arch;
  assert.throws(()=>validateChanges(changes,snapshot),/cyclic/);
});
test('group deletion undo and redo preserve the IDs and child transforms',()=>{
  const history=new History(empty(base));
  const tree=kit('Laurel tree',[0,49,800]);
  history.edit(c=>c.added.push(...tree));
  history.edit(c=>removeNodes(c,resolved(snapshot,c),[tree[0].id]));
  assert.equal(history.current.added.length,0);
  history.undo();assert.deepEqual(history.current.added,tree);
  history.redo();assert.equal(history.current.added.length,0);
});
test('every architectural kit and lighting preset passes the Roblox field limits',()=>{
  for(const name of kits)validateChanges({...empty(base),added:kit(name,[0,50,800])},snapshot);
  for(let i=0;i<presets.length;i++)validateChanges({...empty(base),lighting:preset(snapshot.lighting,i)},snapshot);
});
