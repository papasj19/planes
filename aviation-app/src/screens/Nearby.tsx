import * as Location from 'expo-location';
import React,{useEffect,useState} from 'react';
import {AppState,Linking,Pressable,ScrollView,View} from 'react-native';
import Svg,{Circle,G,Path,Text as SvgText} from 'react-native-svg';
import {Sky,Spot,compass,fetchSky} from '../nearby';
import {whereAmI} from '../place';
import {useStore} from '../store';
import {Art,Btn,H,T,useTheme} from '../ui';
const RANGES=[5,10,25,50],PLANE='M0-9L2-3L9 2V4L2 2.5L1.5 7L4 9V10L0 9L-4 10V9L-1.5 7L-2 2.5L-9 4V2L-2-3Z';
export function Nearby(){
  const t=useTheme(),{own}=useStore();
  const [me,setMe]=useState<Spot|null>(null),[denied,setDenied]=useState(false),[range,setRange]=useState(25),[sky,setSky]=useState<Sky[]|null>(null),[err,setErr]=useState(''),[sel,setSel]=useState(''),[newOnly,setNewOnly]=useState(false),[useCompass,setCompass]=useState(false),[head,setHead]=useState(0),[tries,setTries]=useState(0);
  useEffect(()=>{let on=true;setDenied(false);whereAmI().then(s=>{if(on){s?setMe(s):setDenied(true)}});return()=>{on=false}},[tries]);
  useEffect(()=>{if(!me)return;let on=true,timer:any,ctl:AbortController|undefined;
    const tick=async()=>{let wait=10000;
      if(AppState.currentState==='active'||AppState.currentState==null){ctl=new AbortController();const kill=setTimeout(()=>ctl?.abort(),12000);
        try{const s=await fetchSky(me,range,ctl.signal);if(on){setSky(s);setErr('')}}
        catch(e:any){wait=30000;if(on)setErr(ctl.signal.aborted||e?.name==='TypeError'?'No connection to the flight data service. Trying again shortly.':e.message)}finally{clearTimeout(kill)}}
      if(on)timer=setTimeout(tick,wait)};
    timer=setTimeout(tick,400);return()=>{on=false;clearTimeout(timer);ctl?.abort()}},[me,range]);
  useEffect(()=>{if(!useCompass){setHead(0);return}let sub:Location.LocationSubscription|undefined,on=true;
    Location.watchHeadingAsync(h=>{const v=h.trueHeading>=0?h.trueHeading:h.magHeading;setHead(o=>Math.abs(((v-o+540)%360)-180)>3?v:o)}).then(s=>{on?sub=s:s.remove()}).catch(()=>{if(on){setCompass(false);setErr('The compass is not available on this device.')}});return()=>{on=false;sub?.remove()}},[useCompass]);
  const isNew=(s:Sky)=>!own.some(p=>s.family?p.family===s.family:p.model===s.model);
  const V=(sky||[]).filter(s=>s.miles<=range&&(!newOnly||isNew(s)));
  return <ScrollView>
    <View style={{backgroundColor:t.sky,paddingBottom:16,alignItems:'center'}}>
      <View style={{width:'100%',maxWidth:420,aspectRatio:1,paddingHorizontal:10}}><Svg viewBox="-110 -110 220 220" width="100%" height="100%">
        {[34,67,100].map((r,i)=><G key={r}><Circle r={r} fill={i?'none':'rgba(255,255,255,.13)'} stroke="rgba(255,255,255,.55)"/><SvgText x={3} y={-r+10} fill="#fff" fontSize={8}>{`${+(range*(i+1)/3).toFixed(range<10?1:0)} mi`}</SvgText></G>)}
        <Path d="M-100 0H100M0-100V100" stroke="rgba(255,255,255,.27)"/>
        <SvgText x={Math.sin(-head*Math.PI/180)*105} y={-Math.cos(head*Math.PI/180)*105+3} textAnchor="middle" fill="#fff" fontSize={9} fontWeight="700">N</SvgText><Circle r={4} fill="#fff"/>
        {V.map(s=>{const a=(s.bearing-head)*Math.PI/180,r=s.miles/range*100;return <G key={s.hex} x={Math.sin(a)*r} y={-Math.cos(a)*r} onPress={()=>setSel(s.hex===sel?'':s.hex)}><Circle r={13} fill={sel===s.hex?'rgba(255,255,255,.35)':'rgba(255,255,255,.01)'}/><G rotation={(s.track||0)-head}><Path d={PLANE} fill={isNew(s)?'#ff5a1f':'#fff'} stroke="#0a2342" strokeWidth={.7}/></G></G>})}
      </Svg></View>
      <View style={{flexDirection:'row',gap:8,paddingHorizontal:16,alignSelf:'stretch'}}>{RANGES.map(r=><Pressable key={r} accessibilityRole="button" accessibilityState={{selected:r===range}} onPress={()=>setRange(r)} style={{flex:1,minHeight:44,borderRadius:10,alignItems:'center',justifyContent:'center',backgroundColor:r===range?'#fff':'rgba(255,255,255,.18)'}}><T small bold style={{color:r===range?'#0a2342':'#fff'}}>{r} mi</T></Pressable>)}</View>
    </View>
    <View style={{padding:16,gap:12}}>
      {denied?<View style={{gap:10}}><T>Wingbook needs your location to show planes around you. You can allow it in your iPhone’s Settings.</T><Btn title="Try again" go onPress={()=>setTries(tries+1)}/><Btn title="Open Settings" onPress={()=>Linking.openSettings()}/></View>
      :<><View style={{flexDirection:'row',gap:10}}><Btn style={{flex:1}} title={newOnly?'Showing new only':'Show new only'} go={newOnly} onPress={()=>setNewOnly(!newOnly)}/><Btn style={{flex:1}} title={useCompass?'Compass on':'Turn with me'} go={useCompass} onPress={()=>setCompass(!useCompass)}/></View>
      {err?<T accessibilityRole="alert">{err}</T>:null}
      <T soft small>{!me?'Finding where you are…':!sky?(err?'':'Looking for planes…'):!V.length?`No ${newOnly?'new types':'planes'} broadcasting within ${range} miles right now.`:'Orange planes are types you haven’t collected. You still have to snap one to add it.'}</T></>}
      {V.slice(0,60).map(s=><Pressable key={s.hex} accessibilityRole="button" onPress={()=>setSel(s.hex===sel?'':s.hex)} style={{flexDirection:'row',gap:12,alignItems:'center',padding:10,marginHorizontal:-10,borderRadius:12,backgroundColor:sel===s.hex?t.panel:undefined}}>
        <Art kind={s.kind} width={70} color={t.dark?'#a9bfda':'#4b607a'}/><View style={{flex:1}}><H size={19}>{s.model}</H><T small soft>{[s.flight,s.reg!==s.flight&&s.reg].filter(Boolean).join(' · ')}</T><T small soft>{s.ground?`On the ground, ${compass(s.bearing)} of you`:`${s.altFt.toLocaleString()} ft. Look ${compass(s.bearing)}${s.up>=5?`, ${s.up}° up`:', low'}`}</T></View>
        <View style={{alignItems:'flex-end',gap:3}}><T bold>{s.miles.toFixed(1)} mi</T>{isNew(s)?<View style={{backgroundColor:t.hot,borderRadius:99,paddingHorizontal:9,paddingVertical:2}}><T small bold style={{color:t.hotInk}}>New</T></View>:null}</View></Pressable>)}
      <T small soft>Live positions from <T small style={{textDecorationLine:'underline'}} onPress={()=>Linking.openURL('https://adsb.fi')}>adsb.fi</T>. Some private and military aircraft don’t appear, and neither do most parked ones.</T>
    </View></ScrollView>;
}
