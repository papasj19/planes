import React,{useEffect,useRef} from 'react';
import {Text,View} from 'react-native';
import MapView,{Marker} from 'react-native-maps';
export interface Pin{name:string;lat:number;lon:number;count:number}
export function PlaceMap({pins,onPick}:{pins:Pin[];onPick:(n:string)=>void}){
  const m=useRef<MapView>(null),fit=()=>{if(pins.length)m.current?.fitToCoordinates(pins.map(p=>({latitude:p.lat,longitude:p.lon})),{edgePadding:{top:60,right:50,bottom:60,left:50},animated:false})};
  useEffect(fit,[pins.length]);
  return <MapView ref={m} style={{height:400}} onMapReady={fit} initialRegion={{latitude:35,longitude:-40,latitudeDelta:90,longitudeDelta:120}}>
    {pins.map(p=><Marker key={p.name+p.count} coordinate={{latitude:p.lat,longitude:p.lon}} title={p.name} onCalloutPress={()=>onPick(p.name)}><View style={{minWidth:32,height:32,borderRadius:16,backgroundColor:'#ff5a1f',borderWidth:2,borderColor:'#0a2342',alignItems:'center',justifyContent:'center'}}><Text style={{fontWeight:'700',color:'#1d0a02'}}>{p.count}</Text></View></Marker>)}
  </MapView>;
}
