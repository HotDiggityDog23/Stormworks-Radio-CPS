"""Shrinks the radio, site and console Lua and packs it into cps/web/fw.json for the CPS.

    python firmware/build.py

Stormworks allows about 8,000 characters per script, so comments go and long names get shortened.
Text like @SITES@ is filled in by the CPS when a chip is written.
"""
import itertools,json,re
from pathlib import Path

HERE=Path(__file__).resolve().parent
OUT=HERE.parent/'cps'/'web'/'fw.json'
# 5x7 letters, one byte per column
F=json.loads((HERE/'font.json').read_text('utf-8'))
def enc():
    o=''
    for h in F.values():
        v=sum(int(h[c*2:c*2+2],16)<<(c*7) for c in range(5)); o+=''.join(chr(63+(v>>(6*(5-i))&63)) for i in range(6))
    return o
KEEP={"SYS","SID","TOT"}
def mini(l):
    l='\n'.join(x.strip() for x in l.split('\n') if x.strip() and not x.strip().startswith('--'))
    p=re.split(r'(--[^\n]*|"[^"\n]*"|\[=\[.*?\]=\])',l)
    for i in range(0,len(p),2): p[i]=re.sub(r'(?<=[)}\]]) (?=\w)|(?<=\w) (?=[({])','',p[i])
    kw=set("and break do else elseif end false for function goto if in local nil not or repeat return then true until while input output screen math string table tonumber tostring ipairs pairs property onTick onDraw".split())
    code=' '.join(p[0::2]); names={}
    ids=set(re.findall(r'(?<![.\w@:])[A-Za-z_]\w*',code)); used=set(ids)|kw
    pool=(x+y for x in 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ' for y in 'abcdefghijklmnopqrstuvwxyz0123456789' if x+y not in used and x+y not in kw)
    for n in sorted(ids):
        if len(n)>2 and n not in kw and n not in KEEP: names[n]=next(pool)
    for i in range(0,len(p),2): p[i]=re.sub(r'(?<![.\w@:])[A-Za-z_]\w*',lambda m:names.get(m[0],m[0]),p[i])
    l=''.join(p); assert "'" not in l; return l
o={k:mini((HERE/(k+'.lua')).read_text('utf-8')) for k in("modem","face","lcd","bar","site","msg","cmodem","cmain","cunit","clog")}
for z in ('lcd','bar','msg','cmain','cunit','clog'): o[z]=o[z].replace('@K@',''.join(F)).replace('@F@',enc())
o['chars']=''.join(F)
print({k:len(v) for k,v in o.items()}); OUT.write_text(json.dumps(o),'utf-8')
