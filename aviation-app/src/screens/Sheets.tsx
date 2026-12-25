import React,{useState} from 'react';
import {Alert,Linking,Modal,Platform,Pressable,ScrollView,View} from 'react-native';
import {SafeAreaProvider,SafeAreaView} from 'react-native-safe-area-context';
import {MODELS} from '../ai';
import {Plane} from '../data';
import {DateField} from '../DateField';
import {findPlace} from '../place';
import {useStore} from '../store';
import {Btn,FactGrid,Field,H,Pic,T,niceDate,useTheme} from '../ui';
export function Sheet({title,close,children}:{title:string;close:()=>void;children:React.ReactNode}){
  const t=useTheme();
  return <Modal animationType="slide" presentationStyle="pageSheet" onRequestClose={close}><SafeAreaProvider style={{backgroundColor:t.bg}}><SafeAreaView edges={['bottom','left','right']} style={{flex:1}}>
    <View style={{flexDirection:'row',justifyContent:'space-between',alignItems:'center',paddingLeft:16,paddingRight:8,minHeight:56}}><T bold>{title}</T><Pressable accessibilityRole="button" onPress={close} style={{padding:12}}><T bold>Done</T></Pressable></View>
    <ScrollView automaticallyAdjustKeyboardInsets keyboardShouldPersistTaps="handled">{children}</ScrollView></SafeAreaView></SafeAreaProvider></Modal>;
}
export function PlaneSheet({p,close,again}:{p:Plane;close:()=>void;again:(p:Plane)=>void}){
  const {own,save,remove}=useStore(),[place,setPlace]=useState(p.place),[date,setDate]=useState(p.date),[note,setNote]=useState(p.note||''),[busy,setBusy]=useState(false);
  const times=own.filter(o=>o.model===p.model&&!o.todo).length;
  const keep=async()=>{setBusy(true);const at=place===p.place?{lat:p.lat,lon:p.lon}:await findPlace(place);const ok=await save({...p,place:place.trim(),date,note:note.trim(),lat:at?.lat??null,lon:at?.lon??null});setBusy(false);ok?close():Alert.alert('Not saved','Try again.')};
  const drop=()=>{const go=async()=>{await remove(p);close()};if(Platform.OS==='web')go();else Alert.alert(`Remove ${p.model}?`,'This also deletes its photo from Wingbook.',[{text:'Cancel',style:'cancel'},{text:'Remove',style:'destructive',onPress:go}])};
  return <Sheet title="Plane card" close={close}><Pic p={p}/><View style={{padding:18,gap:18}}><FactGrid p={p}/>
    {p.sample?<T soft>Sample plane, spotted at {p.place} on {niceDate(p.date)}.</T>:<>{times>1&&!p.todo?<T>You’ve found this type {times} times.</T>:null}{p.todo?<Btn go title="Identify it now" onPress={()=>again(p)}/>:null}
      <Field label="Place" value={place} onChangeText={setPlace}/><DateField value={date} onChange={setDate}/><Field label="Notes" value={note} onChangeText={setNote} multiline style={{minHeight:80,textAlignVertical:'top'}}/>
      <Btn go title={busy?'Saving…':'Save changes'} disabled={busy} onPress={keep}/><Btn title="Remove" onPress={drop}/>{p.todo?null:<T small soft>Facts come from AI and can be wrong.</T>}</>}</View></Sheet>;
}
export function Settings({close}:{close:()=>void}){
  const {apiKey,setApiKey,model,setModel}=useStore(),t=useTheme(),[key,setKey]=useState(''),[msg,setMsg]=useState('');
  const store=async(k:string)=>{try{await setApiKey(k);setKey('');setMsg(k?'Key saved on this phone.':'Key removed.')}catch{setMsg('The key could not be saved. Try again.')}};
  return <Sheet title="Settings" close={close}><View style={{padding:16,gap:16}}>
    <H>Photo identification</H><T>Wingbook uses Claude to recognise planes. For testing, it runs on your own Anthropic API key, which is billed separately from a Claude subscription.</T>
    <T bold>{apiKey?`Key saved, ending in ${apiKey.slice(-4)}`:'No key saved yet'}</T>
    <Field label="Anthropic API key" value={key} onChangeText={setKey} secureTextEntry autoCapitalize="none" autoCorrect={false} placeholder="sk-ant-…"/>
    <Btn go title="Save key" disabled={!key.trim()} onPress={()=>store(key.trim())}/>{apiKey?<Btn title="Remove key" onPress={()=>store('')}/>:null}{msg?<T accessibilityRole="alert">{msg}</T>:null}
    <Btn title="Get a key" onPress={()=>Linking.openURL('https://platform.claude.com/')}/>
    <T small bold>Accuracy</T><View style={{gap:8}}>{MODELS.map(m=><Pressable key={m.id} accessibilityRole="radio" accessibilityState={{checked:m.id===model}} onPress={()=>setModel(m.id)} style={{minHeight:48,justifyContent:'center',borderWidth:2,borderColor:m.id===model?t.hot:t.line,borderRadius:12,paddingHorizontal:14}}><T bold={m.id===model}>{m.label}</T></Pressable>)}</View>
    <H>Privacy</H><T>Your collection and photos stay on this phone. Photos you identify go to Anthropic. Nearby sends your location, rounded to about a kilometre, to adsb.fi. Looking up place names uses Apple’s service.</T>
  </View></Sheet>;
}
