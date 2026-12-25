export type Rarity='Common'|'Uncommon'|'Rare'|'Legendary';
export const RARITIES:Rarity[]=['Common','Uncommon','Rare','Legendary'];
export interface Facts{model:string;maker:string;kind:string;family:string;rarity:Rarity;role:string;first:number|null;len:number|null;span:number|null;speed:number|null;range:number|null;engines:string;fact:string}
export interface Candidate extends Facts{confidence:string;tell:string}
export interface Plane extends Facts{id:string;place:string;lat:number|null;lon:number|null;date:string;at:number;photo?:string;note?:string;reg?:string;operator?:string;todo?:boolean;sample?:boolean}

// [set name, [[family id, label, drawing]]]
export const SETS:[string,[string,string,string][]][]=[
['Boeing 7-series',[['b707','707','quadjet'],['b717','717','bizjet'],['b727','727','bizjet'],['b737','737','twinjet'],['b747','747','jumbo'],['b757','757','twinjet'],['b767','767','twinjet'],['b777','777','twinjet'],['b787','787','twinjet']]],
['Airbus jets',[['a220','A220','twinjet'],['a300','A300','twinjet'],['a310','A310','twinjet'],['a320','A320 family','twinjet'],['a330','A330','twinjet'],['a340','A340','quadjet'],['a350','A350','twinjet'],['a380','A380','superjumbo']]],
['WWII fighters',[['p51','P-51 Mustang','warbird'],['spitfire','Spitfire','warbird'],['bf109','Bf 109','warbird'],['zero','A6M Zero','warbird'],['p47','P-47 Thunderbolt','warbird'],['f4u','F4U Corsair','warbird'],['p40','P-40 Warhawk','warbird'],['hurricane','Hurricane','warbird']]],
['Faster than sound',[['concorde','Concorde','supersonic'],['sr71','SR-71','spy'],['f14','F-14 Tomcat','fighter'],['f15','F-15 Eagle','fighter'],['f16','F-16','fighter'],['fa18','F/A-18','fighter'],['f104','F-104','fighter'],['mig21','MiG-21','fighter']]],
['Small airfield',[['c172','Cessna 172','light'],['c152','Cessna 150/152','light'],['j3','Piper Cub','light'],['pa28','Piper Cherokee','light'],['sr22','Cirrus SR20/22','light'],['bonanza','Bonanza','light'],['r44','Robinson R44','helicopter'],['r22','Robinson R22','helicopter']]]];

export const FAMILIES:Record<string,string>=Object.fromEntries(SETS.flatMap(s=>s[1]).map(f=>[f[0],f[1]]));

export const PL:[string,number,number][]=[['Intrepid Museum, New York',40.765,-74],['Udvar-Hazy Center, Virginia',38.911,-77.444],['National Air and Space Museum, Washington',38.888,-77.02],['National Museum of the US Air Force, Dayton',39.782,-84.111],['Museum of Flight, Seattle',47.518,-122.297],['Pima Air and Space Museum, Tucson',32.139,-110.865],['Oshkosh airfield, Wisconsin',43.984,-88.557],['Evergreen Museum, Oregon',45.204,-123.145],['Atlanta airport (ATL)',33.64,-84.427],['Los Angeles airport (LAX)',33.942,-118.408],["Chicago O'Hare (ORD)",41.978,-87.904],['Dallas Fort Worth (DFW)',32.897,-97.038],['Denver airport (DEN)',39.856,-104.674],['New York JFK',40.641,-73.778],['San Francisco airport (SFO)',37.619,-122.375],['Miami airport (MIA)',25.793,-80.291],['Toronto Pearson (YYZ)',43.677,-79.631],['Mexico City (MEX)',19.436,-99.072],['London Heathrow (LHR)',51.47,-0.454],['Imperial War Museum Duxford',52.094,0.13],['Paris Charles de Gaulle (CDG)',49.01,2.548],['Le Bourget air museum, Paris',48.948,2.436],['Frankfurt airport (FRA)',50.033,8.57],['Amsterdam Schiphol (AMS)',52.31,4.768],['Dubai airport (DXB)',25.253,55.364],['Singapore Changi (SIN)',1.364,103.991],['Tokyo Haneda (HND)',35.549,139.78],['Sydney airport (SYD)',-33.94,151.175]];

const S=(model:string,maker:string,kind:string,family:string,rarity:Rarity,first:number,len:number,span:number,speed:number,range:number|null,engines:string,role:string,fact:string,pi:number,date:string):Plane=>({id:'s-'+family,sample:true,model,maker,kind,family,rarity,first,len,span,speed,range,engines,role,fact,place:PL[pi][0],lat:PL[pi][1],lon:PL[pi][2],date,at:Date.parse(date)});
export const SAMPLES=[
S('Concorde','Aérospatiale and BAC','supersonic','concorde','Legendary',1969,61.7,25.6,2179,7223,'4 turbojets','Supersonic airliner','It grew several inches longer in flight, because air friction heated the airframe.',0,'2026-12-05'),
S('Boeing 737-800','Boeing','twinjet','b737','Common',1997,39.5,35.8,842,5436,'2 turbofans','Airliner','Its engine covers are flattened at the bottom because the plane sits so close to the ground.',8,'2026-11-28'),
S('P-51D Mustang','North American Aviation','warbird','p51','Rare',1940,9.8,11.3,703,2655,'1 piston engine','Fighter','Drop tanks gave it the range to escort bombers from Britain to Berlin and back.',3,'2026-10-17'),
S('Airbus A380','Airbus','superjumbo','a380','Uncommon',2005,72.7,79.8,903,14800,'4 turbofans','Airliner','It is the only airliner built with two full-length passenger decks.',18,'2026-09-02'),
S('SR-71 Blackbird','Lockheed','spy','sr71','Legendary',1964,32.7,16.9,3540,5400,'2 turbo-ramjets','Reconnaissance','It leaked fuel on the ground, since its panels only sealed up once flight heat expanded them.',1,'2026-08-21'),
S('Cessna 172 Skyhawk','Cessna','light','c172','Common',1955,8.3,11,226,1289,'1 piston engine','Trainer and tourer','More have been built than any other aircraft: over 44,000.',6,'2026-07-25'),
S('Supermarine Spitfire Mk V','Supermarine','warbird','spitfire','Rare',1936,9.1,11.2,595,null,'1 piston engine','Fighter','Its thin elliptical wing makes it one of the easiest fighters to recognise from below.',19,'2026-07-11'),
S('Boeing 747-400','Boeing','jumbo','b747','Uncommon',1988,70.7,64.4,913,13490,'4 turbofans','Airliner','The cockpit sits in a hump so that freight versions could load cargo through the nose.',22,'2026-06-30')];

