import ast as a,os,sys,json,subprocess
from pathlib import Path
from collections import defaultdict
root=Path(sys.argv[1]).resolve();focus=sys.argv[2];defs={};jobs=[];symbols=defaultdict(set);rows=[];F=(a.FunctionDef,a.AsyncFunctionDef)
def nodes(t):
 for n in a.iter_child_nodes(t):
  if not isinstance(n,F+(a.ClassDef,)):
   yield n;yield from nodes(n)
def bind(n,env,aliases):
 if isinstance(n,(a.Assign,a.AnnAssign)):
  v=n.value
  typ=v.func if isinstance(v,a.Call) else getattr(n,'annotation',None)
  if typ:
   t=a.unparse(typ).split('.')[-1]
   for k in getattr(n,'targets',[]) or [n.target]:env[a.unparse(k)]=aliases.get(t,t)
for d,dirs,files in os.walk(root):
 dirs[:]=sorted(x for x in dirs if not x.startswith('.') and x not in ('venv','node_modules','build','target','dist','__pycache__','site-packages','vendor'))
 for f in sorted(files):
  path=Path(d)/f
  if not f.endswith('.py') or path.is_symlink():continue
  try:t=a.parse(path.read_bytes())
  except (SyntaxError,ValueError,OSError):continue
  mod='.'.join(path.relative_to(root).with_suffix('').parts);aliases={x.asname or x.name:x.name for n in t.body if isinstance(n,(a.ImportFrom,a.Import)) for x in n.names}
  env={}
  for n in t.body:bind(n,env,aliases)
  for c in [t]+[x for x in t.body if isinstance(x,a.ClassDef)]:
   cl=c.name if c!=t else '';base=dict(env)
   if cl:
    base['self']=cl; base['cls']=cl
    for x in c.body:
     bind(x,base,aliases)
     if isinstance(x,F) and x.name=='__init__':
      for n in nodes(x):bind(n,base,aliases)
   for x in c.body:
    if not isinstance(x,F):continue
    key='.'.join(filter(None,[mod,cl,x.name]));defs[key]=path;symbols[(cl or path.stem)+'.'+x.name].add(key)
    if not cl:symbols[x.name].add(key)
    jobs.append((key,x,base.copy(),aliases))
for src,x,env,aliases in jobs:
 for arg in x.args.args+x.args.kwonlyargs:
  if arg.annotation:
   typ=a.unparse(arg.annotation).strip("'").split('.')[-1];env[arg.arg]=aliases.get(typ,typ)
 for n in nodes(x):
  bind(n,env,aliases)
  if not isinstance(n,a.Call):continue
  fn=n.func
  if isinstance(fn,a.Attribute):
   ob=fn.value;obj=a.unparse(ob.func if isinstance(ob,a.Call) else ob);typ=env.get(obj,aliases.get(obj,obj)).split('.')[-1];name=typ+'.'+fn.attr
  elif isinstance(fn,a.Name):name=aliases.get(fn.id,fn.id)
  else:continue
  if len(symbols[name])==1:rows.append((src,next(iter(symbols[name])),n.lineno))
if focus!='ALL':
 sel={k for k,p in defs.items() if p==Path(focus).resolve()}
 for _ in range(3):sel.update({x for u,v,_ in rows if u in sel or v in sel for x in (u,v)})
 rows=[e for e in rows if set(e[:2])<=sel]
print(json.dumps([dict(filename=str(defs[u]),lnum=n,text=u+' → '+v) for u,v,n in rows],ensure_ascii=False))
if rows:
 dot='digraph Python {rankdir=LR;bgcolor="#091627";pad=0.5;node[shape=box style="rounded,filled" fillcolor="#163952" color="#59d8b5" fontcolor="white" fontname="Helvetica" margin=0.2];edge[color="#68c4ff" fontcolor="#96cbff"];'+''.join(f'"{u}" -> "{v}" [label=" L{n} "];' for u,v,n in rows)+'}'
 js="require('./graph-tools/node_modules/@viz-js/viz').instance().then(v=>process.stdout.write(v.renderString(require('fs').readFileSync(0,'utf8'),{format:'svg'})))"
 svg=subprocess.check_output(['node','-e',js],input=dot.encode(),cwd=Path(__file__).parent);Path(sys.argv[3]).write_bytes(svg)
