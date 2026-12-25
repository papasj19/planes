import AsyncStorage from '@react-native-async-storage/async-storage';
import {File,Paths} from 'expo-file-system';
import {ImageManipulator,SaveFormat} from 'expo-image-manipulator';
import * as SecureStore from 'expo-secure-store';
import React,{createContext,useContext,useEffect,useRef,useState} from 'react';
import {Alert,Platform} from 'react-native';
import {Plane,SAMPLES} from './data';
import {MODELS} from './ai';

const web=Platform.OS==='web',KEY='planes.v1';
interface Store{ready:boolean;own:Plane[];list:Plane[];isSample:boolean;save:(p:Plane)=>Promise<boolean>;remove:(p:Plane)=>Promise<void>;apiKey:string;setApiKey:(k:string)=>Promise<void>;model:string;setModel:(m:string)=>void}
const Ctx=createContext<Store>(null as any);
export const useStore=()=>useContext(Ctx);

export function StoreProvider({children}:{children:React.ReactNode}){
  const [own,setOwn]=useState<Plane[]>([]),[ready,setReady]=useState(false),[apiKey,setKey]=useState(''),[model,setM]=useState(MODELS[0].id);
  const now=useRef<Plane[]>([]),safe=useRef(false);
  useEffect(()=>{(async()=>{
    try{const s=await AsyncStorage.getItem(KEY);now.current=s?JSON.parse(s):[];setOwn(now.current);safe.current=true}
    catch{Alert.alert('Your collection could not be opened','Close the app fully and open it again. Nothing new will be saved until it opens.')}
    try{const m=await AsyncStorage.getItem('model');if(m&&MODELS.some(x=>x.id===m))setM(m);if(!web)setKey(await SecureStore.getItemAsync('anthropic-key')||'')}catch{}
    setReady(true);
  })()},[]);
  const write=async(next:Plane[])=>{
    if(!safe.current)return false;const before=now.current;now.current=next;setOwn(next);
    try{await AsyncStorage.setItem(KEY,JSON.stringify(next));return true}catch{now.current=before;setOwn(before);return false}
  };
  const v:Store={ready,own,isSample:ready&&!own.length,list:own.length||!ready?own:SAMPLES,apiKey,model,
    save:p=>write(now.current.some(o=>o.id===p.id)?now.current.map(o=>o.id===p.id?p:o):[...now.current,p]),
    remove:async p=>{if(await write(now.current.filter(o=>o.id!==p.id))&&p.photo&&!web)try{new File(Paths.document,p.photo).delete()}catch{}},
    setApiKey:async k=>{if(!web){if(k)await SecureStore.setItemAsync('anthropic-key',k);else await SecureStore.deleteItemAsync('anthropic-key')}setKey(k)},
    setModel:m=>{setM(m);AsyncStorage.setItem('model',m).catch(()=>{})}};
  return <Ctx.Provider value={v}>{children}</Ctx.Provider>;
}

// iOS can move the app's folder between updates, so only the file name is stored.
export const photoUri=(p:{photo?:string})=>!p.photo?'':web?p.photo:new File(Paths.document,p.photo).uri;
export async function shrink(uri:string,w?:number,h?:number){
  const c=ImageManipulator.manipulate(uri);
  if(!w||!h||Math.max(w,h)>1400)c.resize(w&&h&&h>w?{height:1400}:{width:1400});
  const out=await(await c.renderAsync()).saveAsync({compress:.82,format:SaveFormat.JPEG,base64:true});
  return{uri:out.uri,base64:(out.base64||'').replace(/^data:[^,]*,/,'')};
}
export async function keepPhoto(uri:string,id:string){
  if(web)return uri;
  const name=`plane-${id}.jpg`;await new File(uri).copy(new File(Paths.document,name));return name;
}
