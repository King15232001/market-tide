"""Read-only personal research feeds. Never send these cache files to the public app."""
import urllib.request as net, urllib.parse as url, json, csv, io, zipfile, time
from datetime import date,datetime,timedelta,timezone
from pathlib import Path
import concurrent.futures as pool
import os, re, math
UTC=timezone.utc
TODAY=datetime.now(UTC).date()
CACHE=Path(os.environ.get("MT_CACHE","cache"))
CACHE.mkdir(exist_ok=True,parents=True)
def fetch(key,uri,ttl,kind='json'):
    file=CACHE/key
    if file.exists() and time.time()-file.stat().st_mtime<ttl:
        data=file.read_bytes()
    else:
        req=net.Request(uri,headers={'User-Agent':'MarketDash/1.0'})
        with net.urlopen(req,timeout=18) as resp:
            data=resp.read()
        if kind=='json':json.loads(data)
        if kind=='zip':zipfile.ZipFile(io.BytesIO(data)).close()
        temp=file.with_suffix('.tmp')
        temp.write_bytes(data)
        temp.replace(file)
    return json.loads(data) if kind=='json' else data
def report(day,segment):
    name=f'BhavCopy_NSE_{segment}_0_0_0_{day:%Y%m%d}_F_0000.csv.zip'
    b=fetch(name,'https://nsearchives.nseindia.com/content/'+segment.lower()+'/'+name,120*86400,'zip')
    with zipfile.ZipFile(io.BytesIO(b)) as z:
        with z.open(z.namelist()[0]) as f:
            for row in csv.DictReader(io.TextIOWrapper(f,encoding='utf-8-sig',errors='replace')):
                if row['TradDt']==str(day):yield row
def candles(s):
    return fetch(s+'.json','https://data-api.binance.vision/api/v3/klines?symbol='+url.quote(s)+'&interval=1d&limit=366',1800)
def coins():
    rows=fetch('pairs.json','https://data-api.binance.vision/api/v3/ticker/24hr',900)
    return sorted([r['symbol'] for r in rows if re.fullmatch('[A-Z0-9]+USDT',r['symbol']) and float(r['quoteVolume'])>0],key=lambda s:next(-float(r['quoteVolume']) for r in rows if r['symbol']==s))
def chart(s):
    assert re.fullmatch(r'[A-Z0-9.^=&_-]{1,25}',s)
    name='daily-'+url.quote(s,safe='')+'.json'
    r=fetch(name,'https://query1.finance.yahoo.com/v8/finance/chart/'+url.quote(s,safe='')+'?interval=1d&range=2y',3600)['chart']['result'][0]
    return r
def days(count):
    return [TODAY-timedelta(days=i) for i in range(count) if (TODAY-timedelta(days=i)).weekday()<5]
def warm(task):
    group,x=task
    try:
        if group in ('CM','FO'):next(report(x,group))
        if group=='crypto':candles(x)
        if group=='chart':chart(x)
    except Exception as e:
        return str(e)[:60]
    finally:time.sleep(.35)
    return 'ok'
def bulk(tasks,workers=2):
    from collections import Counter
    counter=Counter()
    with pool.ThreadPoolExecutor(workers) as ex:
        for i,result in enumerate(ex.map(warm,tasks)):
            counter[result]+=1
            if i%80==20:print(tasks[0][0],i,dict(counter),flush=True)
    print(tasks[0][0],len(tasks),dict(counter),flush=True)
if __name__=='__main__':
    import sys
    if sys.argv[1]=='nse':bulk([(g,d) for d in days(int(sys.argv[2])) for g in ['CM','FO']])
    if sys.argv[1]=='crypto':bulk([('crypto',s) for s in coins()],3)
    if sys.argv[1]=='chart':bulk([('chart',s) for s in sys.argv[2:]])

