window.addEventListener('flutter-first-frame',()=>document.getElementById('load')?.remove())
let receive,universe=[],timer
const send=(kind,data)=>receive(JSON.stringify({kind,data}))
function mtStart(callback){
 receive=callback
 try{send('prefs',JSON.parse(localStorage.getItem('mt-user-v1')||'{}'))}catch{}
 mtDirectory()
 mtRefresh()
 clearInterval(timer)
 timer=setInterval(()=>{if(!document.hidden)mtRefresh()},60000)
}
function mtSave(value){try{localStorage.setItem('mt-user-v1',value)}catch{send('error','Storage unavailable. Changes last until reload.')}}
let directoryReady=false, directoryBusy=false
async function mtDirectory(){
 if(directoryReady||directoryBusy)return
 directoryBusy=true
 try{
  const r=await fetch('listings.json?v=3',{signal:AbortSignal.timeout(18000)})
  if(!r.ok)throw Error()
  const rows=await r.json()
  if(!Array.isArray(rows)||!rows.length)throw Error()
  send('directory',rows)
  directoryReady=true
 }catch{send('directoryError','Directory unavailable. Retry to load shares.')}
 finally{directoryBusy=false}
}
function mtListing(raw){
 const {s,g,n,x,tv,y}=JSON.parse(raw)
 const symbol=encodeURIComponent(tv)
 const direct='https://www.tradingview.com/chart/?symbol='+symbol
 if(g==='Options'){
  mtOpen(x==='CBOE'?'https://www.cboe.com/delayed_quotes/spx/chain':'https://www.nseindia.com/option-chain'+(s==='STOCKS'?'':'?symbol='+encodeURIComponent(s)))
  return
 }
 const nse=x.includes('NSE')
 const links=[]
 if(nse)links.push(['Open NSE chart','https://www.tradingview.com/chart/?symbol='+encodeURIComponent('NSE:'+s.replaceAll('-','_').replaceAll('&','_'))])
 if(y)links.push(['Yahoo Finance','https://finance.yahoo.com/quote/'+encodeURIComponent(y)+'/'])
 if(!tv.startsWith('NSE:'))links.push(['Open full chart',direct])
 if(['India','US'].includes(g)){
  if(nse)links.push(['NSE quote','https://www.nseindia.com/get-quotes/equity?symbol='+encodeURIComponent(s)])
  if(x.includes('BSE')&&!nse)links.push(['BSE','https://www.bseindia.com/markets/equity/EQReports/StockPrcHistori.html'])
  links.push(['Statements','https://finance.yahoo.com/quote/'+encodeURIComponent(y)+'/financials/'])
 }
 mtWidget('advanced-chart',tv,{n,links,y,s,g})
}
const pending=new Set()
async function latest(symbol){
 if(pending.has(symbol))return

 const base='https://data-api.binance.vision/api/v3/'
 if(!/^[A-Z0-9]{1,28}USDT$/.test(symbol))return
 pending.add(symbol)
 try{
 const r=await fetch(base+'klines?interval=1d&limit=101&symbol='+symbol,{signal:AbortSignal.timeout(12000)})
 if(!r.ok)throw Error('Market feed '+r.status)
 const raw=await r.json(),v=raw.map(b=>[new Date(b[0]).toISOString().slice(0,10),...b.slice(1,5).map(Number)])
 if(v.length<2||v.some(b=>b.slice(1).some(x=>!isFinite(x)||x<=0)))throw Error('Insufficient prices')
 send('asset',{s:symbol,g:'Crypto',currency:'USDT',n:symbol.slice(0,-4)+' / USDT',src:'Binance spot',date:v.at(-1)[0],v,received:Date.now(),partial:raw.at(-1)[6]>Date.now()})
 }catch(e){send('feedError',symbol)}
 finally{pending.delete(symbol)}
}
let selected='BTCUSDT'
function mtCoin(symbol){selected=symbol;latest(symbol)}
async function mtRefresh(){
 mtDirectory()
 let tracked=[]
 try{
 const prefs=JSON.parse(localStorage.getItem('mt-user-v1')||'{}')
 tracked=[...Object.keys(prefs.alarms||{}),...(prefs.stars||[])].filter(v=>v.startsWith('Crypto|')).map(v=>v.split('|')[1])
 }catch{}
 const queue=[...new Set([selected,'BTCUSDT','ETHUSDT','SOLUSDT','XRPUSDT','BNBUSDT',...tracked])]
 for(let i=0;i<queue.length;i+=5)setTimeout(()=>queue.slice(i,i+5).forEach(latest),i*150)
 if(universe.length===0)try{
 const r=await fetch('https://data-api.binance.vision/api/v3/ticker/24hr',{signal:AbortSignal.timeout(12000)})
 universe=(await r.json()).filter(t=>/^[A-Z0-9]+USDT$/.test(t.symbol)&&+t.quoteVolume>0).sort((a,b)=>b.quoteVolume-a.quoteVolume).map(t=>t.symbol)
 send('coins',universe)
 }catch{send('coinError','Crypto directory temporarily unavailable')}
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
  // Collapse an identical closing observation in older exports.
  for (const a of d.assets) {
   const v=a.v
   if(v.length>1&&JSON.stringify(v.at(-1))===JSON.stringify(v.at(-2))){
    v.pop()
    delete a.stats
    a.src+=' · Repeated close removed'
   }
  }
  const date=v=>typeof v==='string'&&/^\d{4}-\d{2}-\d{2}$/.test(v)&&Number.isFinite(Date.parse(v))
  if(typeof d.created!=='string'||!date(d.created.slice(0,10))||!d.assets.every(a=>date(a.date)&&typeof a.currency==='string'&&typeof a.src==='string'&&a.v.every((v,i)=>date(v[0])&&(!i||a.v[i-1][0]<v[0])&&v[2]>=Math.max(v[1],v[4])&&v[3]<=Math.min(v[1],v[4]))&&(!a.stats||(Array.isArray(a.stats)&&a.stats.length===5&&a.stats.every(Number.isSafeInteger)))))throw Error()
  if(!Array.isArray(d.news)||!d.news.every(r=>Array.isArray(r)&&r.length>=4&&r.every(x=>typeof x==='string')))throw Error()
  if(!d.summary||!Object.values(d.summary).every(row=>row&&Object.values(row).every(x=>Number.isSafeInteger(x)&&x>=0)))throw Error()
  send('private',d)
  }catch{send('error','Select research.json from a Market Tide report.')}
 }
 pick.click()
}
function mtOpen(url){
 if(/^https:\/\//.test(url))window.open(url,'_blank','noopener,noreferrer')
}
function mtWidget(kind,symbol,info){
 const chart=kind==='advanced-chart'
 if(!['advanced-chart','timeline','events','market-overview'].includes(kind))return
 const modal=document.querySelector('#widget')
 modal.querySelector('b').textContent=chart?'Search stocks, indices, currencies and crypto':kind==='events'?'Economic calendar':'Financial headlines'
 modal.querySelectorAll('#sections,#detail').forEach(node=>node.remove())
 modal.querySelector('#embed').hidden=false
 const footer=modal.querySelector('footer')
 footer.replaceChildren()
 function link(name,url){
  const a=document.createElement('a')
  a.target='_blank';a.rel='noopener noreferrer';a.textContent=name+' ↗';a.href=url
  footer.append(a)
 }
 if(info)modal.querySelector('b').textContent=info.n+' · '+symbol
 for(const [name,url] of info?.links||[['Open TradingView','https://www.tradingview.com/markets/']])link(name,url)
 const note=document.createElement('span')
 note.textContent=symbol.startsWith('BSE:')?'BSE chart · End-of-day prices.':'Quotes may be delayed or unavailable.'
 footer.append(note)
 if(info&&['US','India'].includes(info.g))stockPanel(modal,info,symbol)
 if(symbol.startsWith('NSE:')){
  const msg=document.createElement('p')
  msg.textContent='NSE charts open on the provider’s website. Use the links below to view this instrument.'
  document.getElementById('embed').replaceChildren(msg);modal.showModal();return
 }
 const box=document.createElement('div')
 box.className='tradingview-widget-container'
 box.innerHTML='<div class="tradingview-widget-container__widget" style="height:calc(100% - 32px);width:100%"></div><div class="tradingview-widget-copyright"><a href="https://www.tradingview.com/" rel="noopener nofollow" target="_blank"><span class="blue-text">Track all markets on TradingView</span></a></div>'
 const script=document.createElement('script')
 script.type='text/javascript';script.async=true
 script.src='https://s3.tradingview.com/external-embedding/embed-widget-'+kind+'.js'
 script.textContent=JSON.stringify({width:'100%',height:'100%',colorTheme:'dark',locale:'en',...(chart?{symbol,interval:'D',timezone:'Asia/Kolkata',style:'1',allow_symbol_change:!info,hide_side_toolbar:false,autosize:true}:kind==='timeline'?{feedMode:'all_symbols',displayMode:'regular',isTransparent:false}:{importanceFilter:'0,1',countryFilter:'in,us,eu,gb,jp,cn'})})
 script.onerror=()=>box.firstChild.textContent='Provider unavailable. Use the link below.'
 document.getElementById('embed').replaceChildren(box);modal.showModal();box.append(script)
 const check=setTimeout(()=>{if(!box.querySelector('iframe')&&box.firstChild)box.firstChild.textContent='Chart unavailable. Open the provider link below.'},15000)
 modal.onclose=()=>{clearTimeout(check);box.remove()}
}
let factsRequest
async function stockPanel(modal,info,symbol){
 const tabs=document.createElement('nav'), pane=document.createElement('section')
 tabs.id='sections';pane.id='detail'
 const chart=modal.querySelector('#embed')
 chart.before(tabs,pane);modal.addEventListener('close',()=>{tabs.remove();pane.remove();chart.hidden=false},{once:true})
 const onlyNse=symbol.startsWith('NSE:')
 let mode=''
 const controls=[]
 const facts=()=>factsRequest??=fetch('facts.json',{signal:AbortSignal.timeout(18000)}).then(r=>{
  if(!r.ok)throw Error()
  return r.json()
 }).catch(()=>{factsRequest=null;return {}})
 const quote=info.y
 const button=(name,kind)=>{
  const b=document.createElement('button')
  b.textContent=name
  controls.push(b);tabs.append(b)
  b.onclick=async()=>{
   mode=kind
   controls.forEach(a=>a.setAttribute('aria-pressed',String(a===b)))
   chart.hidden=kind!=='chart'
   pane.hidden=kind==='chart'
   pane.replaceChildren()
   if(kind==='chart')return
   const status=document.createElement('p')
   status.textContent='Loading '+name.toLowerCase()+'…'
   pane.append(status)
   if(kind==='facts'){
    const data=(await facts())[quote]
    if(!pane.isConnected||mode!==kind)return
    status.textContent=data?'Reference details · December 2026 snapshot':'Details unavailable. Use the exchange or provider links below.'
    const grid=document.createElement('dl')
    const fields={Symbol:info.s,...data}
    for(const [k,v] of Object.entries(fields)){
     const field=document.createElement('div')
     const label=document.createElement('dt'), value=document.createElement('dd')
     label.textContent=k;value.textContent=v;field.append(label,value);grid.append(field)
    }
    pane.append(grid)
    const note=document.createElement('p')
    note.textContent='Use the provider links below for current prices and financial statements. Availability varies by exchange.'
    pane.append(note)
    return
   }
   const box=document.createElement('div')
   box.className='tradingview-widget-container'
   const inner=document.createElement('div')
   inner.className='tradingview-widget-container__widget'
   box.append(inner)
   const script=document.createElement('script')
   script.src='https://s3.tradingview.com/external-embedding/embed-widget-'+kind+'.js'
   script.async=true
   script.textContent=JSON.stringify({symbol,width:'100%',height:'100%',colorTheme:'dark',locale:'en',isTransparent:true,displayMode:'regular',interval:'1D',showIntervalTabs:true})
   script.onerror=()=>status.textContent='Provider unavailable. Use the links below.'
   script.onload=()=>status.textContent='TradingView · Coverage varies by symbol. Use the links below if no data appears.'
   pane.append(box);box.append(script)
  }
 }
 if(!onlyNse)button('Chart','chart')
 button('Details','facts')
 if(!onlyNse){
  button('Financials','financials')
  button('Technicals','technical-analysis')
  button('Company','symbol-profile')
 }
 controls[0].click()
}


function mtLive(){
 window.open(new URL('live.html',document.baseURI).href,'_blank','noopener,noreferrer')
}
