// Live aircraft positions from adsb.fi (personal, non-commercial use only; credit required).
export interface Sky{hex:string;model:string;family:string;kind:string;reg:string;flight:string;altFt:number;ground:boolean;kt:number|null;track:number|null;lat:number;lon:number;miles:number;bearing:number;up:number}
export interface Spot{lat:number;lon:number}

// ICAO type code -> [name, family id used in sets, drawing]
const T:Record<string,[string,string,string]>={};
const add=(codes:string,name:string,family:string,kind:string)=>codes.split(' ').forEach(c=>T[c]=[name,family,kind]);
add('B703','Boeing 707','b707','quadjet');add('B712','Boeing 717','b717','bizjet');add('B721 B722','Boeing 727','b727','bizjet');
for(const n of [1,2,3,4,5,6,7,8,9])add('B73'+n,`Boeing 737-${n}00`,'b737','twinjet');
add('B37M','Boeing 737 MAX 7','b737','twinjet');add('B38M','Boeing 737 MAX 8','b737','twinjet');add('B39M','Boeing 737 MAX 9','b737','twinjet');add('B3XM','Boeing 737 MAX 10','b737','twinjet');
add('B741 B742 B743','Boeing 747 Classic','b747','jumbo');add('B744','Boeing 747-400','b747','jumbo');add('B748','Boeing 747-8','b747','jumbo');
add('B752','Boeing 757-200','b757','twinjet');add('B753','Boeing 757-300','b757','twinjet');
add('B762','Boeing 767-200','b767','twinjet');add('B763','Boeing 767-300','b767','twinjet');add('B764','Boeing 767-400','b767','twinjet');
add('B772','Boeing 777-200','b777','twinjet');add('B77L','Boeing 777-200LR or Freighter','b777','twinjet');add('B773','Boeing 777-300','b777','twinjet');add('B77W','Boeing 777-300ER','b777','twinjet');
add('B788','Boeing 787-8','b787','twinjet');add('B789','Boeing 787-9','b787','twinjet');add('B78X','Boeing 787-10','b787','twinjet');
add('BCS1','Airbus A220-100','a220','twinjet');add('BCS3','Airbus A220-300','a220','twinjet');add('A306 A30B','Airbus A300','a300','twinjet');add('A310','Airbus A310','a310','twinjet');
add('A318','Airbus A318','a320','twinjet');add('A319','Airbus A319','a320','twinjet');add('A320','Airbus A320','a320','twinjet');add('A321','Airbus A321','a320','twinjet');add('A19N','Airbus A319neo','a320','twinjet');add('A20N','Airbus A320neo','a320','twinjet');add('A21N','Airbus A321neo','a320','twinjet');
add('A332','Airbus A330-200','a330','twinjet');add('A333','Airbus A330-300','a330','twinjet');add('A338','Airbus A330-800neo','a330','twinjet');add('A339','Airbus A330-900neo','a330','twinjet');
add('A342 A343 A345 A346','Airbus A340','a340','quadjet');add('A359','Airbus A350-900','a350','twinjet');add('A35K','Airbus A350-1000','a350','twinjet');add('A388','Airbus A380','a380','superjumbo');
add('E170','Embraer E170','','twinjet');add('E75L E75S','Embraer E175','','twinjet');add('E190','Embraer E190','','twinjet');add('E195','Embraer E195','','twinjet');add('E290','Embraer E190-E2','','twinjet');add('E295','Embraer E195-E2','','twinjet');add('E145 E45X','Embraer ERJ-145','','bizjet');
add('CRJ2','Bombardier CRJ200','','bizjet');add('CRJ7','Bombardier CRJ700','','bizjet');add('CRJ9','Bombardier CRJ900','','bizjet');add('CRJX','Bombardier CRJ1000','','bizjet');add('MD11','McDonnell Douglas MD-11','','twinjet');add('DC10','McDonnell Douglas DC-10','','twinjet');add('MD82 MD83 MD88','McDonnell Douglas MD-80','','bizjet');
add('DH8A DH8B DH8C DH8D','De Havilland Dash 8','','turboprop');add('AT43 AT45 AT46','ATR 42','','turboprop');add('AT72 AT75 AT76','ATR 72','','turboprop');add('C130 C30J','C-130 Hercules','','turboprop');add('BE20','Beechcraft King Air 200','','turboprop');add('B350','Beechcraft King Air 350','','turboprop');add('BE9L','Beechcraft King Air 90','','turboprop');
add('C17','C-17 Globemaster III','','quadjet');add('K35R','KC-135 Stratotanker','','quadjet');
add('C172','Cessna 172','c172','light');add('C150 C152','Cessna 150/152','c152','light');add('C182','Cessna 182','','light');add('C206','Cessna 206','','light');add('C208','Cessna Caravan','','light');add('J3','Piper J-3 Cub','j3','light');add('P28A P28R P28B','Piper Cherokee family','pa28','light');add('PA32 P32R','Piper Saratoga family','','light');add('SR20','Cirrus SR20','sr22','light');add('SR22 S22T','Cirrus SR22','sr22','light');add('BE33 BE35 BE36','Beechcraft Bonanza','bonanza','light');add('DA40','Diamond DA40','','light');add('DA42','Diamond DA42','','light');add('PC12','Pilatus PC-12','','light');
add('R44','Robinson R44','r44','helicopter');add('R22','Robinson R22','r22','helicopter');add('R66','Robinson R66','','helicopter');add('EC35','Airbus H135','','helicopter');add('EC45','Airbus H145','','helicopter');add('EC30','Airbus H130','','helicopter');add('AS50','Airbus H125','','helicopter');add('A139','Leonardo AW139','','helicopter');add('H60','Black Hawk','','helicopter');add('B06','Bell 206','','helicopter');add('B407','Bell 407','','helicopter');add('B429','Bell 429','','helicopter');
add('GLF4','Gulfstream IV','','bizjet');add('GLF5','Gulfstream V','','bizjet');add('GLF6','Gulfstream G650','','bizjet');add('GLEX','Bombardier Global Express','','bizjet');add('CL30 CL35','Bombardier Challenger 300/350','','bizjet');add('CL60','Bombardier Challenger 600','','bizjet');add('C25A C25B C25C C25M C525','Cessna CitationJet','','bizjet');add('C56X','Cessna Citation Excel','','bizjet');add('C68A','Cessna Citation Latitude','','bizjet');add('C700','Cessna Citation Longitude','','bizjet');add('E55P','Embraer Phenom 300','','bizjet');add('E50P','Embraer Phenom 100','','bizjet');add('LJ35 LJ45 LJ60 LJ75','Learjet','','bizjet');add('F2TH','Dassault Falcon 2000','','bizjet');add('F900','Dassault Falcon 900','','bizjet');add('FA7X FA8X','Dassault Falcon 7X/8X','','bizjet');
add('P51','P-51 Mustang','p51','warbird');add('SPIT','Supermarine Spitfire','spitfire','warbird');add('HURI','Hawker Hurricane','hurricane','warbird');add('CORS','F4U Corsair','f4u','warbird');add('P40','P-40 Warhawk','p40','warbird');add('F15','F-15 Eagle','f15','fighter');add('F16','F-16','f16','fighter');add('F18H F18S','F/A-18','fa18','fighter');

const rad=(d:number)=>d*Math.PI/180;
export function distance(a:Spot,b:Spot){
  const x=rad(b.lon-a.lon),y=rad(b.lat-a.lat),h=Math.sin(y/2)**2+Math.cos(rad(a.lat))*Math.cos(rad(b.lat))*Math.sin(x/2)**2;
  const br=Math.atan2(Math.sin(x)*Math.cos(rad(b.lat)),Math.cos(rad(a.lat))*Math.sin(rad(b.lat))-Math.sin(rad(a.lat))*Math.cos(rad(b.lat))*Math.cos(x));
  return{miles:3958.8*2*Math.asin(Math.min(1,Math.sqrt(h))),bearing:(br*180/Math.PI+360)%360};
}
export const compass=(b:number)=>['north','north-east','east','south-east','south','south-west','west','north-west'][Math.round(b/45)%8];

export function parseSky(json:any,me:Spot,maxMiles:number):Sky[]{
  const rows:any[]=Array.isArray(json?.ac)?json.ac:Array.isArray(json?.aircraft)?json.aircraft:[];
  const out:Sky[]=[];
  for(const a of rows){
    if(typeof a?.lat!=='number'||typeof a?.lon!=='number'||a.seen_pos>60)continue;
    const code=String(a.t||'').toUpperCase(),known=T[code],{miles,bearing}=distance(me,a);
    if(miles>maxMiles)continue;
    const ground=a.alt_baro==='ground',altFt=ground?0:typeof a.alt_baro==='number'?a.alt_baro:typeof a.alt_geom==='number'?a.alt_geom:0;
    out.push({hex:String(a.hex||out.length),model:known?.[0]||String(a.desc||'')||(code?`Type ${code}`:'Unknown type'),family:known?.[1]||'',kind:known?.[2]||(a.category==='A7'?'helicopter':a.category==='A1'?'light':'twinjet'),
      reg:String(a.r||''),flight:String(a.flight||'').trim(),altFt,ground,kt:typeof a.gs==='number'?a.gs:null,track:typeof a.track==='number'?a.track:null,lat:a.lat,lon:a.lon,miles,bearing,up:Math.round(Math.atan2(altFt/5280,miles)*180/Math.PI)});
  }
  return out.sort((a,b)=>a.miles-b.miles);
}
export async function fetchSky(me:Spot,miles:number,signal?:AbortSignal):Promise<Sky[]>{
  // The location sent out is rounded to about 1 km; exact distances are worked out on the phone.
  const nm=Math.min(250,Math.ceil(miles/1.1508)+1);
  const r=await fetch(`https://opendata.adsb.fi/api/v3/lat/${me.lat.toFixed(2)}/lon/${me.lon.toFixed(2)}/dist/${nm}`,{signal});
  if(r.status===429)throw new Error('The flight data service is busy. Trying again shortly.');
  if(!r.ok)throw new Error(`The flight data service answered with an error (${r.status}).`);
  return parseSky(await r.json(),me,miles);
}
