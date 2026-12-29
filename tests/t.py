import re,sys,json,subprocess,urllib.request,urllib.parse,http.cookiejar,time,html
P=int(sys.argv[1]) if len(sys.argv)>1 else 8101; DB=f'seam{P}'; U=f'http://127.0.0.1:{P}'; ok=bad=0
def ck(n,c,x=''):
    global ok,bad
    if c: ok+=1
    else: bad+=1; print('FAIL',n,str(x)[:300])
class NR(urllib.request.HTTPRedirectHandler):
    def redirect_request(s,*a): return None
class W:
    def __init__(s): s.o=urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPCookieProcessor(http.cookiejar.CookieJar()),NR); s.t=''
    def r(s,p,d=None,h={}):
        if d is not None: d=urllib.parse.urlencode({'_t':s.t,**d}).encode()
        try: x=s.o.open(urllib.request.Request(U+p,d,h),timeout=30)
        except urllib.error.HTTPError as e: x=e
        b=x.read().decode('utf8','replace'); m=re.search(r'name="_t" value="(\w+)"',b); s.t=m[1] if m else s.t; s.h=x.headers; return x.status,b
def sql(q): return subprocess.run(['mariadb','-S','/tmp/seamdb/s.sock',DB,'-N','-e',q],capture_output=True,text=True).stdout.strip()
subprocess.run(['bash',__import__('os').path.join(__import__('os').path.dirname(__import__('os').path.abspath(__file__)),'up.sh'),str(P),DB],check=True)
a=W(); g=lambda p,w=None:json.loads((w or a).r(p)[1])
ck('api before install',a.r('/api/config')[0]==503); ck('install page','install karein' in a.r('/')[1])
F=dict(name=DB,user='sm',dbpass='smpass',host='127.0.0.1:3399',email='a@x.pk',**{'pass':'lambi-chabi-9'})
F['host']='127.0.0.1;port=3399'; ck('host injection refused','theek likhein' in a.r('/',F)[1])
F['host']='localhost'; ck('short pass','10 huroof' in a.r('/',{**F,'pass':'abc'})[1]); ck('bad db','rabta nahi' in a.r('/',{**F,'dbpass':'no'})[1])
s,b=a.r('/',F); ck('install',s==303,b[-600:]); ck('config closed',a.r('/storage/config.php')[0]==403 and a.r('/app/core.php')[0]==403)
ck('admin needs login',a.r('/matches')[0]==303); a.r('/login'); ck('wrong pass','ghalat' in a.r('/login',{'email':'a@x.pk','pass':'zzz'})[1]); ck('login',a.r('/login',{'email':'a@x.pk','pass':'lambi-chabi-9'})[0]==303)
s,b=a.r('/'); ck('dash',s==200 and 'farzi scores' in b)
bs=W(); ck('csrf',bs.r('/login',{'_t':'x','email':'a','pass':'b'})[0]==419)
# api
L=g('/api/matches'); ms=L['matches']; ck('live list',len(ms)>=2,len(ms)); 
for m in ms:
    f=g('/api/match/'+m['id'])['match']; ck('full '+m['id'],f['home']['n']==m['home']['n'])
    for i in f['inn']:
        if i['balls'] and f['lim']:
            t=sum(x['r'] for x in i['balls']); w=sum(x['k']=='wicket' for x in i['balls']); ck('balls add up',t==i['r'] and w==(i['w'] or 0),(t,i['r'],w,i['w'])); ck('bat sum',sum(x['r'] for x in i['bat'])+i['ext']['n']==i['r']); ck('order',i['balls'][0]['o']=='0.1',i['balls'][0]); ck('bowl sum',sum(x['r'] for x in i['bowl'])==i['r']); ck('fow',len(i['fow'])==i['w'])
q=[m for m in g('/api/matches?when=all')['matches']]; ck('all',len(q)>20,len(q))
fc=[m for m in q if m['type']=='First-class' and m['inn']]; ck('fc 3 innings',fc and [(i['side'],i['n']) for i in fc[0]['inn']]==[('home',1),('away',1),('home',2)],fc[:1]); ck('fc live balls',len(g('/api/match/'+fc[0]['id'])['match']['inn'][2]['balls'])==60)
n=g('/api/matches?when=next')['matches']; ck('next sorted',[x['at'] for x in n]==sorted(x['at'] for x in n) and len(n)>8); d=g('/api/matches?when=done')['matches']; ck('done',len(d)>=6 and all(x['st'] in('done','off') for x in d))
ck('team',all('Pakistan' in x['home']['n']+x['away']['n'] for x in g('/api/matches?when=all&team=Pakistan')['matches'])); ck('like escaped',g('/api/matches?when=all&team=%25')['matches']==[]); ck('search',len(g('/api/matches?when=all&q=quaid')['matches'])>=2)
ck('ids',len(g(f"/api/matches?when=ids&ids={ms[0]['id']},9999,'%3B")['matches'])==1); ck('cat',all(x['cat']=='pakistan' for x in g('/api/matches?when=all&cat=pakistan')['matches'])); ck('women',all(x['grp']=='women' for x in g('/api/matches?when=all&grp=women')['matches']))
lg=g('/api/leagues')['leagues']; ck('leagues',[x['s'] for x in lg][:3]==['PSL','IPL','BBL'],[x['s'] for x in lg]); st=g('/api/standings/14846')['rows']; ck('standings',len(st)==8 and st[0]['t']=='Lahore Whites'); ck('404',a.r('/api/match/none')[0]==404 and a.r('/api/zzz')[0]==404); ck('post refused',a.r('/api/matches',{'a':1})[0]==405)
a.r('/api/leagues'); e=a.h['ETag']; ck('etag',a.r('/api/leagues',h={'If-None-Match':e})[0]==304); ck('array param',a.r('/api/matches?q[]=1&when[]=2')[0]==200)
# admin
a.r('/matches'); mid=ms[-1]['id']; a.r('/matches?when=live',{'id':mid,'do':'top'}); ck('featured first',g('/api/matches')['matches'][0]['id']==mid); a.r('/matches',{'id':mid,'do':'note','note':'<b>Barish</b>'}); ck('note',g('/api/match/'+mid)['match']['info']=='<b>Barish</b>'); ck('note escaped','&lt;b&gt;Barish' in a.r('/matches')[1] and '<b>Barish' not in a.r('/matches')[1])
a.r('/matches',{'id':mid,'do':'hide'}); ck('hidden',a.r('/api/match/'+mid)[0]==404); a.r('/matches',{'id':mid,'do':'hide'})
a.r('/leagues'); a.r('/leagues',{'id':'729','name':'PSL Test','short':'PSL','cat':'league','sort':'10'}); a.r('/',{}); ck('edited league survives a sync',any(x['n']=='PSL Test' for x in g('/api/leagues')['leagues'])); a.r('/leagues',{'id':'729','do':'toggle'}); ck('league off',not any(x['id']=='729' for x in g('/api/leagues')['leagues']))
a.r('/settings'); a.r('/settings',{'mode':'live','data_tz':'UTC','poll':'15','daily_limit':'8000','app_name':'X'}); ck('live without key refused',sql("select v from settings where k='mode'") in('','sample')); a.r('/settings',{'mode':'sample','data_tz':'Mars','poll':'15'}); ck('bad tz','Timezone' in a.r('/settings')[1])
a.r('/settings',{'mode':'live','api_key':'SECRETKEY1234','data_tz':'Asia/Karachi','poll':'15','daily_limit':'8000','app_name':'Seamline'}); b=a.r('/settings')[1]; ck('key masked','SECRETKEY' not in b and '1234' in b); ck('mode switch clears',sql('select count(*) from matches')=='0')
a.r('/',{}); b=a.r('/')[1]; ck('provider error shown, no key','flash bad' in b and 'SECRETKEY' not in b,b[-900:]); ck('usage counted',int(sql('select n from usage_days') or 0)>=1); ck('api still answers',g('/api/matches')['matches']==[])
a.r('/settings',{'mode':'sample','data_tz':'UTC','poll':'15','daily_limit':'8000','season':'Cup, 2027-01-05, 2027-02-01'}); ck('season',g('/api/config')['season']==[{'n':'Cup','from':'2027-01-05','to':'2027-02-01'}]); a.r('/settings',{'mode':'sample','data_tz':'UTC','poll':'15','daily_limit':'8000','season':'bad line'}); ck('season bad kept out',g('/api/config')['season'][0]['n']=='Cup')
log=open(f'/tmp/seam_{P}/storage/error.log').read() if subprocess.run(['test','-f',f'/tmp/seam_{P}/storage/error.log']).returncode==0 else ''; ck('no key in log','SECRETKEY' not in log); ck('no php errors',not re.search('PHP|Uncaught',log),log[-500:])
a.r('/settings',{'mode':'sample','data_tz':'UTC','poll':'5','daily_limit':'8000'})
t=time.time(); r=subprocess.run(['timeout','9','php','-d','pdo_mysql.default_socket=/tmp/seamdb/s.sock',f'/tmp/seam_{P}/cron.php'],capture_output=True,text=True); ck('cron fills',int(sql('select count(*) from matches'))>20,r.stdout+r.stderr); ck('cron over web hidden',a.r('/cron.php')[0]==404)
z=W(); z.r('/login'); 
for i in range(9): c,b=z.r('/login',{'email':'q@x.pk','pass':'n'})
ck('login limited','Bohat' in b)
a.r('/settings',{'do':'pass','old':'lambi-chabi-9','new':'nayi-chabi-77'}); ck('pass change keeps me',a.r('/')[0]==200)
import os
if os.environ.get('FIX'):
    d=os.environ['FIX']; os.makedirs(d,exist_ok=True); allm=g('/api/matches?when=all')
    lv=[m for m in allm['matches'] if m['lim']==20 and len(m['inn'])==2][0]['id']
    for n,u in {'matches':'/api/matches?when=all','match':'/api/match/'+lv,'fc':'/api/match/9005','leagues':'/api/leagues','standings':'/api/standings/14846','config':'/api/config'}.items(): json.dump(g(u),open(f'{d}/{n}.json','w'),ensure_ascii=False)
print('ok',ok,'bad',bad); sys.exit(bad>0)
