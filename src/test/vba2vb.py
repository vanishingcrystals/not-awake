#!/usr/bin/env python3
"""
Converts the VBA modules to VB.NET so they can be compiled and run without Excel.
Only handles the parts of VBA used here.

usage: vba2vb.py <vba dir> <out dir> [module ...]
"""
import re, sys, os, glob
TYPES = {'Long': 'Integer', 'Integer': 'Short', 'LongPtr': 'Long', 'Variant': 'Object', 'Currency': 'Long', 'Any': 'Integer'}
KW = ('If','ElseIf','Else','End','For','Next','Do','Loop','While','Wend','Select','Case','Exit','On','Dim','ReDim','Set','Const','Static',
      'Public','Private','Sub','Function','GoTo','With','Randomize','Erase','Open','Close','Put','Get','Kill','MkDir','Option','Resume','Declare','Type','Call','Let','Print')

def split_str(line):
    """yield (is_string, text) pieces; drop comments"""
    out=[]; i=0; cur=''
    while i<len(line):
        c=line[i]
        if c=='"':
            j=i+1
            while j<len(line):
                if line[j]=='"':
                    if j+1<len(line) and line[j+1]=='"': j+=2; continue
                    break
                j+=1
            out.append((False,cur)); out.append((True,line[i:j+1])); cur=''; i=j+1; continue
        if c=="'": break
        cur+=c; i+=1
    out.append((False,cur)); return out

def protect(line):
    ps=split_str(line); strs=[]; s=''
    for isstr,t in ps:
        if isstr: s+='\x01%d\x02'%len(strs); strs.append(t)
        else: s+=t
    return s.rstrip(), strs
def restore(s,strs): return re.sub('\x01(\\d+)\x02',lambda m:strs[int(m.group(1))],s)

def types(s):
    s=re.sub(r'\bAs (New )?(\w+)',lambda m:'As '+(m.group(1) or '')+TYPES.get(m.group(2),m.group(2)),s)
    return s
def bounds(s):   # "1 To n" -> "0 To n", "32 To 126" -> "0 To 126"
    return re.sub(r'(?<=[(,])\s*[^(),]*? To ',' 0 To ',s)
def params(sig):
    m=re.match(r'(.*?\b(?:Sub|Function)\s+\w+(?:\s+Lib\s+\S+(?:\s+Alias\s+\S+)?)?\s*)\((.*)\)(\s*(?:As\s+\w+(?:\(\))?)?\s*)$',sig)
    if not m: return sig
    ps=[p.strip() for p in m.group(2).split(',')] if m.group(2).strip() else []
    out=[]
    for p in ps:
        if not re.match(r'(Optional\s+)?(ByVal|ByRef)\b',p): p=re.sub(r'^(Optional\s+)?',lambda k:(k.group(1) or '')+'ByRef ',p,count=1)
        out.append(p)
    return m.group(1)+'('+', '.join(out)+')'+m.group(3)

def split_colon(s):
    parts=[];d=0;cur=''
    for i,c in enumerate(s):
        if c=='(':d+=1
        if c==')':d-=1
        if c==':' and d==0 and s[i+1:i+2]!='=': parts.append(cur);cur='';continue
        cur+=c
    parts.append(cur); return [p for p in (x.strip() for x in parts) if p]

def assign_or_call(s):
    # find name with balanced parens/dots, then see what follows
    i=0;d=0
    m=re.match(r'[A-Za-z_]\w*',s)
    if not m: return s
    i=m.end()
    while i<len(s):
        if s[i]=='(':
            d=1;i+=1
            while i<len(s) and d: d+= (s[i]=='(')-(s[i]==')'); i+=1
        elif s[i]=='.':
            i+=1; m=re.match(r'\w+',s[i:]); i+=m.end() if m else 0
        else: break
    rest=s[i:]
    if rest.strip()=='' : return s if s.endswith(')') else s+'()' if '.' not in s or True else s
    if rest.lstrip().startswith('='): return s
    if rest.startswith(' '): return s[:i]+'('+rest.strip()+')'
    return s

def stmt(s):
    w=s.split(' ')[0].split('(')[0]
    m=re.match(r'(If|ElseIf)\b(.*?)\bThen\b\s*(.*)$',s)
    if m:
        if not m.group(3): return s
        body=m.group(3); parts=re.split(r'\bElse\b',body,maxsplit=1)
        t=' : '.join(stmt(x) for x in split_colon(parts[0]))
        r=f'{m.group(1)}{m.group(2)}Then {t}'
        if len(parts)>1: r+=' Else '+' : '.join(stmt(x) for x in split_colon(parts[1]))
        return r
    if w=='Set' or w=='Let': return s[4:]
    if w in ('Dim','Static','Const') or re.match(r'(Public|Private) (Const )?\w+(\(.*\))? As|(Public|Private) Const',s):
        s=ranks(bounds(types(s)))
        s=re.sub(r'(\w+)\((\s*0 To[^)]*)\)',r'\1(\2)',s)
        return s
    if w=='ReDim': return bounds(s)
    if w=='Call': return s[5:]
    if w=='Case':
        ps=split_colon(s); return ps[0]+((' : '+' : '.join(stmt(x) for x in ps[1:])) if len(ps)>1 else '')
    if w=='Randomize': return 'Randomize'+('('+s[10:]+')' if s[10:].strip() else '()')
    if w=='Open': 
        m=re.match(r'Open (.+) For Binary Access Write As #(\w+)',s); return f'FBin.Open({m.group(1)}, {m.group(2)})'
    if w=='Put': m=re.match(r'Put #(\w+), \d+, (\w+)',s); return f'FBin.Put({m.group(1)}, {m.group(2)})'
    if w=='Close': return 'FBin.CloseF('+s.split('#')[1]+')'
    if w=='Kill': return 'Kill('+s[5:]+')'
    if w=='MkDir': return 'MkDir('+s[6:]+')'
    if w in KW: 
        return s
    return assign_or_call(s)

RANK={}
def scan(files):
    for f in files:
        for l in open(f):
            for m in re.finditer(r'\bReDim (?:Preserve )?(\w+)\(([^:]*)\)',protect(l)[0]):
                d=0;c=1
                for ch in m.group(2):
                    d+=(ch=='(')-(ch==')')
                    if d<0: break
                    if ch==',' and d==0:c+=1
                RANK[m.group(1)]=c
def ranks(s): return re.sub(r'(\w+)\(\)',lambda m:m.group(1)+'('+','*(RANK.get(m.group(1),1)-1)+')',s)

def convert(path,name):
    raw=open(path,encoding='ascii').read().replace('\r','').split('\n')
    # join continuations, remember line numbers
    lines=[];buf='';start=0
    for n,l in enumerate(raw,1):
        if not buf: start=n
        if l.rstrip().endswith(' _'): buf+=l.rstrip()[:-1].strip()+' '; continue
        lines.append((start,buf+(l if not buf else l.strip()))); buf=''
    out=[f'Imports Microsoft.VisualBasic',f'Module {name}']
    inproc=None
    for n,l in lines:
        if l.startswith('Attribute ') or l.strip()=='Option Explicit': continue
        s,strs=protect(l.strip())
        s=s.strip()
        if not s: continue
        tag=f"   ' {name}:{n}"
        if s.startswith('#'):
            out.append(s); continue
        s=re.sub(r'\bTimer\b(?!\()','VbTimer()',s)
        s=re.sub(r'\b(Mid|Left|Right|Format|Chr|ChrW|UCase|LCase|Trim|Space|String|Str|Hex|Dir)\$\(',r'\1(',s)
        s=re.sub(r'\bString\(','StrDup(',s)
        s=re.sub(r'\bArray\(','VbArray(',s); s=re.sub(r'\bEmpty\b','Nothing',s); s=re.sub(r'\bAtn\(','Math.Atan(',s)
        s=re.sub(r'\bSqr\(','Math.Sqrt(',s); s=re.sub(r'\bSgn\(','Math.Sign(',s); s=re.sub(r'\b(Sin|Cos|Exp|Abs)\(',r'Math.\1(',s); s=re.sub(r'\bRound\(','Math.Round(',s)
        s=re.sub(r'\bRnd\b(?!\()','Rnd()',s); s=re.sub(r'\bNow\b(?!\w)(?!\()','Now()',s); s=re.sub(r'\bFreeFile\b(?!\()','FBin.FreeF()',s)
        s=re.sub(r'\bDoEvents\b','Shim.DoEv()',s); s=re.sub(r'\b(try|shared|class|default|inherits|structure|of|using|operator|module|namespace|finally|handles|continue|global)\b(?!\.)',lambda m:'z_'+m.group(1),s,flags=re.I)
        s=re.sub(r'(\d)#',r'\1.0',s); s=re.sub(r'(\d\.\d+)\.0\b',r'\1',s)
        s=re.sub(r'\bErr\.(Number|Description)',r'Err().\1',s)
        m=re.match(r'((?:Public |Private )?(?:PtrSafe )?)(Declare )',s)
        if re.match(r'(Public |Private )?Declare ',s):
            s=s.replace('PtrSafe ',''); s=types(params(s)); out.append(restore(s,strs)+tag); continue
        m=re.match(r'(Public |Private )?(Sub|Function) (\w+)',s)
        if m:
            one=split_colon(s)
            head=types(params(re.sub(r'\)\s*$',')',one[0])))
            head=re.sub(r'As (\w+)\(\)\s*$',r'As \1()',head)
            inproc=m.group(2)
            if len(one)>1:
                out.append(restore(head,strs)+tag)
                for x in one[1:]: out.append(restore(stmt(x) if not x.startswith('End ') else x,strs)+tag)
                continue
            out.append(restore(head,strs)+tag); continue
        if re.match(r'\w+:$',s): out.append(s); continue
        if re.match(r'(If|ElseIf)\b',s): ps=[s]
        elif re.match(r'Case\b',s): ps=[s]
        else: ps=split_colon(s)
        for x in ps:
            y=stmt(x)
            if re.match(r'(dest) = (s$)',x): y=re.sub(r'= (.*)',r'= System.Text.Encoding.Unicode.GetBytes(CStr(\1))',x)
            m=re.match(r'(If UIUsed Then )?(UI|Shown|Snap|FB|PalOut|dest) = (UIBlank|FB|PalNow|ImgData\(i\))$',x)
            if m: y=(m.group(1) or '')+m.group(2)+' = '+m.group(3)+'.Clone()'      # VBA copies arrays, .NET shares them
            out.append(restore(y,strs)+tag)
    out.append('End Module')
    return '\n'.join(out)+'\n'

if __name__=='__main__':
    src,dst=sys.argv[1:3]; os.makedirs(dst,exist_ok=True)
    mods=sys.argv[3:] or [os.path.splitext(os.path.basename(f))[0] for f in glob.glob(src+'/*.bas') if not f.endswith('_LO.bas')]
    scan([os.path.join(src,m+'.bas') for m in mods])
    for m in mods: open(os.path.join(dst,m+'.vb'),'w').write(convert(os.path.join(src,m+'.bas'),m))
    print('converted',len(mods),'modules')
