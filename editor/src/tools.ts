import {assert, empty, identity, makePart, materials, shapes, validateChanges, type Lighting, type Shape, type Snapshot, type Vec, type WorldNode} from './world.ts';

export const palettes = [
  ['Limestone','#c5b7ab','Marble'],['Rose stone','#b7928e','Cobblestone'],
  ['Oxblood','#83475c','Wood'],['Violet slate','#494a56','Slate'],
  ['Laurel','#506750','Grass'],['Old brass','#a08559','Metal'],
  ['Amber','#f8d7a0','Neon'],['Mourning velvet','#463047','Fabric'],
] as const;
export const fromHex=(hex:string):Vec=>[1,3,5].map(i=>parseInt(hex.slice(i,i+2),16)/255) as Vec;
export const asHex=(v:Vec)=>'#'+v.map(n=>Math.floor(Math.max(0,Math.min(1,n))*255+.5).toString(16).padStart(2,'0')).join('');
export const presets = [
  ['Royal Gold',17.1,'#ffe5bc',2.4,.15,.28],['Dreamy Pink',16.2,'#ffdfef',2.1,.04,.32],
  ['Enchanted Fantasy',18.4,'#ebdeff',1.6,-.06,.48],['Gothic',19.2,'#c7bfd8',1.15,-.26,.12],
  ['Vintage Victorian',15.8,'#f5dbc4',1.7,-.19,.05],['Cinematic',17.5,'#e5e5ff',1.8,-.12,.18],
  ['Soft Pastel',14,'#ecdcff',2.1,-.11,.22],['Dark Fantasy',20,'#b9abd8',1.1,-.17,.22],
  ['Natural Daylight',13,'#ffffff',2.5,0,.03],['Moonlight',1,'#b6c5ff',1.65,-.16,.15],
  ['Golden Hour',17.45,'#ffe0ae',2.5,.1,.3],
] as const;
export function preset(base:Lighting,n:number):Lighting {
  const [,time,tint,brightness,saturation,bloom]=presets[n];
  return {...base,time,brightness,tint:fromHex(tint),saturation,bloom,
    outdoor:fromHex(time<5||time>=18?'#76728c':'#a6a1aa'),contrast:n===3?.17:.06,exposure:0};
}
export const kits=['Limestone arch','Stone column','Pitched roof','Garden steps','Low stone wall','Timber fence','Garden path','Laurel tree','Rose planter','Landing floor','Castle parapet'] as const;
const yaw=(angle:number)=>[Math.cos(angle),0,Math.sin(angle),0,1,0,-Math.sin(angle),0,Math.cos(angle)] as const;
function roll(a:number){return [Math.cos(a),-Math.sin(a),0,Math.sin(a),Math.cos(a),0,0,0,1] as const;}
export function kit(label:typeof kits[number], at:Vec):WorldNode[]{
  const id='e-'+crypto.randomUUID(), nodes:WorldNode[]=[{id,parent:'',name:label,kind:'group',editable:true}];
  function stone(title:string,x:number,y:number,z:number,size:Vec,material:typeof materials[number]='Marble',shade='#c5b7ab',shape:Shape='Block', angle=0, bank=0){
    nodes.push(makePart(title,[at[0]+x,at[1]+y,at[2]+z],shape,{parent:id,size,material,color:fromHex(shade),rotation:bank?[...roll(bank)]:[...yaw(angle)]}));
  }
  if(label==='Limestone arch'){
    for(const sign of [-1,1]){
      stone('Plinth',sign*4,.4,0,[2,.8,2],'Slate','#635765');
      stone('Pillar',sign*4,3.2,0,[1.4,4.8,1.4]);
      stone('Capital',sign*4,5.9,0,[2,.6,2]);
    }
    for(let i=0;i<11;i++){
      const a=i*Math.PI/10;
      stone('Voussoir',Math.cos(a)*4,6.6+Math.sin(a)*3.2,0,[1.28,.88,1.6],'Limestone',i%2?'#c5b7ab':'#dac6b2','Block',0,a-Math.PI/2);
    }
  } else if(label==='Stone column'){
    stone('Base',0,.4,0,[2.9,.8,2.9],'Slate','#635765');
    stone('Column',0,4,0,[6.4,1.65,1.65],'Marble','#c5b7ab','Cylinder',0,Math.PI/2);
    stone('Capital',0,7.45,0,[2.6,.5,2.6]);
  } else if(label==='Pitched roof'){
    for(const sign of [-1,1]){
      stone('Slate slope',sign*3.25,2.3,0,[8,.45,12],'Slate','#494a56','Block',0,-sign*.59);
      stone('Cornice',sign*6.6,.48,0,[.42,.55,12.5],'Metal','#a08559');
    }
    stone('Ridge',0,4.6,0,[.48,.5,12.5],'Metal','#a08559');
  } else if(label==='Garden steps'){
    for(let i=0;i<8;i++)stone('Tread '+(i+1),0,(i+1)*.26,i*1.35,[8,(i+1)*.52,1.38],'Limestone');
  } else if(label==='Low stone wall'||label==='Castle parapet'){
    const tall=label==='Castle parapet';
    stone('Wall',0,tall?3:1.4,0,[16,tall?6:2.8,1.7],'Brick','#a59590');
    stone('Stone coping',0,tall?6.2:2.96,0,[16.4,.42,2.06]);
    if(tall)for(let i=-3;i<=3;i++)stone('Merlon',i*2.35,7.05,0,[1.25,1.4,1.9]);
  } else if(label==='Timber fence'){
    for(let i=-2;i<=2;i++)stone('Post',i*3,1.72,0,[.45,3.44,.45],'Wood','#704c49');
    for(const h of [1,2.45])stone('Rail',0,h,0,[12,.34,.32],'Wood','#866558');
  } else if(label==='Garden path'||label==='Landing floor'){
    stone('Walking surface',0,.19,0,label==='Garden path'?[7,.38,16]:[16,.38,16],'Cobblestone','#a89791');
    if(label==='Garden path')for(const x of [-3.45,3.45])stone('Kerb',x,.23,0,[.4,.46,16],'Marble');
  } else if(label==='Laurel tree'){
    stone('Trunk',0,3.5,0,[7,.8,.8],'Wood','#775846','Cylinder',0,Math.PI/2);
    for(let i=0;i<7;i++){
      const a=i*Math.PI*2/7;
      stone('Leaf spray',Math.sin(a)*2.2,7+i%3,Math.cos(a)*2.2,[5,4.7,4.5],'LeafyGrass',i%2?'#637f59':'#496448','Wedge',a);
    }
  } else {
    stone('Planter',0,.67,0,[1.35,2.4,2.4],'Marble','#c5b7ab','Cylinder',0,Math.PI/2);
    for(let i=0;i<6;i++){
      const a=i*Math.PI/3,x=Math.sin(a)*.64,z=Math.cos(a)*.64;
      stone('Rose foliage',x,1.72,z,[1.05,1.03,1.05],'Grass','#47684e','Wedge',a);
      stone('Burgundy rose',x,2.2+(i%2)*.25,z,[.32,.52,.52],'Fabric','#924662','Cylinder',0,Math.PI/2);
    }
  }
  return nodes;
}
const named=(properties:Element,kind:string,key:string)=>{
  const element=Array.from(properties.children).find(n=>n.getAttribute('name')===key);
  if(element)assert(element.tagName===kind,'Invalid '+key+' property.');
  return element;
};
const text=(el:Element|undefined, fallback:string)=>el?.textContent?.trim()??fallback;
const field=(el:Element,key:string)=>Number(text(Array.from(el.children).find(n=>n.tagName===key),'NaN'));
export function readNativeModel(raw:string, snapshot:Snapshot):WorldNode[] {
  assert(raw.length<2_000_000 && !/<!DOCTYPE|<!ENTITY/i.test(raw),'XML is too large or uses unapproved declarations.');
  const xml=new DOMParser().parseFromString(raw,'application/xml');
  assert(!xml.querySelector('parsererror')&&xml.documentElement.tagName==='roblox','Choose a Roblox XML model (.rbxmx).');
  const imported:WorldNode[]=[];
  const walk=(item:Element,parent:string,depth:number)=>{
    assert(depth<24&&imported.length<600,'Model exceeds 600 objects or 24 levels.');
    const className=item.getAttribute('class');
    const types:Record<string,Shape>={Part:'Block',WedgePart:'Wedge',CornerWedgePart:'CornerWedge'};
    assert(className&&(className==='Model'||className==='Folder'||Object.hasOwn(types,className)),'Unsupported Roblox instance: '+className+'. Import native Parts or Models only.');
    const properties=Array.from(item.children).find(n=>n.tagName==='Properties');
    assert(properties,'Model instance is missing Properties.');
    const safe=new Set(['Name','CFrame','size','Size','Color','Color3uint8','Material','shape','Shape','Transparency','Reflectance','Anchored','CanCollide','CastShadow',
      'TopSurface','BottomSurface','LeftSurface','RightSurface','FrontSurface','BackSurface','PivotOffset','WorldPivotData','NeedsPivotMigration',
      'CanTouch','CanQuery','SourceAssetId','HistoryId','UniqueId','Archivable','Capabilities','DefinesCapabilities','CollisionGroup','CollisionGroupId',
      'Massless','Locked','RootPriority','CustomPhysicalProperties','MaterialVariant','Tags','AttributesSerialize','PrimaryPart','ModelStreamingMode',
      'LevelOfDetail','ScaleFactor','LODData','PropertyGroup','Archivable','BackParamA','BackParamB','BottomParamA','BottomParamB','FrontParamA','FrontParamB',
      'LeftParamA','LeftParamB','RightParamA','RightParamB','TopParamA','TopParamB','BackSurfaceInput','BottomSurfaceInput','FrontSurfaceInput',
      'LeftSurfaceInput','RightSurfaceInput','TopSurfaceInput','Elasticity','Friction','Velocity','RotVelocity','FormFactor','formFactor','BrickColor']);
    for(const property of properties.children){
      const key=property.getAttribute('name')??'';
      assert(safe.has(key),'Unsupported model property: '+key);
      if(['MaterialVariant','Tags','AttributesSerialize','CustomPhysicalProperties'].includes(key)){
        assert(!property.textContent?.trim()||property.textContent.trim()==='false','Import requires conversion of '+key+' in the source model.');
      }
    }
    const label=text(named(properties,'string','Name'),className);
    const children=Array.from(item.children).filter(n=>n.tagName==='Item');
    if(className==='Model'||className==='Folder'){
      const id='e-'+crypto.randomUUID();
      imported.push({id,parent,kind:'group',name:label,editable:true});
      for(const child of children)walk(child,id,depth+1);
      return;
    }
    assert(!children.length,'Part descendants such as scripts, decals and lights require a different import workflow.');
    const pose=named(properties,'CoordinateFrame','CFrame');
    const size=named(properties,'Vector3','size')??named(properties,'Vector3','Size');
    const color=named(properties,'Color3','Color');
    const packed=named(properties,'Color3uint8','Color3uint8');
    const token=Number(text(named(properties,'token','shape')??named(properties,'token','Shape'),'1'));
    const shape=className==='Part'?shapes[[1,0,2,3,4][token]]:types[className];
    const materialToken=Number(text(named(properties,'token','Material'),'256'));
    const materialMap:Record<number,typeof materials[number]>={256:'Plastic',272:'SmoothPlastic',288:'Neon',512:'Wood',528:'WoodPlanks',
      784:'Marble',788:'Basalt',800:'Slate',804:'CrackedLava',816:'Concrete',820:'Limestone',832:'Granite',836:'Pavement',848:'Brick',
      864:'Pebble',880:'Cobblestone',896:'Rock',912:'Sandstone',1040:'CorrodedMetal',1056:'DiamondPlate',1072:'Foil',1088:'Metal',
      1280:'Grass',1284:'LeafyGrass',1296:'Sand',1312:'Fabric',1328:'Snow',1344:'Mud',1360:'Ground',1376:'Asphalt',1392:'Salt',
      1536:'Ice',1552:'Glacier',1568:'Glass',1584:'ForceField',2304:'Cardboard',2305:'Carpet',2306:'CeramicTiles',
      2307:'ClayRoofTiles',2308:'RoofShingles',2309:'Leather',2310:'Plaster',2311:'Rubber'};
    const rgb=Number(text(packed,'0'))>>>0;
    assert(shape&&Object.hasOwn(materialMap,materialToken),'Unknown native shape or material token.');
    imported.push(makePart(label,pose?['X','Y','Z'].map(k=>field(pose,k)) as Vec:[0,0,0],shape,{
      parent,size:size?['X','Y','Z'].map(k=>field(size,k)) as Vec:[4,1,2],
      rotation:pose?['R00','R01','R02','R10','R11','R12','R20','R21','R22'].map(k=>field(pose,k)) as typeof identity:[...identity],
      color:color?['R','G','B'].map(k=>field(color,k)) as Vec:packed?[(rgb>>16&255)/255,(rgb>>8&255)/255,(rgb&255)/255]:[.64,.64,.64],
      material:materialMap[materialToken], transparency:Number(text(named(properties,'float','Transparency'),'0')),
      reflectance:Number(text(named(properties,'float','Reflectance'),'0')),
      anchored:text(named(properties,'bool','Anchored'),'true')==='true',
      collide:text(named(properties,'bool','CanCollide'),'true')==='true',
      shadow:text(named(properties,'bool','CastShadow'),'true')==='true',
    }));
  };
  for(const item of Array.from(xml.documentElement.children).filter(n=>n.tagName==='Item'))walk(item,'',0);
  assert(imported.some(n=>n.kind==='part'),'Model contains no supported Parts.');
  validateChanges({...empty(snapshot.base),added:imported},snapshot);
  return imported;
}
