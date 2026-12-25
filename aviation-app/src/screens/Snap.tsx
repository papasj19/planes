import * as Haptics from 'expo-haptics';
import * as ImagePicker from 'expo-image-picker';
import React,{useEffect,useRef,useState} from 'react';
import {ActivityIndicator,Pressable,ScrollView,View} from 'react-native';
import {Found,clean,identify,lookup,offlineLookup} from '../ai';
import {Candidate,Plane,SAMPLES,SETS} from '../data';
import {DateField} from '../DateField';
import {Sky,Spot,fetchSky} from '../nearby';
import {findPlace,placeName,whereAmI} from '../place';
import {keepPhoto,photoUri,shrink,useStore} from '../store';
import {Btn,FactGrid,Field,H,Pic,T,today,useTheme} from '../ui';
type Step='pick'|'scan'|'confirm'|'done';
const buzz=()=>Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success).catch(()=>{});
export function Snap({edit,clearEdit,toPlanes,toSettings}:{edit:Plane|null;clearEdit:()=>void;toPlanes:()=>void;toSettings:()=>void}){
  const {own,save,apiKey,model}=useStore(),t=useTheme();
  const [step,setStep]=useState<Step>('pick'),[uri,setUri]=useState(''),[cands,setCands]=useState<Candidate[]>([]),[sel,setSel]=useState(0),[msg,setMsg]=useState(''),[name,setName]=useState(''),[place,setPlace]=useState(''),[date,setDate]=useState(today()),[found,setFound]=useState<Found|null>(null),[demo,setDemo]=useState<Plane|null>(null),[done,setDone]=useState<Plane|null>(null),[busy,setBusy]=useState('');
  const spot=useRef<{name:string;at:Spot}|null>(null),b64=useRef(''),run=useRef(0),ctl=useRef<AbortController|null>(null),typed=useRef(false),target=useRef<Plane|null>(null),scroll=useRef<{scrollTo:(o:{y:number;animated:boolean})=>void}|null>(null);
  useEffect(()=>{scroll.current?.scrollTo({y:0,animated:false})},[step]);
  const reset=()=>{run.current++;ctl.current?.abort();spot.current=null;b64.current='';typed.current=false;target.current=null;setStep('pick');setUri('');setCands([]);setSel(0);setMsg('');setName('');setPlace('');setDate(today());setFound(null);setDemo(null);setDone(null);setBusy('')};
  useEffect(()=>()=>{run.current++;ctl.current?.abort()},[]);
  useEffect(()=>{if(edit){reset();target.current=edit;typed.current=true;setPlace(edit.place);setDate(edit.date);begin(photoUri(edit));clearEdit()}},[edit]);

  async function setWhere(at:Spot,me:number){const n=await placeName(at);if(me===run.current&&n&&!typed.current){spot.current={name:n,at};setPlace(n)}}
  async function begin(src:string,w?:number,h?:number,live=false,at?:Spot){
    const me=++run.current;setStep('scan');setMsg('');setUri(src);
    let sky:Sky[]=[];
    try{const s=await shrink(src,w,h);if(me!==run.current)return;setUri(s.uri);b64.current=s.base64}catch{if(me===run.current){setStep('pick');setUri('');setMsg('That photo could not be opened. Try another one.')}return}
    if(at)setWhere(at,me);
    else if(live){const here=await whereAmI();if(me!==run.current)return;if(here){setWhere(here,me);const c=new AbortController(),k=setTimeout(()=>c.abort(),4000);sky=await fetchSky(here,8,c.signal).catch(()=>[]);clearTimeout(k);if(me!==run.current)return}}
    await scan(me,sky);
  }
  async function scan(me:number,sky:Sky[]){
    if(!apiKey){setMsg('Automatic identification needs an API key, which you can add in Settings. Until then, type the model or save the photo for later.');setStep('confirm');return}
    setStep('scan');const c=ctl.current=new AbortController(),k=setTimeout(()=>c.abort(),90000);
    try{const f=await identify(apiKey,model,b64.current,sky,c.signal);if(me!==run.current)return;setFound(f);setCands(f.candidates);setSel(0);setMsg(f.candidates.length?'':'No aircraft found in this photo. Try another one, or type the model.')}
    catch(e:any){if(me!==run.current)return;setMsg(c.signal.aborted?'That took too long. Try again, or save the photo for later.':e.message)}finally{clearTimeout(k)}
    setStep('confirm');
  }
  async function camera(){
    const p=await ImagePicker.requestCameraPermissionsAsync();
    if(!p.granted){setMsg('Wingbook needs the camera. Allow it in your iPhone’s Settings, or choose a photo instead.');return}
    try{const r=await ImagePicker.launchCameraAsync({quality:1});if(!r.canceled){const a=r.assets[0];begin(a.uri,a.width,a.height,true)}}catch{setMsg('The camera could not be opened. Choose a photo instead.')}
  }
  async function library(){
    try{const r=await ImagePicker.launchImageLibraryAsync({mediaTypes:['images'],quality:1,exif:true});if(r.canceled)return;
      const a=r.assets[0],x:any=a.exif||{},d=/^(\d{4}):(\d\d):(\d\d)/.exec(String(x.DateTimeOriginal||''));if(d)setDate(`${d[1]}-${d[2]}-${d[3]}`);
      const la=Number(x.GPSLatitude),lo=Number(x.GPSLongitude),ok=x.GPSLatitude!=null&&Number.isFinite(la)&&Number.isFinite(lo);
      begin(a.uri,a.width,a.height,false,ok?{lat:Math.abs(la)*(x.GPSLatitudeRef==='S'||la<0?-1:1),lon:Math.abs(lo)*(x.GPSLongitudeRef==='W'||lo<0?-1:1)}:undefined)
    }catch{setMsg('Your photos could not be opened. Try again.')}
  }
  function practise(){const left=SAMPLES.filter(s=>!own.some(o=>o.model===s.model)),pool=left.length?left:SAMPLES,s=pool[Math.floor(Math.random()*pool.length)];reset();setDemo(s);setPlace(s.place);setCands([{...clean(s),confidence:'high',tell:'Practice plane, no AI used.'}]);setStep('confirm')}
  async function find(){
    const n=name.trim();if(!n)return;const me=run.current;setMsg('');
    if(!apiKey){setCands([offlineLookup(n)]);setSel(0);return}
    setBusy('look');const c=ctl.current=new AbortController();
    try{const r=await lookup(apiKey,model,n,c.signal);if(me!==run.current)return;if(r){setCands([r,...cands.filter(c=>c.confidence!=='you')]);setSel(0)}else setMsg(`No aircraft called “${n}” was found. Check the spelling.`)}catch(e:any){if(me===run.current)setMsg(e.message)}
    if(me===run.current)setBusy('');
  }
  async function add(todo:boolean){
    if(busy)return;setBusy('save');const old=target.current,id=old?.id||Date.now().toString(36)+Math.random().toString(36).slice(2,6);
    const {confidence,tell,...facts}=todo?clean({model:'Mystery plane'}):cands[sel];
    const at=spot.current?.name===place?spot.current.at:old&&old.place===place&&old.lat!=null?{lat:old.lat,lon:old.lon!}:await findPlace(place);
    let photo=old?.photo;try{if(uri&&!photo)photo=await keepPhoto(uri,id)}catch{setMsg('There was no room to store the photo.');setBusy('');return}
    const rec:Plane={...facts,id,place:place.trim(),lat:at?.lat??null,lon:at?.lon??null,date,at:old?.at||Date.now(),photo,note:old?.note||'',reg:found?.reg||'',operator:found?.operator||'',todo};
    if(await save(rec)){setDone(rec);setStep('done');setMsg('');buzz()}else setMsg('It could not be saved. Try again.');setBusy('');
  }
  const pick=cands[sel],dup=pick&&own.some(o=>o.model===pick.model&&o.id!==target.current?.id),set=done&&SETS.find(s=>s[1].some(f=>f[0]===done.family));
  return <ScrollView ref={r=>{scroll.current=r}} keyboardShouldPersistTaps="handled" automaticallyAdjustKeyboardInsets contentContainerStyle={{padding:16,gap:16}}>
    <View style={{borderRadius:18,overflow:'hidden'}}>{step==='done'&&done?<Pic p={done}/>:<Pic uri={uri} p={demo||{kind:'jumbo'}} tag={false}/>}</View>
    {msg?<T accessibilityRole="alert">{msg}</T>:null}
    {step==='pick'?<><Btn go title="Take a photo" onPress={camera}/><Btn title="Choose a photo" onPress={library}/><Btn title="Practise with a drawn plane" onPress={practise}/>
      {apiKey?<T small soft>Your photo is sent to Anthropic’s Claude to identify the plane, along with planes broadcasting nearby. Each photo uses your API credit.</T>:<><T small soft>To identify photos automatically, add an API key.</T><Btn title="Open Settings" onPress={toSettings}/></>}</>:null}
    {step==='scan'?<View style={{alignItems:'center',gap:14}}><ActivityIndicator size="large" color={t.hot}/><H>Working out what it is…</H><Btn title="Cancel" onPress={reset}/></View>:null}
    {step==='confirm'?<>
      {cands.length?<View style={{gap:8}}><H>{cands.length>1?'Which one is it?':'Is this right?'}</H>{cands.map((c,i)=><Pressable key={i} accessibilityRole="radio" accessibilityState={{checked:i===sel}} onPress={()=>setSel(i)} style={{borderWidth:2,borderColor:i===sel?t.hot:t.line,backgroundColor:i===sel?t.panel:undefined,borderRadius:12,padding:13}}><H size={21}>{c.model}</H><T small>{[({high:'Strong match',medium:'Likely match',low:'Possible match'} as any)[c.confidence],c.tell].filter(Boolean).join('. ')}</T></Pressable>)}</View>:null}
      {!demo?<View style={{flexDirection:'row',gap:10,alignItems:'flex-end'}}><View style={{flex:1}}><Field label={cands.length?'Not listed? Type the model':'Type the model'} value={name} onChangeText={setName} placeholder="Boeing 757" autoCorrect={false} returnKeyType="search" onSubmitEditing={find}/></View><Btn title={busy==='look'?'Looking…':'Look up'} disabled={!!busy} onPress={find}/></View>:null}
      <Field label="Where are you?" value={place} onChangeText={v=>{typed.current=true;setPlace(v)}} placeholder="Airport, museum or town"/><DateField value={date} onChange={setDate}/>
      {dup?<T>You already have this type. This adds another sighting.</T>:null}
      {pick?<Btn go title={busy==='save'?'Saving…':'Add to my planes'} disabled={!!busy} onPress={()=>add(false)}/>:null}
      {!pick&&apiKey&&b64.current?<Btn go title="Try again" onPress={()=>scan(++run.current,[])}/>:null}
      {!pick&&uri&&!target.current?<Btn title="Save for later" disabled={!!busy} onPress={()=>add(true)}/>:null}<Btn title="Start over" onPress={reset}/></>:null}
    {step==='done'&&done?<>{done.todo?<><H>Saved for later</H><T>Open it from your planes when you’re ready to identify it.</T></>:<FactGrid p={done}/>}{set?<T><T bold>{set[0]}:</T> {set[1].filter(f=>own.some(o=>o.family===f[0])).length} of {set[1].length} found</T>:null}<Btn go title="Snap another" onPress={reset}/><Btn title="See my planes" onPress={()=>{reset();toPlanes()}}/></>:null}
  </ScrollView>;
}
