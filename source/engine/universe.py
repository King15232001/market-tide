from feeds import *
groups={
'Indices':'^GSPC ^DJI ^IXIC ^VIX ^NSEI ^NSEBANK ^BSESN ^HSI ^FTSE ^N225 ^GDAXI ^FCHI ^AXJO ^KS11 ^GSPTSE ^BVSP ^STOXX50E ^RUT ^TNX',
'Funds':'SPY QQQ DIA IWM VTI ITOT VT EEM INDA GLD TLT HYG LQD XLF VOO XLE XLK ARKK SMH SLV IAU BITO IBIT ETHA',
'Commodities':'GC=F SI=F HG=F CL=F BZ=F NG=F PL=F ZC=F ZW=F ZS=F KC=F CT=F PA=F',
'FX':'INR=X EURUSD=X GBPUSD=X AUDUSD=X JPY=X CHF=X CAD=X CNY=X EURINR=X GBPINR=X MXN=X NZDUSD=X DX-Y.NYB',
'Global':'7203.T 6758.T 9984.T 8306.T 005930.KS 000660.KS 0700.HK 9988.HK 3690.HK 2330.TW 2317.TW ASML.AS SAP.DE SIE.DE ALV.DE VOW3.DE MC.PA OR.PA TTE.PA AIR.PA RY.TO SHOP.TO BHP.AX CBA.AX SHEL.L HSBA.L AZN.L ULVR.L NESN.SW ROG.SW 600519.SS 601398.SS 000001.SZ TSM BABA NVO SONY TM HDB INFY IBN WIT PBR VALE D05.SI',
'US':'AAPL MSFT TSLA NVDA AMZN GOOGL META JPM V BRK-B NFLX COIN MSTR AMD GME PLTR INTC SOFI RIVN HOOD ARM TSM'}
def instruments(full=True):
    output={s:k for k,text in groups.items() for s in text.split()}
    if full:
        try:
            constituents=csv.DictReader(io.StringIO(fetch('constituents.csv','https://raw.githubusercontent.com/datasets/s-and-p-500-companies/main/data/constituents.csv',86400,'csv').decode('utf8')))
            for r in constituents:output[r['Symbol'].replace('.','-')]='US'
        except Exception as e:print('S&P list unavailable',str(e)[:90])
    return output
if __name__=='__main__':
    bulk([('chart',s) for s in instruments()])


