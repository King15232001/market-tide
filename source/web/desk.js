const $=s=>document.getElementById(s)
const el=(tag,text)=>{const a=document.createElement(tag);a.textContent=text;return a}
const local=location.pathname==='/'
const link=(label,url)=>{const a=el('a',label);a.href=url;a.target='_blank';a.rel='noopener';$('links').append(a)}
if(!local)link('Private desk','http://127.0.0.1:8787/')
link('Market overview',local?'https://king15232001.github.io/market-tide/':'./')
$('help').textContent=local?'Server monitor · Watchlist defined by the private service. Broker prices require active access.':'Binance trades · Private desk requires the local server on port 8787. Indian and US broker data stay private.'
$('how').textContent=local?'One alert per rule, even when this tab closes if the server and feed stay online.':'One alert per rule while this page is running. Use the private server for background alerts.'
let socket,data={prices:{},events:[],rules:[]},last='',connected=false
const tiles=new Map()
function draw(){
 const keys=Object.keys(data.prices).sort()
 if(keys.join()!==Array.from($('symbol').options,o=>o.value).join()){
  const prev=$('symbol').value
  $('symbol').replaceChildren(...keys.map(s=>new Option(s,s)))
  if(keys.includes(prev))$('symbol').value=prev
 }
 $('add').disabled=!connected||!keys.length
 document.body.classList.toggle('online',connected&&keys.some(s=>Date.now()-data.prices[s].t<30000))
 const area=$('prices')
 for(const [s,c] of tiles)if(!keys.includes(s)){c.node.remove();tiles.delete(s)}
 for(const [index,s] of keys.entries()){
  const v=data.prices[s]
  if(!tiles.has(s)){
   const node=el('div',''),name=el('b',s),price=el('strong',''),label=el('small',''),change=el('span','')
   node.className='card';change.className='change'
   node.style.setProperty('--accent',['#60e8ca','#95b9ff','#d3a4ff'][index%3])
   node.innerHTML='<svg aria-hidden="true" viewBox="0 0 320 40" preserveAspectRatio="none"><path fill="var(--accent)" opacity=".12"/><path stroke="var(--accent)" stroke-width="1.8" fill="none"/></svg>'
   node.append(change,name,price,label);area.append(node)
   tiles.set(s,{node,price,label,change,points:[]})
  }
  const c=tiles.get(s),age=(Date.now()-v.t)/1000
  const fresh=connected&&age>=-5&&age<30&&(!local||data.status[v.source]==='Streaming')
  c.label.className=fresh?'fresh':'warn'
  c.label.textContent=(fresh?'Recent':'Stale / closed')+' · '+new Date(v.t).toLocaleTimeString()
  if(c.t===v.t&&c.value===v.p)continue
  c.t=v.t;c.value=v.p
  c.price.textContent=v.p.toLocaleString('en-US',{maximumFractionDigits:10})
  c.points.push(v.p);if(c.points.length>90)c.points.shift()
  const values=c.points,lo=Math.min(...values),hi=Math.max(...values)
  if(values.length<2)continue
  const pct=100*(v.p/values[0]-1)
  c.change.textContent=(pct>=0?'+':'')+pct.toFixed(3)+'%'
  c.change.title='Change across the visible samples'
  c.change.className='change '+(pct<0?'down':'up')
  const line=values.map((p,i)=>(i?'L':'M')+(320*i/(values.length-1)).toFixed(1)+' '+(hi===lo?19:35-30*(p-lo)/(hi-lo)).toFixed(1)).join(' ')
  const [fill,path]=c.node.querySelectorAll('path')
  fill.setAttribute('d',line+' L320 40 L0 40 Z');path.setAttribute('d',line)
  if(!matchMedia('(prefers-reduced-motion: reduce)').matches&&c.prev!==v.p)
   c.price.animate([{color:v.p<c.prev?'#ff93a3':'#61edd0'},{color:'#edf5ff'}],{duration:420})
  c.prev=v.p
 }
 const cur=JSON.stringify([data.rules,data.events])
 if(cur!==last){
  last=cur
  $('rules').replaceChildren(...data.rules.map(a=>{
   const line=el('div',a.s+' '+a.side+' '+a.price+(a.triggered?' · Triggered':' · Watching'))
   const b=el('button','Remove');b.className='alt';b.onclick=()=>command({action:'remove',id:a.id})
   line.append(b);return line
  }))
  $('events').replaceChildren(...data.events.map(a=>el('p',new Date(a.t).toLocaleString()+' · '+a.text+' · '+a.delivery)))
 }
}
function command(m){
 if(local){
  if(!connected)return $('message').textContent='Reconnect first'
  socket.send(JSON.stringify(m));return
 }
 if(m.action==='add')data.rules.push({...m,id:crypto.randomUUID(),created:Date.now()})
 if(m.action==='remove')data.rules=data.rules.filter(r=>r.id!==m.id)
 draw()
}
$('form').onsubmit=e=>{
 e.preventDefault()
 const price=Number($('level').value),s=$('symbol').value
 if(!(price>0&&Number.isFinite(price)&&s))return
 $('message').textContent=''
 command({action:'add',s,price,side:$('side').value})
 $('level').value=''
}
function connect(){
 const url=local?(location.protocol==='https:'?'wss://':'ws://')+location.host+'/stream':'wss://data-stream.binance.vision/stream?streams=btcusdt@trade/ethusdt@trade/solusdt@trade'
 socket=new WebSocket(url)
 socket.onopen=()=>{connected=true;$('status').textContent='Connected · waiting for trades'}
 socket.onclose=()=>{connected=false;$('status').textContent='Disconnected · retrying';setTimeout(connect,5000)}
 socket.onmessage=e=>{
  const r=JSON.parse(e.data)
  if(local){
   if(r.error){$('message').textContent=r.error;return}
   data=r
   $('status').textContent=Object.entries(r.status).map(([k,v])=>k+' · '+v).join('   /   ')+(r.telegram?' / Telegram configured':'')
   return
  }
  const {s,T:t,p:raw}=r.data,p=Number(raw),age=Date.now()-t
  if(!Number.isFinite(p)||p<=0||t<data.prices[s]?.t)return
  data.prices[s]={s,p,t}
  $('status').textContent='Binance WebSocket · USDT'
  for(const a of data.rules)if(!a.triggered&&t>=a.created&&age>=-5000&&age<30000&&s===a.s&&(a.side==='above'?p>=a.price:p<=a.price)){
   a.triggered=t
   const text=s+' '+p+' · '+a.side+' '+a.price
   data.events.unshift({text,t,delivery:'Browser'});data.events=data.events.slice(0,40)
   if(window.Notification?.permission==='granted')try{new Notification(text)}catch{}
  }
 }
}
$('push').onclick=async()=>{
 try{
  if(await Notification.requestPermission()!=='granted')throw Error()
  if(local){
   await navigator.serviceWorker.register('/push.js')
   const reg=await navigator.serviceWorker.ready
   const sub=await reg.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:data.pushKey})
   command({action:'push',sub})
  }
  $('message').textContent=local?'Push subscription requested.':'Browser notifications enabled while running.'
 }catch{$('message').textContent='Notifications unavailable. Check permission and browser support.'}
}
const byCoin=async(path,params)=>{
 const r=await fetch('https://www.deribit.com/api/v2/public/'+path+'?'+new URLSearchParams(params),{signal:AbortSignal.timeout(10000)})
 if(!r.ok)throw Error()
 return (await r.json()).result
}
const api=async(params)=>{
 const r=await fetch('/chain?'+new URLSearchParams(params),{signal:AbortSignal.timeout(12000)})
 if(!r.ok)throw Error()
 return r.json()
}
let version=0,busy=false,deribit,paint,lastTick=0
function render(rows){
  $('chain').replaceChildren(...rows.map(row=>{
   const tr=el('tr','')
   for(const v of row)tr.append(el('td',v==null?'—':Number.isFinite(v)?Number(v.toPrecision(7)):v))
   if(row[1]==='Put')tr.children[1].className='put'
   return tr
  }))
}
async function chain(reset=false){
 const id=++version,coin=$('under').value,india=coin.includes('NIFTY'),expiry=$('expiry')
 busy=true;clearInterval(paint);deribit?.close();deribit=null;lastTick=0
 const note=s=>{if(id===version)$('chainStatus').textContent=s}
 if(reset){expiry.replaceChildren();$('chain').replaceChildren()}
 note('Requesting '+coin+' snapshot…')
 try{
  if(india&&!local){note('Open the private desk with Upstox connected for Indian chains.');return}
  let rows,spot,time,missing=0
  if(india){
   if(!expiry.value){
    const {dates}=await api({index:coin})
    if(version!==id)return
    expiry.replaceChildren(...dates.map(x=>new Option(x,x)))
   }
   if(!expiry.value)throw Error()
   const c=await api({index:coin,expiry:expiry.value})
   rows=c.rows;spot=c.spot;time=c.time
  }else{
   const all=await byCoin('get_book_summary_by_currency',{currency:coin,kind:'option'})
   if(version!==id)return
   const parts=a=>a.instrument_name.split('-')
   const stamp=s=>Date.parse(s.slice(0,-5)+' '+s.slice(-5,-2)+' 20'+s.slice(-2)+' 08:00 UTC')
   const dates=[...new Set(all.map(a=>parts(a)[1]))].filter(x=>stamp(x)>Date.now()).sort((a,b)=>stamp(a)-stamp(b))
   const old=expiry.value
   expiry.replaceChildren(...dates.map(d=>new Option(d,d)))
   if(dates.includes(old))expiry.value=old
   const day=all.filter(a=>parts(a)[1]===expiry.value)
   spot=day.find(a=>a.underlying_price)?.underlying_price
   if(!spot)throw Error()
   const strikes=[...new Set(day.map(a=>+parts(a)[2]))].sort((a,b)=>Math.abs(a-spot)-Math.abs(b-spot)).slice(0,5)
   const selected=day.filter(a=>strikes.includes(+parts(a)[2])).sort((a,b)=>+parts(a)[2]-parts(b)[2]||a.instrument_name.localeCompare(b.instrument_name))
   if(!selected.length)throw Error()
   const ticks=new Map()
   const w=new WebSocket('wss://www.deribit.com/ws/api/v2')
   deribit=w
   const channels=selected.map(a=>'ticker.'+a.instrument_name+'.100ms')
   w.onopen=()=>w.send(JSON.stringify({jsonrpc:'2.0',id:1,method:'public/subscribe',params:{channels}}))
   w.onmessage=event=>{
    if(id!==version)return
    const m=JSON.parse(event.data)
    if(m.error){w.close();return}
    const v=m.params?.data
    if(v?.instrument_name){ticks.set(v.instrument_name,v);lastTick=Date.now()}
   }
   const since=Date.now()
   paint=setInterval(()=>{
    if(version!==id)return
    const ready=w.readyState===1
    const fresh=lastTick>Date.now()-15000
    const data=selected.map(a=>{
     const [,,k,side]=parts(a),v=ticks.get(a.instrument_name)
     const pair=[k,side==='C'?'Call':'Put']
     if(!v)return [...pair,a.last,a.bid_price,a.ask_price,a.open_interest,a.mark_iv,null,null,null,null]
     const g=v.greeks||{}
     return [...pair,v.last_price,v.best_bid_price,v.best_ask_price,v.open_interest,v.mark_iv,g.delta,g.gamma,g.theta,g.vega]
    })
    const v=[...ticks.values()].sort((a,b)=>b.timestamp-a.timestamp)[0]
    render(data)
    note('Deribit · '+(ready&&fresh?'Streaming':'Waiting / stale')+' · '+ticks.size+'/'+selected.length+' contracts · Underlying '+(v?.underlying_price??spot)+' · '+(v?new Date(v.timestamp).toLocaleTimeString():'Snapshot'))
    if(!document.hidden&&Date.now()-since>15000&&(!ready||!fresh))chain()
   },1000)
   return
  }
  if(version!==id)return
  if(!rows?.length)throw Error()
  render(rows)
  note((india?'Upstox · spot ':'Deribit · underlying ')+(spot??'—')+' · '+(time?new Date(time).toLocaleString():'Time unavailable')+(missing?' · Partial data':'')+(india?' · Retrieval time':''))
 }catch{
  if(version===id)$('chain').replaceChildren()
  note(india?'Upstox unavailable. Check token, expiry and access.':'Deribit unavailable. Retry later.')
 }finally{if(id===version)busy=false}
}
$('under').onchange=()=>chain(true)
$('expiry').onchange=()=>{$('chain').replaceChildren();chain()}
$('refresh').onclick=()=>chain()
setInterval(()=>{if(!document.hidden&&!busy&&(!deribit||Date.now()-lastTick>15000))chain()},30000)
setInterval(draw,500);draw();connect();chain(true)
