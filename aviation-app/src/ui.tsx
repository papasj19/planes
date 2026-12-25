import {LinearGradient} from 'expo-linear-gradient';
import React from 'react';
import {Image,Platform,Pressable,StyleSheet,Text,TextInput,TextInputProps,TextProps,View,ViewStyle,useColorScheme} from 'react-native';
import {SvgXml} from 'react-native-svg';
import {artSvg} from './art';
import {Plane,Rarity} from './data';
import {photoUri} from './store';

export function useTheme(){
  const d=useColorScheme()==='dark';
  return{dark:d,bg:d?'#071d38':'#ffffff',ink:d?'#f2f7ff':'#0a2342',soft:d?'#a9bfda':'#4b607a',sky:d?'#0f4f9c':'#1673d6',panel:d?'#0f2d52':'#e3f0ff',line:d?'#25487a':'#bcd6f2',hot:'#ff5a1f',hotInk:'#1d0a02'};
}
const heavy=Platform.select({ios:'AvenirNextCondensed-Bold',default:undefined});
export function H({size=28,style,...p}:TextProps&{size?:number}){const t=useTheme();return <Text accessibilityRole="header" {...p} style={[{color:t.ink,fontSize:size,lineHeight:size*1.12,fontFamily:heavy,fontWeight:'700'},style]}/>}
export function T({soft,small,bold,style,...p}:TextProps&{soft?:boolean;small?:boolean;bold?:boolean}){const t=useTheme();return <Text {...p} style={[{color:soft?t.soft:t.ink,fontSize:small?14:16,lineHeight:small?19:23,fontWeight:bold?'600':'400'},style]}/>}
export function Btn({title,onPress,go,disabled,style}:{title:string;onPress:()=>void;go?:boolean;disabled?:boolean;style?:ViewStyle}){
  const t=useTheme();
  return <Pressable accessibilityRole="button" disabled={disabled} onPress={onPress} style={({pressed})=>[{minHeight:50,paddingHorizontal:18,paddingVertical:12,borderRadius:12,backgroundColor:go?t.hot:t.panel,alignItems:'center',justifyContent:'center',opacity:disabled?.5:pressed?.75:1},style]}><Text style={{color:go?t.hotInk:t.ink,fontSize:16,fontWeight:'600',textAlign:'center'}}>{title}</Text></Pressable>;
}
export function Field({label,style,...p}:TextInputProps&{label?:string}){
  const t=useTheme();
  return <View style={{gap:5}}>{label?<T small bold>{label}</T>:null}<TextInput accessibilityLabel={label||p.placeholder} placeholderTextColor={t.soft} {...p} style={[{minHeight:48,borderWidth:1.5,borderColor:t.line,borderRadius:10,paddingHorizontal:12,paddingVertical:10,fontSize:16,color:t.ink,backgroundColor:t.bg},style]}/></View>;
}
export const Art=({kind,color,width}:{kind:string;color?:string;width:number|string})=><SvgXml xml={artSvg(kind,color)} width={width as any} height={typeof width==='number'?width*.375:'100%'}/>;
const SKIES:Record<Rarity,[string,string]>={Common:['#2b8ae8','#a9dcff'],Uncommon:['#1f9e9b','#ffe3a3'],Rare:['#8a2f6b','#ff8a4c'],Legendary:['#0a1440','#4a4fb0']};
export function Pic({p,uri,tag=true}:{p?:Partial<Plane>;uri?:string;tag?:boolean}){
  const r=(p?.rarity||'Common') as Rarity,src=uri||(p?photoUri(p):'');
  const [bad,setBad]=React.useState('');
  return <LinearGradient colors={SKIES[r]} style={{width:'100%',aspectRatio:4/3,alignItems:'center',justifyContent:'center',overflow:'hidden'}}>
    {r==='Legendary'&&!(src&&bad!==src)?<View style={{position:'absolute',top:'12%',right:'14%',width:'14%',aspectRatio:1,borderRadius:99,backgroundColor:'#fff'}}/>:null}
    {src&&bad!==src?<Image source={{uri:src}} onError={()=>setBad(src)} accessibilityLabel={p?.model?`Photo of ${p.model}`:'Your photo'} resizeMode="cover" style={StyleSheet.absoluteFill}/>:<View style={{width:'88%',aspectRatio:240/90}}><Art kind={p?.kind||'jumbo'} width="100%"/></View>}
    {tag&&p?.model&&!p.todo?<View style={{position:'absolute',left:8,bottom:8,backgroundColor:'#fff',borderRadius:99,paddingHorizontal:9,paddingVertical:2}}><Text style={{fontSize:13,fontWeight:'600',color:'#0a2342'}}>{r}</Text></View>:null}
  </LinearGradient>;
}
const n=(v:number)=>Math.round(v).toLocaleString();
export function FactGrid({p}:{p:Partial<Plane>}){
  const f:[string,string,string][]=[];
  if(p.first)f.push(['First flight',String(p.first),'']);
  if(p.speed)f.push(['Speed',n(p.speed*.6214)+' mph',n(p.speed)+' km/h']);
  if(p.range)f.push(['Range',n(p.range*.6214)+' mi',n(p.range)+' km']);
  if(p.len)f.push(['Length',n(p.len*3.281)+' ft',p.len+' m']);
  if(p.span)f.push(['Wingspan',n(p.span*3.281)+' ft',p.span+' m']);
  if(p.engines)f.push(['Engines',p.engines,'']);
  const t=useTheme();
  return <View style={{gap:16}}>
    <View><H size={34}>{p.model}</H><T soft>{[p.maker,p.role].filter(Boolean).join(' · ')}</T></View>
    {f.length?<View style={{flexDirection:'row',flexWrap:'wrap',rowGap:14}}>{f.map(([a,b,c])=><View key={a} style={{width:'33.3%',paddingRight:8}}><T small soft>{a}</T><H size={21}>{b}</H>{c?<T small soft>{c}</T>:null}</View>)}</View>:null}
    {p.fact?<View style={{backgroundColor:t.sky,borderRadius:14,padding:15}}><Text style={{color:'#fff',fontSize:17,lineHeight:24}}>{p.fact}</Text></View>:null}
    {p.operator?<T>Operator: <T bold>{p.operator}</T></T>:null}{p.reg?<T>Tail number: <T bold>{p.reg}</T></T>:null}
  </View>;
}
export const today=(d=new Date())=>`${d.getFullYear()}-${String(d.getMonth()+1).padStart(2,'0')}-${String(d.getDate()).padStart(2,'0')}`;
export const toDate=(s:string)=>{const [y,m,d]=s.split('-').map(Number);return y&&m&&d?new Date(y,m-1,d,12):new Date()};
export const niceDate=(s:string)=>toDate(s).toLocaleDateString(undefined,{day:'numeric',month:'short',year:'numeric'});
