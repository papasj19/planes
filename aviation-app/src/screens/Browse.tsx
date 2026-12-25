import React,{useMemo,useState} from 'react';
import {FlatList,Pressable,ScrollView,View} from 'react-native';
import {Plane,RARITIES,SETS} from '../data';
import {PlaceMap} from '../PlaceMap';
import {useStore} from '../store';
import {Art,Btn,Field,H,Pic,T,niceDate,useTheme} from '../ui';
type Open={open:(p:Plane)=>void};
const Note=({text}:{text:string})=>{const t=useTheme();return <View style={{backgroundColor:t.panel,borderRadius:12,padding:13,marginBottom:14}}><T>{text}</T></View>};
const SampleNote=()=>useStore().isSample?<Note text="These are sample planes. They disappear when you add your first one."/>:null;

export function Collection({open,q,setQ}:Open&{q:string;setQ:(q:string)=>void}){
  const {list,ready}=useStore(),t=useTheme(),[sort,setSort]=useState(0),names=['Newest','Rarest','A to Z'];
  const L=useMemo(()=>{const k=q.trim().toLowerCase();return list.filter(r=>!k||[r.model,r.maker,r.place,r.operator,r.reg,r.role].join(' ').toLowerCase().includes(k)).sort((a,b)=>sort===2?a.model.localeCompare(b.model):sort===1?RARITIES.indexOf(b.rarity)-RARITIES.indexOf(a.rarity)||b.at-a.at:b.date.localeCompare(a.date)||b.at-a.at)},[list,q,sort]);
  return <FlatList data={L} numColumns={2} keyExtractor={p=>p.id} keyboardShouldPersistTaps="handled" contentContainerStyle={{padding:16,gap:14}} columnWrapperStyle={{gap:14}}
    ListHeaderComponent={<View><SampleNote/><View style={{flexDirection:'row',gap:10}}><View style={{flex:1}}><Field placeholder="Search planes or places" value={q} onChangeText={setQ} clearButtonMode="always" autoCorrect={false}/></View><Btn title={names[sort]} onPress={()=>setSort((sort+1)%3)}/></View></View>}
    ListEmptyComponent={<T soft>{ready?`Nothing matches “${q}”.`:'Opening your collection…'}</T>}
    renderItem={({item:p})=><Pressable accessibilityRole="button" accessibilityLabel={p.model} onPress={()=>open(p)} style={{flex:1,maxWidth:'48.200%' as any,backgroundColor:t.panel,borderRadius:14,overflow:'hidden'}}><Pic p={p}/><View style={{padding:11,gap:2}}><H size={20}>{p.model}</H><T small soft numberOfLines={2}>{p.todo?'Waiting to be identified':p.place||niceDate(p.date)}</T></View></Pressable>}/>;
}
export function Sets({open}:Open){
  const {list}=useStore(),t=useTheme();
  return <ScrollView contentContainerStyle={{padding:16}}><SampleNote/>{SETS.map(([name,fs])=>{const got=fs.filter(f=>list.some(p=>p.family===f[0])).length;return <View key={name} style={{marginBottom:28,gap:10}}>
    <View style={{flexDirection:'row',justifyContent:'space-between',alignItems:'baseline'}}><H>{name}</H><T bold>{got} of {fs.length}</T></View>
    <View style={{height:10,borderRadius:9,backgroundColor:t.panel,overflow:'hidden'}}><View style={{height:10,width:`${got/fs.length*100}%`,backgroundColor:t.hot}}/></View>
    <View style={{flexDirection:'row',flexWrap:'wrap',marginHorizontal:-4}}>{fs.map(([id,label,kind])=>{const p=list.find(p=>p.family===id);return <View key={id} style={{width:'33.33%',padding:4}}><Pressable disabled={!p} accessibilityRole={p?'button':undefined} accessibilityLabel={`${label}, ${p?'found':'not found yet'}`} onPress={()=>p&&open(p)} style={{flexGrow:1,borderRadius:12,padding:8,alignItems:'center',gap:6,backgroundColor:p?t.panel:undefined,borderWidth:1.5,borderColor:p?t.panel:t.line}}><Art kind={kind} width={88} color={p?undefined:t.dark?'#5f7ea6':'#a9b6c6'}/><T small bold soft={!p} style={{textAlign:'center'}}>{label}</T></Pressable></View>})}</View></View>})}</ScrollView>;
}
export function Places({pick}:{pick:(n:string)=>void}){
  const {list}=useStore(),t=useTheme();
  const g=useMemo(()=>{const m:Record<string,Plane[]>={};for(const p of list)if(p.place)(m[p.place]??=[]).push(p);return Object.entries(m).sort((a,b)=>b[1].length-a[1].length)},[list]);
  const pins=g.flatMap(([name,ps])=>{const p=ps.find(p=>p.lat!=null&&p.lon!=null);return p?[{name,lat:p.lat!,lon:p.lon!,count:ps.length}]:[]});
  return <ScrollView><PlaceMap pins={pins} onPick={pick}/><View style={{padding:16}}><SampleNote/>{g.map(([name,ps])=><Pressable key={name} accessibilityRole="button" onPress={()=>pick(name)} style={{paddingVertical:13,borderBottomWidth:1,borderColor:t.line}}><T bold>{name}</T><T soft>{ps.map(p=>p.model).join(', ')}</T></Pressable>)}{!g.length?<T soft>Add a place to a plane and it shows up here.</T>:null}</View></ScrollView>;
}
