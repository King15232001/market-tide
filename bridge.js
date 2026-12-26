window.addEventListener('flutter-first-frame',()=>document.getElementById('load')?.remove())
let receive,universe=[],timer
const send=(kind,data)=>receive(JSON.stringify({kind,data}))
function mtStart(callback){
 receive=callback
 try{send('prefs',JSON.parse(localStorage.getItem('mt-user-v1')||'{}'))}catch{}
 mtRefresh()
 clearInterval(timer)
 timer=setInterval(()=>{if(!document.hidden)mtRefresh()},60000)
}
function mtSave(value){try{localStorage.setItem('mt-user-v1',value)}catch{send('error','Storage unavailable. Changes last until reload.')}}
async function latest(symbol){
 const base='https://data-api.binance.vision/api/v3/'
 if(!/^[A-Z0-9]{2,18}USDT$/.test(symbol))return
 try{
 const r=await fetch(base+'klines?interval=1d&limit=101&symbol='+symbol,{signal:AbortSignal.timeout(12000)})
 if(!r.ok)throw Error('Market feed '+r.status)
 const raw=await r.json(),v=raw.map(b=>[new Date(b[0]).toISOString().slice(0,10),...b.slice(1,5).map(Number)])
 if(v.length<2||v.some(b=>b.slice(1).some(x=>!isFinite(x)||x<=0)))throw Error('Insufficient prices')
 send('asset',{s:symbol,g:'Crypto',currency:'USDT',n:symbol.slice(0,-4)+' / USDT',src:'Binance spot',date:v.at(-1)[0],v,received:Date.now(),partial:raw.at(-1)[6]>Date.now()})
 }catch(e){send('error',symbol+' feed unavailable. Check your connection or feed availability.')}
}
let selected='BTCUSDT'
function mtCoin(symbol){selected=symbol;latest(symbol)}
async function mtRefresh(){
 let tracked=[]
 try{
 const prefs=JSON.parse(localStorage.getItem('mt-user-v1')||'{}')
 tracked=[...Object.keys(prefs.alarms||{}),...(prefs.stars||[])].filter(v=>v.startsWith('Crypto|')).map(v=>v.split('|')[1])
 }catch{}
 for(const s of new Set([...tracked,selected,'BTCUSDT','ETHUSDT','SOLUSDT','XRPUSDT','BNBUSDT']))latest(s)
 if(universe.length===0)try{
 const r=await fetch('https://data-api.binance.vision/api/v3/ticker/24hr',{signal:AbortSignal.timeout(12000)})
 universe=(await r.json()).filter(t=>/^[A-Z0-9]+USDT$/.test(t.symbol)&&+t.quoteVolume>0).sort((a,b)=>b.quoteVolume-a.quoteVolume).map(t=>t.symbol)
 send('coins',universe)
 }catch{}
}
function mtImport(){
 const pick=document.createElement('input')
 pick.type='file';pick.accept='.json'
 pick.onchange=async()=>{
  try{
  let f=pick.files[0]
  if(!f||f.size>145000000)throw Error()
  const d=JSON.parse(await f.text())
  if(!Array.isArray(d.assets)||!d.assets.length||!d.assets.every(e=>typeof e.s=='string'&&typeof e.n=='string'&&typeof e.g=='string'&&typeof e.date=='string'&&Array.isArray(e.v)&&e.v.length>0&&e.v.every(v=>v.length===5&&typeof v[0]=='string'&&v.slice(1).every(x=>Number.isFinite(x)&&x>0))))throw Error()
  send('private',d)
  }catch{send('error','Select research.json from a Market Tide report.')}
 }
 pick.click()
}
function mtOpen(url){
 if(/^https:\/\//.test(url))window.open(url,'_blank','noopener,noreferrer')
}
function mtWidget(kind,symbol){
 const chart=kind==='advanced-chart'
 if(!['advanced-chart','timeline','events','market-overview'].includes(kind))return
 const modal=document.querySelector('#widget')
 modal.querySelector('b').textContent=chart?'Search stocks, indices, currencies and crypto':kind==='events'?'Economic calendar':'Financial headlines'
 const box=document.createElement('div')
 box.className='tradingview-widget-container'
 box.innerHTML='<div class="tradingview-widget-container__widget" style="height:calc(100% - 32px);width:100%"></div><div class="tradingview-widget-copyright"><a href="https://www.tradingview.com/" rel="noopener nofollow" target="_blank"><span class="blue-text">Track all markets on TradingView</span></a></div>'
 const script=document.createElement('script')
 script.type='text/javascript';script.async=true
 script.src='https://s3.tradingview.com/external-embedding/embed-widget-'+kind+'.js'
 script.textContent=JSON.stringify({width:'100%',height:'100%',colorTheme:'dark',locale:'en',...(chart?{symbol,interval:'D',timezone:'Asia/Kolkata',style:'1',allow_symbol_change:true,hide_side_toolbar:false,autosize:true}:kind==='timeline'?{feedMode:'all_symbols',displayMode:'regular',isTransparent:false}:{importanceFilter:'0,1',countryFilter:'in,us,eu,gb,jp,cn'})})
 script.onerror=()=>box.firstChild.textContent='Provider unavailable. Use the link below.'
 document.getElementById('embed').replaceChildren(box);modal.showModal();box.append(script)
 modal.onclose=()=>box.remove()
}
