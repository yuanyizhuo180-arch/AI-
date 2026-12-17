param([Parameter(Mandatory)][string]$Root,[Parameter(Mandatory)][string]$InputFile,[string]$Archive,[switch]$Extract)
$ErrorActionPreference='Stop'
$engine=@'
from pathlib import Path
import sys,json,re,hashlib,tempfile,os,email,email.policy,base64,html,fcntl
from datetime import datetime,timezone,timedelta
from urllib.parse import urlsplit
from html.parser import HTMLParser
root,src,assets=map(Path,sys.argv[1:4])
archive=Path(sys.argv[4]) if sys.argv[4] else Path.home()/'Desktop'/'AI 订阅网页报告'
now=datetime.now(timezone(timedelta(hours=8)))
def dump(x):return json.dumps(x,ensure_ascii=False,indent=2)
def digest(x):return hashlib.sha256(x.encode()).hexdigest()
def read(p,default):
 return json.loads(p.read_text()) if p.exists() else default
def write(p,text):
 p.parent.mkdir(parents=True,exist_ok=True)
 with tempfile.NamedTemporaryFile('w',dir=p.parent,delete=False,encoding='utf8') as f:f.write(text)
 os.replace(f.name,p)
 if p.read_text()!=text:raise IOError(p)
class Plain(HTMLParser):
 def __init__(self):
  super().__init__();self.skip=0;self.result=[]
 def handle_starttag(self,t,attrs):
  if t in ('script','style','head'):self.skip+=1
  if t in ('p','br','li','div','h1','h2'):self.result.append('\n')
  if t=='a' and not self.skip:
   u=dict(attrs).get('href') or ''
   if u.startswith('https://') and not re.search('unsubscribe|token|/redirect/',u,re.I):self.result.append(' '+u+' ')
 def handle_endtag(self,t):
  if t in ('script','style','head'):self.skip=max(0,self.skip-1)
 def handle_data(self,d):
  if not self.skip:self.result.append(d)
def parse(raw,path):
 m=email.message_from_bytes(raw,policy=email.policy.default)
 if not m['Subject'] and not m.is_multipart():m=email.message_from_bytes(base64.b64decode(m.get_payload()),policy=email.policy.default)
 b=m.get_body(('plain','html'))
 if b:
  body=b.get_content()
  if b.get_content_type()=='text/html':
   h=Plain();h.feed(body);body=''.join(h.result)
  if body.strip():yield dict(part=path,subject=str(m['Subject'] or ''),sender=str(m['From'] or ''),sent=str(m['Date'] or ''),source_id=str(m['Message-ID'] or digest(body)),link=str(m['List-Post'] or m['x-newsletter'] or '').strip(' <>'),body=body)
 for i,x in enumerate(m.iter_attachments()):
  if x.get_content_type()=='message/rfc822' or (x.get_filename() or '').lower().endswith('.eml'):
   data=x.get_payload()[0].as_bytes() if x.is_multipart() else x.get_payload(decode=True)
   yield from parse(data,path+'.'+str(i))
if sys.argv[5]=='True':
 raw=src.read_bytes()
 if src.suffix=='.b64':raw=base64.urlsafe_b64decode(raw+b'===')
 rows=list(parse(raw,'0'))
 if not rows:raise ValueError('未提取到正文，请记录重试')
 print(dump(rows));sys.exit()
batch=json.loads(src.read_text())
topics=read(assets/'topics.json',[])
root.mkdir(parents=True,exist_ok=True)
lock=open(root/'.newsletter.lock','a')
fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
db=root/'articles.json';data=root/'data'
old=read(db,[]);seen=read(data/'processed.json',{})
pending=read(data/'pending.json',{})
new=[];errors=[];duplicates=0
def url(u):
 v=urlsplit(u)
 return v.scheme=='https' and v.hostname and not v.username
def key(u):return u.split('?utm_')[0].rstrip('/')
urls={key(a['original_url']) for a in old if a.get('original_url')}
def fingerprint(a):
 return digest(re.sub(r'\s+','',''.join(x['en']+x['zh'] for x in a['sections'])).lower())
hashes={fingerprint(a) for a in old}
for item in batch['items']:
 mid=item['email_message_id'];sid=item['source_id'];part=item['part']
 uid=digest(sid+'|'+part)
 record=dict(email_message_id=mid,source_id=sid,part=part)
 if uid in seen:
  duplicates+=1;continue
 if item.get('skip_reason'):
  seen[uid]=dict(record,skip=item['skip_reason']);pending.pop(uid,None);continue
 try:
  if item.get('failure'):raise ValueError(item['failure'])
  a=item['article']
  for k in 'title_en title_zh newsletter_name category summary_en summary_zh takeaways_en takeaways_zh sections evidence_status email_url received_at sender email_thread_id'.split():
   if not a.get(k):raise ValueError(k)
  if not url(a['email_url']) or urlsplit(a['email_url']).hostname!='mail.google.com':raise ValueError('Gmail')
  for u in [a.get('original_url'),*a.get('source_references',[])]:
   if u and not url(u):raise ValueError('URL')
  if a['category'] not in topics:raise ValueError('category')
  a['keywords']=list(dict.fromkeys([a['category']]+a['keywords']))
  if not 3<=len(a['keywords'])<=8:raise ValueError('keywords')
  pairs=[(a['summary_en'],a['summary_zh'])]+[(x['en'],x['zh']) for x in a['sections']]+[(a['takeaways_en'],a['takeaways_zh'])]
  if any(not re.search('[a-zA-Z]',e) or not re.search('[一-鿿]',z) for e,z in pairs):raise ValueError('双语段落缺失')
  body=' '.join(e+' '+z for e,z in pairs)
  n=len(re.findall('[a-zA-Z]+|[一-鿿]',body))
  if n>800 or re.search('邮件称|本文介绍|这篇文章介绍|the newsletter says',body,re.I):raise ValueError('文风或篇幅 '+str(n))
  f=fingerprint(a);u=key(a.get('original_url') or '')
  if f in hashes or (u in urls and part=='main' and not a.get('revision_reason')):
   duplicates+=1;seen[uid]=dict(record,duplicate=True);pending.pop(uid,None);continue
  if u and part=='main':urls.add(u)
  hashes.add(f)
  a.update(record,article_id='ai-'+uid[:24],body_count=n,created_at=now.isoformat(),content_hash=f)
  a['author']=a.get('author') or 'Not specified'
  a['published_at']=a.get('published_at') or 'Unknown'
  a['related_articles']=[{'title':x['title_zh'],'url':x.get('original_url')} for x in reversed(old) if set(x['keywords'][1:])&set(a['keywords'][1:])][:3]
  new.append(a);seen[uid]=dict(record,article_id=a['article_id']);pending.pop(uid,None)
 except (KeyError,ValueError,TypeError,AttributeError) as e:
  errors.append(uid[:12]);pending[uid]=dict(record,reason=str(e)[:180])
stamp=now.strftime('%Y%m%d-%H%M%S-%f')
result=dict(time=now.isoformat(),added=len(new),duplicates=duplicates,failed=errors,pending=len(pending),skipped=sum(bool(x.get('skip_reason')) for x in batch['items']))
write(data/'pending.json',dump(pending))
if new:
 template=(assets/'reader.txt').read_text()
 page=template.replace('__ARTICLES__',dump(new).replace('<',r'\u003c'))
 if json.JSONDecoder().raw_decode(page.split('const DATA=',1)[1])[0]!=new:raise ValueError('网页数据核对失败')
 for p in [db,root/'index.html',data/'processed.json']:
  if p.exists():write(root/'backups'/stamp/p.name,p.read_text())
 archive.mkdir(parents=True,exist_ok=True)
 for i in range(1,10000):
  dest=archive/(str(now.date())+' AI 订阅报告'+('' if i==1 else '（%d）'%i)+'.html')
  try:
   with dest.open('x',encoding='utf8') as out:out.write(page)
  except FileExistsError:
   if dest.read_text()!=page:continue
  if dest.read_text()!=page:raise IOError('归档核对失败')
  break
 else:raise IOError('归档序号用尽')
 result['archive']=str(dest)
 write(root/'index.html',page);write(db,dump(old+new))
write(data/'categories.json',dump(topics))
write(data/'processed.json',dump(seen))
write(root/'logs'/(stamp+'.json'),dump(result))
print(dump(result))
if errors:sys.exit(2)
'@
$engine | python3 -X utf8 - $Root $InputFile (Join-Path $PSScriptRoot '../assets') "$Archive" "$Extract"
exit $LASTEXITCODE
