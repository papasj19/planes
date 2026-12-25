import * as Location from 'expo-location';
import {PL} from './data';
import {Spot,distance} from './nearby';
export async function whereAmI(ask=true):Promise<Spot|null>{
  try{
    const p=ask?await Location.requestForegroundPermissionsAsync():await Location.getForegroundPermissionsAsync();if(!p.granted)return null;
    const l=await Location.getLastKnownPositionAsync({maxAge:120000}).catch(()=>null)||await Location.getCurrentPositionAsync({accuracy:Location.Accuracy.Balanced});
    return{lat:l.coords.latitude,lon:l.coords.longitude};
  }catch{return null}
}
export async function placeName(s:Spot){
  const near=PL.map(p=>({n:p[0],d:distance(s,{lat:p[1],lon:p[2]}).miles})).sort((a,b)=>a.d-b.d)[0];
  if(near.d<2)return near.n;
  try{const [a]=await Location.reverseGeocodeAsync({latitude:s.lat,longitude:s.lon});return a?[a.city||a.subregion||a.district,a.region||a.country].filter(Boolean).join(', '):''}catch{return ''}
}
export async function findPlace(name:string):Promise<Spot|null>{
  const k=PL.find(p=>p[0].toLowerCase()===name.trim().toLowerCase());if(k)return{lat:k[1],lon:k[2]};
  if(!name.trim())return null;
  try{const [g]=await Location.geocodeAsync(name);return g?{lat:g.latitude,lon:g.longitude}:null}catch{return null}
}
