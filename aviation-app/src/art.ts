// Plane drawings as SVG strings, side view with the nose pointing right.
const P=(d:string,f:string)=>`<path d="${d}" fill="${f}"/>`,B='url(#gb)',M='url(#gm)',K='url(#gk)',D='#33445c',H='#ff5a1f';
const eng=(x:number,y:number,w=27)=>`<rect x="${x}" y="${y}" width="${w}" height="11" rx="5" fill="${M}"/><rect x="${x+w-5}" y="${y}" width="5" height="11" rx="2.500" fill="${D}"/>`;
const win=(x1:number,x2:number,y:number)=>`<path d="M${x1} ${y}H${x2}" stroke="${D}" stroke-width="2.600" stroke-dasharray="2 4" fill="none"/>`;
const wing=P('M144 57L86 77H99L166 60Z',M);
const jet=(extra:string,b='')=>P('M16 43L7 9H24L56 42Z',H)+P('M10 43L62 39H198C216 39 231 47 231 53C231 60 216 64 202 64H82C52 62 26 53 10 46Z',B)+b+win(70,204,49)+P('M213 43L223 48H212Z',D)+P('M22 48L3 43H14L44 49Z',M)+extra;
const prop=(x:number,y:number,r:number)=>`<ellipse cx="${x}" cy="${y}" rx="2.500" ry="${r}" fill="${D}" opacity=".6"/>`;
export const ART:Record<string,()=>string>={
twinjet:()=>jet(eng(116,65)+wing),
quadjet:()=>jet(eng(126,64,23)+eng(94,70,21)+wing),
jumbo:()=>jet(eng(126,64,23)+eng(94,70,21)+wing,P('M140 41C154 29 172 27 188 28C207 30 219 40 227 48L140 47Z','#fff')+win(166,198,37)),
superjumbo:()=>P('M16 36L5 0H25L60 33Z',H)+P('M10 38L64 29H188C212 29 231 44 231 52C231 61 214 66 200 66H84C52 64 26 52 10 42Z',B)+win(68,198,38)+win(72,206,51)+P('M212 41L222 47H211Z',D)+P('M22 45L3 39H14L46 47Z',M)+eng(128,66,24)+eng(94,72,22)+P('M148 60L84 80H98L172 62Z',M),
supersonic:()=>P('M22 47L14 20H26L70 46Z',B)+P('M4 51L30 46H186C206 47 224 53 238 61C220 58 204 57 188 57H40Z',B)+win(74,184,50)+P('M196 48L206 51H195Z',D)+`<rect x="52" y="59" width="40" height="9" rx="2" fill="${D}"/>`+P('M178 56C130 58 90 64 34 63L28 57Z',M),
spy:()=>P('M2 56L60 48C120 44 176 47 238 56C176 60 120 62 60 62Z',K)+P('M50 48L38 24H56L84 47Z',K)+P('M36 50H112L128 55L112 61H36Z',K)+P('M178 49L192 48L200 52H180Z','#9fc4e8'),
warbird:()=>P('M22 46C10 30 14 18 24 17C36 18 42 32 48 44Z',M)+P('M6 47C44 40 84 39 112 38H188C206 40 214 46 214 51C214 58 204 63 188 64H132C82 62 32 53 6 49Z',M)+P('M100 39C110 25 134 24 148 38Z','#a9dcff')+P('M196 40C208 42 214 46 214 51C214 57 208 61 196 63Z',H)+`<circle cx="76" cy="50" r="7" fill="${D}"/><circle cx="76" cy="50" r="3" fill="#fff"/>`+P('M176 62C156 57 124 58 106 63C122 71 160 71 176 62Z',D)+P('M214 46L224 51L214 56Z',D)+prop(217,51,33),
light:()=>P('M20 46L12 18H28L52 46Z',H)+P('M10 47L96 38L112 27H150L166 42H200C210 43 213 47 213 52C213 60 204 64 190 65H112C70 62 36 54 10 51Z',B)+P('M104 40L116 30H146L158 43H104Z','#7fb9ea')+P('M84 22H168C174 22 174 28 168 28H84C78 28 78 22 84 22Z',M)+`<path d="M130 60L142 28M122 64L112 80M190 64V80" stroke="${D}" stroke-width="3" fill="none"/><circle cx="110" cy="83" r="7" fill="${D}"/><circle cx="190" cy="83" r="6" fill="${D}"/>`+P('M60 50H190V54H70Z',H)+prop(216,52,27),
fighter:()=>P('M34 45L20 12H38L82 42Z',M)+P('M8 50L40 43L130 40H176C200 44 222 51 236 56C212 60 180 62 150 63H40L8 58Z',M)+P('M140 41C152 29 174 30 188 44Z','#7fb9ea')+P('M150 56L62 66H50L96 55Z',D)+P('M42 54L8 60H2L20 53Z',D),
bizjet:()=>P('M30 42L16 12H34L62 42Z',H)+P('M8 13L18 9H46L36 14Z',M)+P('M24 45L70 40H176C200 41 218 49 218 54C218 60 200 63 186 63H92C62 61 42 54 24 48Z',B)+`<path d="M108 49H172" stroke="${D}" stroke-width="5" stroke-dasharray="6 7"/>`+P('M188 43L202 49H187Z',D)+eng(62,34,32)+P('M150 60L100 70H112L166 62Z',M),
turboprop:()=>P('M20 42L10 10H30L58 42Z',H)+P('M4 11L14 7H42L32 12Z',M)+P('M12 44L64 38H196C214 39 226 47 226 53C226 60 212 64 198 64H84C54 62 30 53 12 47Z',B)+win(74,196,49)+P('M206 42L217 48H205Z',D)+P('M92 32H160V38H92Z',M)+P('M112 33H160C168 34 170 38 170 40C170 44 164 46 156 46H128Z',M)+prop(172,40,25),
helicopter:()=>P('M8 34L22 24L30 40L104 42V52L26 46Z',H)+P('M96 40C110 28 150 26 172 36C190 44 198 54 194 62C188 70 120 70 104 62Z',B)+P('M152 32C172 34 190 46 192 56H154Z','#7fb9ea')+`<path d="M44 18H232M138 18V32M116 68L112 78M168 68L172 78M96 79H192" stroke="${D}" stroke-width="4" stroke-linecap="round"/><circle cx="16" cy="32" r="11" fill="none" stroke="${D}" stroke-width="2.500"/>`};

const DEFS='<defs><linearGradient id="gb" x1="0" y1="0" x2="0" y2="1"><stop offset="0.35" stop-color="#ffffff"/><stop offset="1" stop-color="#9fb4cc"/></linearGradient><linearGradient id="gm" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#e2e8ef"/><stop offset="1" stop-color="#7f90a5"/></linearGradient><linearGradient id="gk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#4d5670"/><stop offset="1" stop-color="#1a1e2e"/></linearGradient></defs>';
export function artSvg(kind:string,silhouette?:string){
  let s=(ART[kind]||ART.twinjet)();
  if(silhouette)s=s.replace(/fill="(?!none)[^"]*"/g,`fill="${silhouette}"`).replace(/stroke="[^"]*"/g,`stroke="${silhouette}"`);
  return `<svg viewBox="0 0 240 90" xmlns="http://www.w3.org/2000/svg">${DEFS}${s}</svg>`;
}
