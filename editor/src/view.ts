import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {TransformControls} from 'three/addons/controls/TransformControls.js';
import type {Fields, Lighting, Matrix, Part, Snapshot, Vec} from './world.ts';

export const rotation = (a: Matrix) => new T.Matrix4().set(a[0],a[1],a[2],0,a[3],a[4],a[5],0,a[6],a[7],a[8],0,0,0,0,1);
export function matrix(q: T.Quaternion): Matrix {
  const a=new T.Matrix4().makeRotationFromQuaternion(q).elements;
  return [a[0],a[4],a[8],a[1],a[5],a[9],a[2],a[6],a[10]];
}
function solid(vertices: number[][], faces: number[][]) {
  const values:number[]=[];
  for(const face of faces) for(let i=1;i+1<face.length;i++)
    for(const j of [face[0],face[i],face[i+1]]) values.push(...vertices[j]);
  const geometry=new T.BufferGeometry().setAttribute('position',new T.Float32BufferAttribute(values,3));
  geometry.computeVertexNormals();
  return geometry;
}
const wedge=[[-.5,-.5,-.5],[.5,-.5,-.5],[-.5,-.5,.5],[.5,-.5,.5],[-.5,.5,.5],[.5,.5,.5]];
const cylinder=new T.CylinderGeometry(.5,.5,1,16).rotateZ(Math.PI/2);
const geometries={
  Block:new T.BoxGeometry(), Ball:new T.SphereGeometry(.5,12,8), Cylinder:cylinder,
  Wedge:solid(wedge,[[0,1,3,2],[2,3,5,4],[0,2,4],[1,5,3],[0,4,5,1]]),
  CornerWedge:solid([...wedge.slice(0,4),wedge[4]],[[0,1,3,2],[0,2,4],[2,3,4],[0,4,3,1]]),
};
const finishes: Partial<Record<Part['material'],[number,number]>> = {
  Marble:[.48,.08], Granite:[.88,0], Cobblestone:[.91,0], Wood:[.83,0], Metal:[.48,.75],
  Glass:[.16,.05], Slate:[.78,0], SmoothPlastic:[.58,0], Plastic:[.72,0], Neon:[.5,0],
};
type Quality='Low'|'Medium'|'High';
type Hit = { id?: string; location: Vec };
type Play = { keys:Set<string>; position:T.Vector3; yaw:number; pitch:number; velocity:number; grounded:boolean; third:boolean; paused:boolean };
const ray=new T.Raycaster();
const stageColor = new T.Color(0x89938e);
export class Viewport {
  scene=new T.Scene(); camera=new T.PerspectiveCamera(48,1,.2,7000);
  renderer:T.WebGLRenderer;
  orbit:OrbitControls;
  gizmo:TransformControls;
  grid=new T.GridHelper(800,80,0x937d9f,0x5b4c65);
  private readonly buildings=new T.Group();
  private readonly land=new T.Group();
  private readonly selection=new T.Group();
  private readonly anchor=new T.Object3D();
  private readonly sun=new T.DirectionalLight(0xffdfb7,2.8);
  private readonly sky=new T.HemisphereLight(0xffe8d3,0x655467,2);
  private snapshot?:Snapshot;
  private fogNear=200;
  private fogFar=2500;
  private parts:Part[]=[];
  private picked:string[]=[];
  private quality:Quality='Low';
  private editFrom:Part[]=[];
  private basePosition=new T.Vector3();
  private baseQuaternion=new T.Quaternion();
  private originalCamera?:{position:T.Vector3;target:T.Vector3};
  private playState?:Play;
  private terrainTiles:{ fine:T.Mesh; coarse:T.Mesh; center:T.Vector3 }[]=[];
  private water?:T.Mesh;
  private readonly player=new T.Mesh(new T.CapsuleGeometry(.8,3.5,3,8),new T.MeshLambertMaterial({color:0xddad7e}));
  private last=performance.now();
  private frames=0;private sample=performance.now();
  private lastHit?:{x:number;y:number};
  private visible=true;
  private invalid=true;
  private lastDraw={calls:0,triangles:0};
  onPick:(hit:Hit,extend:boolean)=>void=()=>{};
  onTransform:(fields:Map<string,Partial<Fields>>)=>void=()=>{};
  onMetrics:(fps:string,calls:number,triangles:number)=>void=()=>{};
  onContext:(event:MouseEvent,hit:Hit)=>void=()=>{};
  constructor(readonly element:HTMLElement){
    this.renderer=new T.WebGLRenderer({antialias:false,powerPreference:'low-power'});
    this.renderer.setClearColor(stageColor);
    this.renderer.outputColorSpace=T.SRGBColorSpace;
    this.renderer.toneMapping=T.ACESFilmicToneMapping;
    element.prepend(this.renderer.domElement);
    this.camera.position.set(120,117,908);
    this.orbit=new OrbitControls(this.camera,this.renderer.domElement);
    this.orbit.target.set(46,49,810);this.orbit.maxDistance=4000;this.orbit.maxPolarAngle=Math.PI*.495;
    this.orbit.addEventListener('change',()=>{this.invalid=true;});
    this.gizmo=new TransformControls(this.camera,this.renderer.domElement);
    this.gizmo.setSize(.85);
    this.gizmo.addEventListener('dragging-changed',event=>{
      this.orbit.enabled=!event.value;this.invalid=true;
      if(event.value){
        this.editFrom=this.parts.filter(p=>this.picked.includes(p.id)&&p.editable);
        this.basePosition.copy(this.anchor.position);
        this.baseQuaternion.copy(this.anchor.quaternion);
      } else if(this.editFrom.length){
        this.onTransform(this.transform());this.editFrom=[];
      }
    });
    this.gizmo.addEventListener('objectChange',()=>{
      const result=this.transform();
      for(const part of this.selection.children){
        const update=result.get(part.userData.id);
        if(update?.position) part.position.fromArray(update.position);
        if(update?.rotation) part.quaternion.setFromRotationMatrix(rotation(update.rotation));
        if(update?.size) part.scale.fromArray(update.size);
      }
      this.invalid=true;
    });
    this.gizmo.addEventListener('change',()=>{this.invalid=true;});
    this.grid.position.set(0,47.6,800);this.grid.visible=false;
    this.player.visible=false;
    this.sun.position.set(-90,160,730);this.sun.target.position.set(43,48,813);
    this.sun.shadow.camera.left=-105;this.sun.shadow.camera.right=105;
    this.sun.shadow.camera.top=105;this.sun.shadow.camera.bottom=-105;
    this.sun.shadow.camera.far=500;this.sun.shadow.mapSize.set(1024,1024);
    this.sun.shadow.normalBias=.03;
    this.scene.add(this.buildings,this.land,this.selection,this.sun,this.sun.target,this.sky,this.anchor,this.gizmo.getHelper(),this.grid,this.player);
    const canvas=this.renderer.domElement;
    canvas.setAttribute('aria-label','3D world viewport');canvas.tabIndex=0;
    canvas.addEventListener('pointerdown',event=>{this.lastHit={x:event.clientX,y:event.clientY};});
    canvas.addEventListener('pointerup',event=>{
      if(this.playState||this.gizmo.dragging||event.button!==0||!this.lastHit||Math.hypot(event.clientX-this.lastHit.x,event.clientY-this.lastHit.y)>4) return;
      if(this.gizmo.axis) return;
      this.onPick(this.hit(event),event.shiftKey||event.ctrlKey||event.metaKey);
    });
    canvas.addEventListener('contextmenu',event=>{event.preventDefault();if(!this.playState)this.onContext(event,this.hit(event));});
    canvas.addEventListener('pointermove',event=>{
      const play=this.playState;
      if(play&&!play.paused&&event.buttons&1){play.yaw-=event.movementX*.006;play.pitch=T.MathUtils.clamp(play.pitch-event.movementY*.006,-1.35,1.35);}
    });
    new ResizeObserver(()=>this.resize()).observe(element);
    document.addEventListener('visibilitychange',()=>{this.visible=!document.hidden;this.invalid=true;});
    this.resize();this.frame();
  }
  private resize(){
    const {clientWidth:w,clientHeight:h}=this.element;
    if(!w||!h)return;
    this.renderer.setPixelRatio(this.quality==='Low'?.75:this.quality==='Medium'?1:Math.min(devicePixelRatio,1.5));
    this.renderer.setSize(w,h,false);this.camera.aspect=w/h;this.camera.updateProjectionMatrix();this.invalid=true;
  }
  setQuality(q:Quality){
    this.quality=q;this.sun.castShadow=q!=='Low';this.renderer.shadowMap.enabled=q!=='Low';
    this.renderer.shadowMap.type=T.PCFShadowMap;this.sun.shadow.mapSize.setScalar(q==='High'?1024:512);
    this.sun.shadow.map?.dispose();this.sun.shadow.map=null;
    this.setParts(this.parts,this.picked);
    this.resize();
  }
  setMode(mode:'translate'|'rotate'|'scale'|'select'){if(mode==='select')this.gizmo.enabled=false;else{this.gizmo.enabled=true;this.gizmo.setMode(mode);}this.attach();}
  setLocal(local:boolean){this.gizmo.setSpace(local?'local':'world');}
  setGrid(show:boolean){this.grid.visible=show;this.invalid=true;}
  setSnap(snap:boolean){this.gizmo.setTranslationSnap(snap?1:null);this.gizmo.setRotationSnap(snap?Math.PI/12:null);this.gizmo.setScaleSnap(snap?.25:null);}
  private dispose(group:T.Group,geometry=false){
    for(const child of [...group.children]){
      group.remove(child);
      if(child instanceof T.Mesh){if(geometry)child.geometry.dispose();for(const mat of [child.material].flat())mat.dispose();}
      if(child instanceof T.InstancedMesh)child.dispose();
    }
  }
  open(snapshot:Snapshot){
    this.snapshot=snapshot;this.dispose(this.land,true);
    const {origin,step,side,heights,materials}=snapshot.terrain;
    this.terrainTiles=[];
    const palette=[new T.Color(0x758262),new T.Color(0x9c8771),new T.Color(0x77707d)];
    const tileSize=32;
    const tile=(x0:number,z0:number,stride:number)=>{
      const positions:number[]=[], colors:number[]=[], indices:number[]=[];
      const x1=Math.min(x0+tileSize,side-1), z1=Math.min(z0+tileSize,side-1);
      const width=Math.ceil((x1-x0)/stride)+1;
      for(let z=z0,j=0;z<=z1;z=Math.min(z+stride,z1),j++){
        for(let x=x0,i=0;x<=x1;x=Math.min(x+stride,x1),i++){
          const offset=z*side+x,index=j*width+i;
          positions.push(origin+x*step,heights[offset],origin+z*step);
          const c=palette[materials[offset]].clone().multiplyScalar(.97+Math.sin(x*1.3+z*.64)*.035);
          colors.push(c.r,c.g,c.b);
          if(x<x1&&z<z1)indices.push(index,index+width,index+1,index+1,index+width,index+width+1);
          if(x===x1)break;
        }
        if(z===z1)break;
      }
      const geom=new T.BufferGeometry().setAttribute('position',new T.Float32BufferAttribute(positions,3))
        .setAttribute('color',new T.Float32BufferAttribute(colors,3));
      geom.setIndex(indices);geom.computeVertexNormals();
      const mesh=new T.Mesh(geom,new T.MeshLambertMaterial({vertexColors:true}));
      mesh.receiveShadow=true;
      return mesh;
    };
    for(let z=0;z<side-1;z+=tileSize)for(let x=0;x<side-1;x+=tileSize){
      const fine=tile(x,z,1),coarse=tile(x,z,2);
      coarse.visible=false;this.land.add(fine,coarse);
      this.terrainTiles.push({fine,coarse,center:new T.Vector3(origin+(x+tileSize/2)*step,50,origin+(z+tileSize/2)*step)});
    }
    this.water=new T.Mesh(new T.PlaneGeometry(8180,8180),new T.MeshLambertMaterial({color:0x4b6974}));
    this.water.rotation.x=-Math.PI/2;this.land.add(this.water);
    this.focus([47,49,816],[75,63,91]);this.invalid=true;
  }
  setParts(parts:Part[],picked:string[]){
    this.parts=parts;this.picked=picked;
    this.dispose(this.buildings);this.dispose(this.selection);
    const batches=new Map<string,Part[]>();
    const pickedSet=new Set(picked.slice(0,160));
    for(const p of parts){
      if(p.transparency>=1)continue;
      if(pickedSet.has(p.id)){
        const individual=new T.Mesh(geometries[p.shape],this.material(p,true));
        individual.userData={id:p.id};individual.position.fromArray(p.position);
        individual.quaternion.setFromRotationMatrix(rotation(p.rotation));individual.scale.fromArray(p.size);
        this.selection.add(individual);continue;
      }
      const key=[p.shape,p.material,p.transparency,p.reflectance,p.shadow,Math.floor(p.position[0]/380),Math.floor(p.position[2]/380)].join('/');
      const bucket=batches.get(key);
      if(bucket)bucket.push(p);else batches.set(key,[p]);
    }
    const temp=new T.Object3D();
    for(const bucket of batches.values()){
      const first=bucket[0], mesh=new T.InstancedMesh(geometries[first.shape],this.material(first),bucket.length);
      mesh.userData={ids:bucket.map(p=>p.id)};mesh.castShadow=first.shadow;mesh.receiveShadow=true;
      bucket.forEach((p,i)=>{
        temp.position.fromArray(p.position);temp.quaternion.setFromRotationMatrix(rotation(p.rotation));temp.scale.fromArray(p.size);temp.updateMatrix();
        mesh.setMatrixAt(i,temp.matrix);mesh.setColorAt(i,new T.Color().setRGB(...p.color,T.SRGBColorSpace));
      });
      this.buildings.add(mesh);
    }
    this.attach();this.invalid=true;
  }
  private material(part:Part,selected=false){
    const [roughness,metalness]=finishes[part.material]??[.8,0];
    const properties={color:selected?new T.Color().setRGB(...part.color,T.SRGBColorSpace):0xffffff,side:T.DoubleSide,transparent:part.transparency>0,opacity:1-part.transparency};
    const m=this.quality==='Low'?new T.MeshLambertMaterial(properties):new T.MeshStandardMaterial({...properties,roughness,metalness:Math.max(metalness,part.reflectance)});
    if(part.material==='Neon'||selected){m.emissive.set(selected?0xe7a6ed:0xc9997f);m.emissiveIntensity=selected?.23:.42;}
    return m;
  }
  private attach(){
    const picked=this.parts.filter(p=>this.picked.includes(p.id)&&p.editable);
    if(!picked.length||!this.gizmo.enabled||this.playState){this.gizmo.detach();this.invalid=true;return;}
    this.anchor.position.set(0,0,0);
    for(const p of picked)this.anchor.position.add(new T.Vector3(...p.position));
    this.anchor.position.divideScalar(picked.length);this.anchor.scale.setScalar(1);
    this.anchor.quaternion.setFromRotationMatrix(rotation(picked.length===1?picked[0].rotation:[1,0,0,0,1,0,0,0,1]));
    this.gizmo.attach(this.anchor);this.invalid=true;
  }
  private transform(){
    const fields=new Map<string,Partial<Fields>>();
    const change=this.anchor.quaternion.clone().multiply(this.baseQuaternion.clone().invert());
    const mode=this.gizmo.getMode();
    for(const item of this.editFrom){
      const v=new T.Vector3(...item.position).sub(this.basePosition);
      if(mode==='rotate')v.applyQuaternion(change);
      if(mode==='scale')v.applyQuaternion(this.baseQuaternion.clone().invert()).multiply(this.anchor.scale).applyQuaternion(this.baseQuaternion);
      const pos=v.add(this.anchor.position).toArray();
      if(mode==='translate') fields.set(item.id,{position:pos});
      else if(mode==='rotate') fields.set(item.id,{position:pos,rotation:matrix(change.clone().multiply(new T.Quaternion().setFromRotationMatrix(rotation(item.rotation))))});
      else fields.set(item.id,{position:pos,size:item.size.map((n,i)=>Math.max(.05,Math.min(2048,n*Math.abs(this.anchor.scale.getComponent(i))))) as Vec});
    }
    return fields;
  }
  hit(event:MouseEvent):Hit {
    const box=this.renderer.domElement.getBoundingClientRect();
    ray.setFromCamera(new T.Vector2((event.clientX-box.left)/box.width*2-1,-(event.clientY-box.top)/box.height*2+1),this.camera);
    const hits=ray.intersectObjects([...this.buildings.children,...this.selection.children,...this.land.children.filter(mesh=>mesh.visible)]);
    const first=hits[0];
    const p=first?.point ?? ray.ray.intersectPlane(new T.Plane(new T.Vector3(0,1,0),-48),new T.Vector3()) ?? this.orbit.target;
    return {id:first?.instanceId!==undefined?first.object.userData.ids[first.instanceId]:first?.object.userData.id,location:p.toArray()};
  }
  light(config:Lighting){
    const shift=(config.time-12)*Math.PI/12, daylight=Math.max(.04,Math.cos(shift));
    const tint=new T.Color().setRGB(...config.tint,T.SRGBColorSpace);
    this.sun.position.set(47-Math.sin(shift)*200,48+daylight*170,728);
    this.sun.color.set(daylight>.25?0xffdeb7:0xaab4f5).lerp(tint,.35);
    this.sun.intensity=config.brightness*(.3+daylight*.8);
    this.sky.color.setRGB(...config.outdoor,T.SRGBColorSpace).lerp(tint,.25);
    this.sky.groundColor.setRGB(...config.ambient,T.SRGBColorSpace);
    this.sky.intensity=1.9;
    const bg=new T.Color(daylight>.2?0x94a0ae:0x414562).lerp(tint,.12);
    this.scene.background=bg;
    this.fogNear=Math.max(35,220-config.haze*11);
    this.fogFar=Math.max(520,2950-config.density*1800);
    this.scene.fog=new T.Fog(bg,this.fogNear,this.fogFar);
    this.renderer.toneMappingExposure=1.17*2**config.exposure;
    this.renderer.domElement.style.filter=`contrast(${1+config.contrast*.8}) saturate(${1+config.saturation*.9})`;
    this.invalid=true;
  }
  focus(location:Vec,offset:Vec=[35,27,38]){
    this.orbit.target.fromArray(location);this.camera.position.fromArray(location).add(new T.Vector3(...offset));this.orbit.update();this.invalid=true;
  }
  heightAt(x:number,z:number){
    const terrain=this.snapshot?.terrain;
    let result=0;
    if(terrain){
      const a=(x-terrain.origin)/terrain.step,b=(z-terrain.origin)/terrain.step;
      const i=Math.floor(a),j=Math.floor(b);
      if(i>=0&&j>=0&&i+1<terrain.side&&j+1<terrain.side){
        const p=j*terrain.side+i;
        result=T.MathUtils.lerp(T.MathUtils.lerp(terrain.heights[p],terrain.heights[p+1],a-i),T.MathUtils.lerp(terrain.heights[p+terrain.side],terrain.heights[p+terrain.side+1],a-i),b-j);
      }
    }
    return result;
  }
  startPlay(){
    this.originalCamera={position:this.camera.position.clone(),target:this.orbit.target.clone()};
    this.playState={keys:new Set(),position:new T.Vector3(-48,50,800),yaw:-Math.PI/2,pitch:0,velocity:0,grounded:false,third:false,paused:false};
    this.orbit.enabled=false;this.gizmo.detach();this.invalid=true;
  }
  stopPlay(){
    this.playState=undefined;this.player.visible=false;this.orbit.enabled=true;
    if(this.originalCamera){this.camera.position.copy(this.originalCamera.position);this.orbit.target.copy(this.originalCamera.target);this.orbit.update();}
    this.attach();
  }
  playCommand(command:'camera'|'pause'|'reset'){
    const play=this.playState;if(!play)return;
    if(command==='camera'){play.third=!play.third;this.player.visible=play.third;}
    if(command==='pause'){play.paused=!play.paused;play.keys.clear();}
    if(command==='reset'){play.position.set(-48,50,800);play.velocity=0;}
  }
  key(code:string,pressed:boolean){if(!this.playState)return false;if(pressed)this.playState.keys.add(code);else this.playState.keys.delete(code);return true;}
  private walk(dt:number){
    const play=this.playState;if(!play||play.paused)return;
    const f=(play.keys.has('KeyW')||play.keys.has('ArrowUp')?1:0)-(play.keys.has('KeyS')||play.keys.has('ArrowDown')?1:0);
    const s=(play.keys.has('KeyD')||play.keys.has('ArrowRight')?1:0)-(play.keys.has('KeyA')||play.keys.has('ArrowLeft')?1:0);
    const vector=new T.Vector3(-Math.sin(play.yaw),0,-Math.cos(play.yaw));
    const side=new T.Vector3(Math.cos(play.yaw),0,-Math.sin(play.yaw));
    const delta=vector.clone().multiplyScalar(f).addScaledVector(side,s).normalize().multiplyScalar(dt*16);
    const foot=play.position.y;
    const position=play.position.clone().add(delta);
    let ground=this.heightAt(position.x,position.z),blocked=false;
    for(const p of this.parts){
      if(!p.collide||!p.anchored||Math.abs(p.position[0]-position.x)>p.size[0]+p.size[2]+1||Math.abs(p.position[2]-position.z)>p.size[0]+p.size[2]+1)continue;
      const transform=rotation(p.rotation).setPosition(...p.position);
      const local=position.clone().applyMatrix4(transform.invert());
      if(Math.abs(local.x)>=p.size[0]/2+.65||Math.abs(local.z)>=p.size[2]/2+.65)continue;
      const deck=p.position[1]+p.size[1]/2;
      if(deck<=foot+1.35)ground=Math.max(ground,deck);
      else if(p.position[1]-p.size[1]/2<foot+4.6)blocked=true;
    }
    if(!blocked&&ground<=foot+2.5){play.position.x=position.x;play.position.z=position.z;}
    else ground=Math.min(ground,foot);
    if(play.grounded&&play.keys.has('Space')){play.velocity=22;play.grounded=false;play.keys.delete('Space');}
    play.velocity-=56*dt;play.position.y+=play.velocity*dt;
    if(play.position.y<=ground){play.position.y=ground;play.grounded=true;play.velocity=0;}
    else play.grounded=false;
    const eye=play.position.clone().add(new T.Vector3(0,4.6,0));
    vector.y=Math.tan(play.pitch);
    this.camera.position.copy(eye);
    if(play.third)this.camera.position.addScaledVector(vector,-13).add(new T.Vector3(0,4,0));
    this.camera.lookAt(eye.clone().addScaledVector(vector,6));
    this.player.position.copy(play.position).y+=2.55;
    this.invalid=true;
  }
  private frame(){
    requestAnimationFrame(()=>this.frame());
    const now=performance.now(),dt=Math.min((now-this.last)/1000,.045);this.last=now;
    if(!this.visible)return;
    this.walk(dt);
    if(this.invalid){
      if(this.scene.fog instanceof T.Fog){
        const overhead=this.playState?0:Math.max(0,this.camera.position.distanceTo(this.orbit.target)-230);
        this.scene.fog.near=this.fogNear+overhead*1.16;
        this.scene.fog.far=this.fogFar+overhead*1.52;
      }
      for(const {fine,coarse,center} of this.terrainTiles){
        const limit=this.quality==='Low'?630:this.quality==='Medium'?1000:1350;
        fine.visible=this.camera.position.distanceToSquared(center)<limit**2;
        coarse.visible=!fine.visible;
      }
      this.renderer.render(this.scene,this.camera);this.lastDraw={...this.renderer.info.render};this.invalid=false;this.frames++;
    }
    if(now-this.sample>900){this.onMetrics(this.frames?String(Math.round(this.frames*1000/(now-this.sample))):'idle',this.lastDraw.calls,this.lastDraw.triangles);this.sample=now;this.frames=0;}
  }
}
