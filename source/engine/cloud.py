"""Small scheduled research run. Logs contain coverage, never personal positions."""
from analyse import *
import html
def cloud():
    # Cache overlap on the runner. Avoid retry loops when upstream is unavailable.
    recent=days(55)
    for seg in ('CM','FO'):
        ok=False
        for dt in recent[:4]:
            try: next(report(dt,seg));ok=True;break
            except Exception:continue
        if ok:bulk([(seg,d) for d in recent])
    try:
        top=coins()[:25];bulk([('crypto',s) for s in top])
    except Exception:print('Binance feed unavailable here')
    bulk([('chart',s) for s in instruments(False)],3)
    data=build(True,True)
    if len(data['assets'])==0:raise RuntimeError('No prices. Check provider availability.')
    text=['# Market Tide • private snapshot','As of '+data['created']+' UTC. End-of-day data only.','',
    'Download **research** below, unzip it and import research.json in [Market Tide](https://king15232001.github.io/market-tide/).',
    '','|Group|Instruments shown|Tests|Hits|','|---|---:|---:|---:|']
    for g,v in data['summary'].items():text.append(f"|{g}|{v.get('shown',0)}|{v.get('tests',0)}|{v.get('correct',0)}|")
    text+=['','### Closing moves to review','Absolute daily change of at least 3% among selected liquid benchmarks. These are delayed observations, not trade instructions.']
    for e in data['assets']:
        if e['s'] not in {'RELIANCE','TCS','HDFCBANK','INFY','^NSEI','^GSPC','BTCUSDT','ETHUSDT','AAPL','TSLA','NVDA','GC=F','CL=F'} or len(e['v'])<2:continue
        change=pct(e['v'][-1][-1],e['v'][-2][-1])
        if abs(change)>=3:text.append(f"- {e['s']} {change:+.2f}% on {e['date']}")
    text+=['','Missing feeds: '+(', '.join(sorted({'India','Options','Futures','Crypto','US','Indices','FX','Global','Commodities','Funds'}-data['summary'].keys())) or 'none by category')+'. This scheduled run covers a subset. Consult the timestamp for each instrument.']
    if 'GITHUB_STEP_SUMMARY' in os.environ:Path(os.environ['GITHUB_STEP_SUMMARY']).write_text('\n'.join(text),encoding='utf8')
if __name__=='__main__':cloud()
