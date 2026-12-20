import {createRequire} from 'module'; import fs from 'fs';
const r=createRequire(import.meta.url);
const {TCModel,TCString,GVL,PurposeRestriction,RestrictionType}=r('@iabtcf/core');
const {GppModel}=r('@iabgpp/cmpapi');
let seed=12345; const rnd=()=>{seed=(seed*1103515245+12345)%2147483648;return seed/2147483648}; const ri=(a,b)=>a+Math.floor(rnd()*(b-a+1));
const vendors={}; for(let i=1;i<=1700;i++)vendors[i]={id:i,name:'v'+i,purposes:[1,2,3,4],legIntPurposes:[7,8,9,10],flexiblePurposes:[2,3,4,7,8,9,10],specialPurposes:[1,2],features:[1],specialFeatures:[1,2],overflow:{httpGetLimit:32},policyUrl:'x',cookieMaxAgeSeconds:1,usesCookies:true,cookieRefresh:false,usesNonCookieAccess:false};
const P=n=>Object.fromEntries([...Array(n)].map((_,i)=>[i+1,{id:i+1,name:'p',description:'',descriptionLegal:'',illustrations:[]}]));
const gvl=()=>new GVL(JSON.parse(JSON.stringify({gvlSpecificationVersion:3,vendorListVersion:190,tcfPolicyVersion:5,lastUpdated:'2026-12-01T16:00:00Z',purposes:P(11),specialPurposes:P(3),features:P(3),specialFeatures:P(2),stacks:{},vendors})));
const ids=v=>{const o=[];for(const [id,ok] of v)if(ok)o.push(id);return o};
const V=[];
function one(kind){
  const m=new TCModel(gvl()); m.cmpId=ri(2,900);m.cmpVersion=ri(1,4000);m.consentScreen=ri(0,20);m.consentLanguage=['EN','ES','DE','FR'][ri(0,3)];m.publisherCountryCode=['MX','ES','AA','DE'][ri(0,3)];
  m.isServiceSpecific=true; m.purposeOneTreatment=rnd()<.2;
  for(let p=1;p<=11;p++){if(rnd()<.6)m.purposeConsents.set(p);if(rnd()<.5&&p!=1&&!(p>=3&&p<=6))m.purposeLegitimateInterests.set(p)}
  for(let f=1;f<=2;f++)if(rnd()<.5)m.specialFeatureOptins.set(f);
  const max=kind=='small'?40:1650, n=kind=='few'?6:kind=='many'?900:15;
  if(kind=='all'){m.vendorConsents.set([...Array(1600)].map((_,i)=>i+1));m.vendorLegitimateInterests.set([...Array(1600)].map((_,i)=>i+1))}
  else if(kind!='none')for(let i=0;i<n;i++){m.vendorConsents.set(ri(1,max));m.vendorLegitimateInterests.set(ri(1,max))}
  for(let i=0;i<8;i++)m.vendorsDisclosed.set(ri(1,max));
  const want=[];
  if(kind=='restr')for(let i=0;i<4;i++){const q=new PurposeRestriction();q.purposeId=[2,7,8,9][i];q.restrictionType=[0,1,0,1][i];const a=ri(1,50);for(let v=a;v<a+3;v++)m.publisherRestrictions.add(v,q);m.publisherRestrictions.add(700+i,q)}
  if(kind=='pub'){m.numCustomPurposes=5;for(let p=1;p<=11;p++){if(rnd()<.5)m.publisherConsents.set(p)}m.publisherCustomConsents.set(2);m.publisherCustomConsents.set(5);m.publisherCustomLegitimateInterests.set(1)}
  const s=TCString.encode(m), d=TCString.decode(s);
  const e={kind,s,created:Math.round(d.created.getTime()/100)/10,cmp:d.cmpId,cmpv:d.cmpVersion,screen:d.consentScreen,lang:String(d.consentLanguage).toUpperCase(),vl:d.vendorListVersion,pol:+d.policyVersion,p1t:d.purposeOneTreatment,cc:d.publisherCountryCode,sf:ids(d.specialFeatureOptins),pc:ids(d.purposeConsents),pli:ids(d.purposeLegitimateInterests),vc:ids(d.vendorConsents),vli:ids(d.vendorLegitimateInterests),dv:ids(d.vendorsDisclosed),
   pr:d.publisherRestrictions.getRestrictions().map(q=>[q.purposeId,q.restrictionType,d.publisherRestrictions.getVendors(q)]),pub:kind=='pub'?{c:ids(d.publisherConsents),l:ids(d.publisherLegitimateInterests),n:+d.numCustomPurposes,cc:ids(d.publisherCustomConsents),cl:ids(d.publisherCustomLegitimateInterests)}:null};
  for(const k of ['vc','vli','dv']) if(e[k].length>60){e[k+'_n']=e[k].length;e[k+'_sum']=e[k].reduce((a,b)=>a+b,0);delete e[k]}
  V.push(e);
}
for(const k of ['small','few','many','all','none','restr','pub','small','few','restr','pub'])one(k);
const R='COvFyGBOvFyGBAbAAAENAPCAAOAAAAAAAAAAAEEUACCKAAA.IFoEUQQgAIQwgIwQABAEAAAAOIAACAIAAAAQAIAgEAACEAAAAAgAQBAAAAAAAGBAAgAAAAAAAFAAECAAAgAAQARAEQAAAAAJAAIAAgAAAYQEAAAQmAgBC3ZAYzUw';
{const d=TCString.decode(R);V.push({kind:'iab readme',s:R,created:Math.round(d.created.getTime()/100)/10,cmp:d.cmpId,cmpv:d.cmpVersion,screen:d.consentScreen,lang:String(d.consentLanguage).toUpperCase(),vl:d.vendorListVersion,pol:+d.policyVersion,p1t:d.purposeOneTreatment,cc:d.publisherCountryCode,sf:ids(d.specialFeatureOptins),pc:ids(d.purposeConsents),pli:ids(d.purposeLegitimateInterests),vc:ids(d.vendorConsents),vli:ids(d.vendorLegitimateInterests),dv:ids(d.vendorsDisclosed),pr:[],pub:null});console.log('readme dv',ids(d.vendorsDisclosed).length)}
// GPP
const G=[]; const sections=['usnat','usca','usva','usco','usut','usct','usfl','usmt','usor','ustx','usde','usia','usne','usnh','usnj','ustn','usmn','usmd','usin','usky','usri'];
const snake=s=>s.replace(/([A-Z])/g,'_$1').toLowerCase().replace(/^_/,'');
function gpp(list){const g=new GppModel();const exp={};
 for(const s of list){const probe=g.getSection?.(s);const names=Object.keys((()=>{const L={usmd:'ProcessingNotice',usin:'ProcessingNotice',usky:'ProcessingNotice',usri:'ProcessingNotice'};g.setFieldValue(s,L[s]??'Version',1);if(L[s])g.setFieldValue(s,'MspaVersion',1);return g.getSection(s)})());const e={};
  for(const n of names){if(['Version','GpcSegmentType','GpcSegmentIncluded','MspaVersion','SensitiveDataConsentSegmentType'].includes(n))continue;
   const cur=g.getFieldValue(s,n);let v=null;
   for(let t=0;t<30;t++){let c;if(Array.isArray(cur))c=cur.map(()=>ri(0,2));else if(typeof cur=='boolean')c=rnd()<.5;else if(false)c=0;else c=/OptOut$/.test(n)?ri(0,2):ri(0,2);try{g.setFieldValue(s,n,c);v=c;break}catch{}}
   e[snake(n)]=g.getFieldValue(s,n)}
  exp[s]=e}
 const str=g.encode();const h=new GppModel(str);const o={s:str,ids:h.getSectionIds(),sec:{}};
 for(const s of list){const e={};for(const n of Object.keys(h.getSection(s)))e[snake(n)]=h.getFieldValue(s,n);o.sec[s]=e}
 G.push(o)}
let bad=[];for(const s of sections)for(let i=0;i<2;i++)try{gpp([s])}catch(e){bad.push(s+':'+e.message.slice(0,150))}
for(const l of [['usnat','usca','usva'],['usca','ustx','usri'],['usnat','usmn']])try{gpp(l)}catch(e){bad.push(l+':'+e.message.slice(0,150))}
console.log('tcf',V.length,'gpp',G.length,bad);
fs.writeFileSync('vec.json',JSON.stringify({tcf:V,gpp:G}));
console.log(fs.statSync('vec.json').size, JSON.stringify(V[5]).slice(0,900)); console.log(JSON.stringify(G[0]));console.log(JSON.stringify(G[38]))
// To run it: npm install @iabtcf/core@1.5.6 @iabgpp/cmpapi@3.2.0, then node make_vectors.mjs. It writes vec.json; the
// lists go into source/GMUMP_gml/scripts/scr_ump_vectors. The companies in it are made up (v1, v2, ...).
