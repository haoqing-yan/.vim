import sys,os,json,re,hashlib
from pathlib import Path
from tree_sitter import Parser,Language
import tree_sitter_java
p=Parser(Language(tree_sitter_java.language()));root=Path(sys.argv[1]).resolve();focus=Path(sys.argv[2]).stem
edges=[];impl={};services=set();methods=[]
def field(n,k):return n.child_by_field_name(k)
def text(n):return n.text.decode('utf8','replace') if n else ''
def walk(n):
 yield n
 for c in n.named_children:
  if c.type not in ('class_declaration','class_body'):yield from walk(c)
for d,dirs,files in os.walk(root):
 dirs[:]=sorted(s for s in dirs if not s.startswith('.') and s not in ('node_modules','build','target','out','dist','vendor'))
 for f in sorted(files):
  path=Path(d)/f
  if not f.endswith('.java') or path.is_symlink():continue
  for c in p.parse(path.read_bytes()).root_node.named_children:
   if c.type not in ('class_declaration','record_declaration','interface_declaration'):continue
   name=text(field(c,'name'));body=field(c,'body');refs={}
   if not body:continue
   if re.search(r'@(?:\w+\.)*Service\b',text(c).split('{')[0]) or re.search('Service(Impl)?$',name):services.add(name)
   for it in re.findall(r'\b\w+\b',text(field(c,'interfaces')))[1:]:impl.setdefault(it,set()).add(name)
   for x in body.named_children:
    if x.type=='field_declaration':
     typ=text(field(x,'type')).split('<')[0].split('.')[-1]
     for var in x.named_children:
      if var.type=='variable_declarator':refs[text(field(var,'name'))]=typ
    if x.type=='method_declaration':methods.append((name,path,x,refs))
for a,path,m,refs in methods:
 for call in walk(m):
  if call.type!='method_invocation':continue
  obj=text(field(call,'object'));b=refs.get(re.sub('^this\\.','',obj),'')
  if not b or not ({a,b}&services or impl.get(b,set())&services):continue
  edges.append((a,b,dict(filename=str(path),lnum=call.start_point[0]+1,text=a+'.'+text(field(m,'name'))+' → '+b+'.'+text(field(call,'name')))))
if focus!='ALL':
 nodes={focus}
 for _ in range(3):
  for it,cs in impl.items():
   if it in nodes or cs&nodes:nodes.update(cs|{it})
  nodes.update({x for a,b,e in edges if {a,b}&nodes for x in (a,b)})
 edges=[v for v in edges if set(v[:2])<=nodes]
print(json.dumps([e for a,b,e in edges],ensure_ascii=False))
if len(sys.argv)>3 and edges:
 import subprocess
 q=json.dumps;nodes={x for a,b,e in edges for x in (a,b)};dot=['digraph Calls {rankdir=LR;bgcolor="#0b1426";pad=0.4;node[shape=box style="filled,rounded" fontname="Helvetica" fontcolor="white" fillcolor="#18344d" color="#4ecdb5" margin=0.22];edge[color="#76a8e5" fontname="Helvetica" fontcolor="#c6ddff" fontsize=11];']
 for n in nodes:dot.append(q(n)+' [fillcolor="'+('#865431' if n==focus else '#184d4a' if n in services else '#243651')+'"]')
 for a,b,e in edges:dot.append(q(a)+' -> '+q(b)+' [label='+q(e['text'].split(' → ')[-1].split('.')[-1]+'  L'+str(e['lnum']))+']')
 for it,cs in impl.items():
  for n in cs&nodes:
   if it in nodes:dot.append(q(it)+' -> '+q(n)+' [style=dashed label="implementation"]')
 js="require('./graph-tools/node_modules/@viz-js/viz').instance().then(v=>process.stdout.write(v.renderString(require('fs').readFileSync(0,'utf8'),{format:'svg'})))"
 svg=subprocess.check_output(['node','-e',js],input=('\n'.join(dot)+'}').encode(),cwd=Path(__file__).parent)
 Path(sys.argv[3]).write_bytes(svg)
