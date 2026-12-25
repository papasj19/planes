import {StatusBar} from 'expo-status-bar';
import React,{useState} from 'react';
import {Pressable,Text,View} from 'react-native';
import {SafeAreaProvider,useSafeAreaInsets} from 'react-native-safe-area-context';
import Svg,{Circle,Path} from 'react-native-svg';
import {Plane} from './src/data';
import {Collection,Places,Sets} from './src/screens/Browse';
import {Nearby} from './src/screens/Nearby';
import {PlaneSheet,Settings} from './src/screens/Sheets';
import {Snap} from './src/screens/Snap';
import {StoreProvider,useStore} from './src/store';
import {H,useTheme} from './src/ui';

type Tab='planes'|'nearby'|'snap'|'sets'|'map';
const TABS:[Tab,string,string,[number,number,number][]][]=[
  ['planes','Planes','M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',[]],
  ['nearby','Nearby','M12 12l6-6',[[12,12,9],[12,12,4]]],
  ['snap','Snap','M3 8h4l2-3h6l2 3h4v11H3z',[[12,13,3.5]]],
  ['sets','Sets','M4 6l2 2 3-4M4 13l2 2 3-4M4 20l2 2 3-4M13 6h8M13 13h8M13 20h8',[]],
  ['map','Map','M12 21s7-6.5 7-12a7 7 0 0 0-14 0c0 5.5 7 12 7 12z',[[12,9,2.5]]]];
const TITLES:Record<Tab,string>={planes:'Your planes',nearby:'Planes around you',snap:'Snap a plane',sets:'Sets to complete',map:'Where you found them'};

function Main(){
  const t=useTheme(),i=useSafeAreaInsets(),{list}=useStore();
  const [tab,setTab]=useState<Tab>('planes'),[q,setQ]=useState(''),[open,setOpen]=useState<Plane|null>(null),[settings,setSettings]=useState(false),[again,setAgain]=useState<Plane|null>(null);
  const places=new Set(list.map(p=>p.place).filter(Boolean)).size;
  const sub=tab==='snap'?'Get as much of it in frame as you can.':tab==='nearby'?'See what’s overhead, then go and snap it.':`${list.length} ${list.length===1?'plane':'planes'} from ${places} ${places===1?'place':'places'}`;
  return <View style={{flex:1,backgroundColor:t.bg}}><StatusBar style="light"/>
    <View style={{backgroundColor:t.sky,paddingTop:i.top+8,paddingBottom:14,paddingHorizontal:16}}>
      <View style={{flexDirection:'row',justifyContent:'space-between',alignItems:'center'}}><H size={22} style={{color:'#fff'}}>Wingbook</H><Pressable accessibilityRole="button" onPress={()=>setSettings(true)} style={{minHeight:44,justifyContent:'center',paddingLeft:16}}><Text style={{color:'#fff',fontSize:16,fontWeight:'600'}}>Settings</Text></Pressable></View>
      <H size={36} style={{color:'#fff'}}>{TITLES[tab]}</H><Text style={{color:'#fff',fontSize:16,marginTop:2}}>{sub}</Text>
    </View>
    <View style={{flex:1}}>
      {tab==='planes'?<Collection open={setOpen} q={q} setQ={setQ}/>:null}
      {tab==='nearby'?<Nearby/>:null}
      {/* Snap stays mounted so an unfinished card survives a visit to another tab. */}
      <View style={{flex:1,display:tab==='snap'?'flex':'none'}}><Snap edit={again} clearEdit={()=>setAgain(null)} toPlanes={()=>{setQ('');setTab('planes')}} toSettings={()=>setSettings(true)}/></View>
      {tab==='sets'?<Sets open={setOpen}/>:null}
      {tab==='map'?<Places pick={n=>{setQ(n);setTab('planes')}}/>:null}
    </View>
    <View style={{flexDirection:'row',gap:2,padding:8,paddingBottom:Math.max(8,i.bottom),borderTopWidth:1,borderColor:t.line,backgroundColor:t.bg}}>
      {TABS.map(([id,label,d,cs])=>{const on=tab===id,snap=id==='snap',c=snap?t.hotInk:on?t.ink:t.soft;return <Pressable key={id} accessibilityRole="tab" accessibilityState={{selected:on}} onPress={()=>{if(id==='planes')setQ('');setTab(id)}} style={{flex:1,minHeight:54,borderRadius:12,alignItems:'center',justifyContent:'center',gap:2,backgroundColor:snap?t.hot:on?t.panel:undefined}}><Svg width={24} height={24} viewBox="0 0 24 24"><Path d={d} fill="none" stroke={c} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round"/>{cs.map(([x,y,r])=><Circle key={r} cx={x} cy={y} r={r} fill="none" stroke={c} strokeWidth={2}/>)}</Svg><Text style={{color:c,fontSize:13,fontWeight:'600'}}>{label}</Text></Pressable>})}
    </View>
    {open?<PlaneSheet p={open} close={()=>setOpen(null)} again={p=>{setOpen(null);setAgain(p);setTab('snap')}}/>:null}
    {settings?<Settings close={()=>setSettings(false)}/>:null}
  </View>;
}
export default function App(){return <SafeAreaProvider><StoreProvider><Main/></StoreProvider></SafeAreaProvider>}
