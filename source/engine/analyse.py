"""Build a private snapshot. All forecasts are fixed before the session under test."""
from universe import *
from collections import defaultdict, Counter
from statistics import stdev
from xml.etree import ElementTree as ET
import sys
OUT=Path(os.getenv('MT_OUT','private'))
OUT.mkdir(exist_ok=True,parents=True)
def profile(bars):
    # session ordinal, ISO date, open, high, low, close, trades, previous close
    recent=bars[-61:]
    tests=[]
    for i in range(max(5,len(bars)-61),len(bars)-1):
        prev,cur,nxt=bars[i-5],bars[i],bars[i+1]
        if nxt[0]-prev[0]!=6 or cur[6]<10 or nxt[6]<1:continue
        if (nxt[1]-prev[1]).days>13:continue
        # Do not score across a split, correction or other major discontinuity.
        if any(b[7] and abs(b[7]/a[5]-1)>.02 for a,b in zip(bars[i-5:i+1],bars[i-4:i+2])):continue
        change=cur[5]/prev[5]-1
        if abs(change)<1e-8:continue
        up=change>0
        move=nxt[5]/nxt[2]-1
        tests.append((nxt[1],int((move>0 and up) or (move<0 and not up)),int(move>0),int(up),int(move==0)))
    return tests
def metrics(tests):
    return [len(tests)]+[sum(t[j] for t in tests) for j in range(1,5)]
def inputs(day,o,h,l,c,num,prev=0,idx=0):
    try:
        vals=list(map(float,[o,h,l,c]))
        if not all(math.isfinite(x) and x>0 for x in vals) or not(vals[2]<=min(vals[0],vals[3])<=max(vals[0],vals[3])<=vals[1]):return
        if not float(num)>0:return
        return (idx,day,*vals,int(num),float(prev or 0))
    except (TypeError,ValueError):return
def pct(a,b):return round(100*(a/b-1),3) if b else 0
def build(quick=False,offline=False):
    assets=[];summary=defaultdict(Counter);results=[];problems=[];session=defaultdict(Counter)
    def record(group,key,title,ccy,bars,source,keep=True,extra=None):
        if not bars:return
        counts=summary[group]
        counts['seen']+=1
        tests=profile(bars)
        if tests:
            stats=metrics(tests)
            counts.update(dict(zip(['tests','correct','up','signalsUp','flat'],stats)))
            counts['tested']+=1
            results.append([group,key,str(tests[0][0]),str(tests[-1][0]),*stats])
            for day,win,up,_,_ in tests:
                session[(group,str(day))].update(n=1,right=win,up=up)
        else:stats=[0]*5
        if not keep:return
        last=bars[-1]
        series=bars[-100:]
        entry={'s':key,'n':title,'g':group,'currency':ccy,'src':source,'date':str(last[1]),'stats':stats,
            'v':[[b[1].isoformat(),*[float('%.9g'%x) for x in b[2:6]]] for b in series]}
        if extra:entry.update(extra)
        assets.append(entry);counts['shown']+=1
    for seg in ('CM','FO'):
        maps=defaultdict(list);details={};dates=[]
        period=days(55 if quick else 162)
        for dt in reversed(period):
            if offline and not list(CACHE.glob(f'BhavCopy_NSE_{seg}*{dt:%Y%m%d}*.zip')):continue
            try:
                rows=report(dt,seg)
                for row in rows:
                    if not dates or dates[-1]!=dt:dates.append(dt)
                    if seg=='CM' and row['SctySrs'] not in ('EQ','BE','SM','ST'):continue
                    if seg=='FO' and row['FinInstrmTp'] not in ('STO','IDO','STF','IDF'):continue
                    if row['TtlNbOfTxsExctd'] in ('','0'):continue
                    b=inputs(dt,*[row[x] for x in ['OpnPric','HghPric','LwPric','ClsPric','TtlNbOfTxsExctd','PrvsClsgPric']],idx=len(dates))
                    if not b:continue
                    symbol=row['TckrSymb']
                    if seg=='CM':
                        ident=row['ISIN'] or symbol;details[ident]=('India',symbol,row['FinInstrmNm'],{})
                    else:
                        expiry=row['FininstrmActlXpryDt'] or row['XpryDt']
                        strike=row['StrkPric'];cp=row['OptnTp']
                        ident=(symbol,expiry,strike,cp)
                        name=' '.join([x for x in [symbol,expiry,strike,cp] if x])
                        details[ident]=('Options' if cp else 'Futures',name,symbol+(' call' if cp=='CE' else ' put' if cp=='PE' else ' future'),dict(under=symbol,expiry=expiry,side=cp,strike=strike,lot=row['NewBrdLotQty'],oi=row['OpnIntrst']))
                    hist=maps[ident]
                    if not hist or hist[-1][1]!=dt:hist.append(b)
                    elif hist[-1][6]<b[6]:hist[-1]=b
            except Exception as e:
                if '404' not in str(e):problems.append([seg,str(dt),str(e)[:90]])
        print(seg,'sessions',len(dates), 'series',len(maps),flush=True)
        while maps:
            k,h=maps.popitem();g,s,n,ex=details.pop(k)
            record(g,s,n,'INR',h,'NSE bhavcopy',h[-1][1]==dates[-1],ex)
    try: universe=coins()
    except Exception as e:universe=[];problems.append(['crypto','list',str(e)[:80]])
    for sym in universe[:25] if quick else universe:
        try:
            if offline and not (CACHE/(sym+'.json')).exists():continue
            series=[]
            for r in candles(sym):
                dt=datetime.fromtimestamp(r[0]/1000,UTC).date()
                if dt>=TODAY:continue
                b=inputs(dt,*r[1:5],r[8],idx=dt.toordinal())
                if b:series.append(b)
            record('Crypto',sym,sym[:-4]+' / USDT','USDT',series,'Binance spot')
        except Exception as e:problems.append(['crypto',sym,str(e)[:80]])
    for sym,group in instruments(not quick).items():
        try:
            file=CACHE/('daily-'+url.quote(sym,safe='')+'.json')
            if offline and not file.exists():continue
            r=chart(sym);meta=r['meta'];q=r['indicators']['quote'][0]
            series=[]
            # Providers may include both a daily bar and a final quote on the same date.
            duplicates=0
            for i,ts in enumerate(r['timestamp']):
                day=datetime.fromtimestamp(ts+meta.get('gmtoffset',0),UTC).date()
                if day>=TODAY:continue
                repeat=bool(series and series[-1][1]==day)
                if repeat:duplicates+=1
                b=inputs(day,*[q[v][i] for v in ('open','high','low','close')],100,idx=i-duplicates)
                if repeat and b:series.pop()
                if b:series.append(b)
            record(group,sym,meta.get('shortName') or meta.get('longName') or sym,meta.get('currency') or '',series,'Yahoo Finance daily')
        except Exception as e:problems.append([group,sym,str(e)[:80]])
    def table(name,head,lines):
        with (OUT/name).open('w',newline='',encoding='utf-8') as f:
            w=csv.writer(f);w.writerow(head.split(','))
            for row in lines:w.writerow([("'"+v) if isinstance(v,str) and v.startswith(('=','-','+','@')) else v for v in row])
    table('instruments.csv','group,symbol,first,last,tests,correct,up_baseline,up_predictions,flat',sorted(results))
    table('sessions.csv','group,date,tests,correct,up_baseline',[[g,d,c['n'],c['right'],c['up']] for (g,d),c in sorted(session.items())])
    table('unavailable.csv','group,symbol,reason',problems)
    news=stories()
    reportdata=dict(created=datetime.now(UTC).isoformat(),assets=assets,summary=summary,news=news,errors=len(problems))
    (OUT/'research.json').write_text(json.dumps(reportdata,ensure_ascii=False,separators=(',',':'),allow_nan=False),encoding='utf8')
    print(len(assets),'instruments,',len(news),'stories,',len(problems),'missing or failed requests',dict(summary),flush=True)
    return reportdata
def stories():
    headlines=[]
    for title,uri in [('RBI','https://rbi.org.in/pressreleases_rss.xml'),('Fed','https://www.federalreserve.gov/feeds/press_monetary.xml'),('ECB','https://www.ecb.europa.eu/rss/press.html'),('CoinDesk','https://www.coindesk.com/arc/outboundfeeds/rss/')]:
        try:
            feed=ET.fromstring(fetch(title+'.rss',uri,900,'xml'))
            for item in feed.iter():
                if item.tag.split('}')[-1]!='item':continue
                rec={v.tag.split('}')[-1]:v.text for v in item}
                link=(rec.get('link') or '').strip()
                if link.startswith('https://') and rec.get('title'):
                    headlines.append([title,rec['title'].strip(),link,rec.get('pubDate') or rec.get('date') or ''])
                if sum(1 for n in headlines if n[0]==title)>=10:break
        except Exception as e:print(title,str(e)[:80])
    return headlines
if __name__=='__main__':build('--quick' in sys.argv,'--offline' in sys.argv)

