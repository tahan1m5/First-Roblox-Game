import type {Changes,Snapshot} from './world.ts';

type Saved={base:string; time:number; changes:Changes};
function database(){
  return new Promise<IDBDatabase>((resolve,reject)=>{
    const request=indexedDB.open('darling-world-editor',1);
    request.onupgradeneeded=()=>request.result.createObjectStore('documents');
    request.onsuccess=()=>resolve(request.result);request.onerror=()=>reject(request.error);
  });
}
async function run<T>(mode:IDBTransactionMode, action:(store:IDBObjectStore)=>IDBRequest<T>):Promise<T>{
  const db=await database();
  try{
    return await new Promise<T>((resolve,reject)=>{
      const tx=db.transaction('documents',mode);const request=action(tx.objectStore('documents'));
      tx.oncomplete=()=>resolve(request.result);tx.onerror=()=>reject(tx.error);tx.onabort=()=>reject(tx.error);
    });
  }finally{db.close();}
}
const get=<T>(key:string)=>run<T|undefined>('readonly',store=>store.get(key));
const put=(key:string,value:unknown)=>run('readwrite',store=>store.put(value,key));
export const historyFor=(base:string)=>get<Saved[]>('history:'+base);
export async function save(snapshot:Snapshot,changes:Changes,recordVersion=false){
  await put('current', {snapshot,changes});
  if(recordVersion){
    const versions=await historyFor(snapshot.base)??[];
    if(JSON.stringify(versions[0]?.changes)!==JSON.stringify(changes))
      await put('history:'+snapshot.base,[{base:snapshot.base,time:Date.now(),changes},...versions].slice(0,12));
  }
}
export const recover=()=>get<{snapshot:Snapshot;changes:Changes}>('current');
