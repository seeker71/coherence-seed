import struct, sys, re, subprocess, collections
M64=(1<<64)-1
def load(fn):
    d=open(fn,'rb').read()
    hdr=struct.unpack('<6Q',d[:48]); fnp,fbp,k,rb=hdr[:4]
    code=d[48:48+40000]; pos=48+40000; mem={}
    while pos<len(d):
        off,ln=struct.unpack('<2Q',d[pos:pos+16]); pos+=16
        data=d[pos:pos+ln]; pos+=ln
        for i in range(0,ln,4096): mem[(fbp+off+i)>>12]=bytearray(data[i:i+4096])
    return fnp,fbp,k,code,mem,rb
_dis={}
def disasm(code,key):
    if key in _dis: return _dis[key]
    hexs=' '.join('0x%02x'%b for b in code)
    out=subprocess.run(['/opt/homebrew/opt/llvm/bin/llvm-mc','--disassemble','-triple=aarch64','-mattr=+lse'],input=hexs,capture_output=True,text=True).stdout
    ls=[l.strip() for l in out.split('\n') if l.strip() and not l.strip().startswith('.text')]
    _dis[key]=ls; return ls
class Emu:
    def __init__(s,fnp,fbp,k,code,mem,dis,rb):
        s.fn=fnp; s.mem=mem; s.dis=dis; s.x=[0]*32; s.sp=fbp+rb-65536; s.sp0=s.sp; s.z=s.n=s.c=s.v=0
        s.stk={}
        s.x[0]=k; s.x[6]=fbp; s.x[7]=1; s.x[30]=0xdead0000
        s.calls=collections.Counter(); s.pc=0; s.count=collections.Counter(); s.fbp=fbp
    def rd(s,a,n):
        out=bytearray()
        for i in range(n):
            p=(a+i)>>12; pg=s.mem.get(p)
            if pg is None:
                if a>=s.sp0-(1<<20) and a<s.sp0+(1<<15): pg=s.mem.setdefault(p,bytearray(4096))
                else: raise Exception('read unmapped %x'%a)
            out.append(pg[(a+i)&4095])
        return int.from_bytes(out,'little')
    def wr(s,a,n,v):
        b=(v&((1<<(8*n))-1)).to_bytes(n,'little')
        for i in range(n):
            p=(a+i)>>12; pg=s.mem.get(p)
            if pg is None:
                if a>=s.sp0-(1<<20) and a<s.sp0+(1<<15): pg=s.mem.setdefault(p,bytearray(4096))
                else: raise Exception('write unmapped %x'%a)
            pg[(a+i)&4095]=b[i]
    def reg(s,r,w=64):
        if r=='sp': v=s.sp
        elif r in('xzr','wzr'): v=0
        else: v=s.x[int(r[1:])]
        return v&M64 if r[0]=='x' or r=='sp' else v&0xffffffff
    def setr(s,r,v):
        if r in('xzr','wzr'): return
        if r=='sp': s.sp=v&M64; return
        v&=M64 if r[0]=='x' else 0xffffffff
        s.x[int(r[1:])]=v
    def val(s,t):
        t=t.strip()
        if t.startswith('#'): return int(t[1:],0)&M64
        return s.reg(t)
    def addr(s,m):
        m=m.strip()
        pre=m.endswith('!'); m=m.rstrip('!')
        inner=m[1:m.index(']')]; rest=m[m.index(']')+1:].strip(', ')
        parts=[p.strip() for p in inner.split(',')]
        base=s.reg(parts[0]); a=base
        if len(parts)>1:
            if parts[1].startswith('#'): a=(base+int(parts[1][1:],0))&M64
            else:
                idx=s.reg(parts[1]); 
                if len(parts)>2:
                    sh=re.match(r'lsl #(\d+)',parts[2]); idx=(idx<<int(sh.group(1)))&M64
                a=(base+idx)&M64
        post=None
        if rest.startswith('#'): post=int(rest[1:],0)
        return a,parts[0],pre,post
    def cond(s,c):
        z,n,cc,v=s.z,s.n,s.c,s.v
        return {'eq':z,'ne':not z,'hs':cc,'lo':not cc,'hi':cc and not z,'ls':(not cc) or z,'ge':n==v,'lt':n!=v,'gt':(not z) and n==v,'le':z or n!=v,'vs':v,'vc':not v,'al':1,'mi':n,'pl':not n,'cs':cc,'cc':not cc}[c]
    def addf(s,a,b,carry,w):
        bits=64 if w==64 else 32; m=(1<<bits)-1
        a&=m; b&=m; r=a+b+carry; res=r&m
        s.n=res>>(bits-1)&1; s.z=int(res==0); s.c=int(r>m)
        sa=a>>(bits-1)&1; sb=b>>(bits-1)&1; sr=res>>(bits-1)&1
        s.v=int(sa==sb and sr!=sa); return res
    def run(s):
        steps=0
        while True:
            idx=s.pc
            ins=s.dis[idx]; s.count[idx]+=1; steps+=1
            if steps>200000: raise Exception('too long')
            mn,_,ops=ins.partition('\t'); mn=mn.strip(); ops=ops.split('//')[0].strip()
            npc=idx+1
            def sp_ops(o):
                # split on commas not inside brackets
                out=[];d=0;cur=''
                for ch in o:
                    if ch=='[': d+=1
                    if ch==']': d-=1
                    if ch==',' and d==0: out.append(cur.strip());cur=''
                    else: cur+=ch
                out.append(cur.strip()); return out
            o=sp_ops(ops) if ops else []
            wd=lambda r:64 if (r[0]=='x' or r=='sp') else 32
            if mn=='b': npc=idx+int(o[0][1:])//4
            elif mn.startswith('b.'):
                if s.cond(mn[2:]): npc=idx+int(o[0][1:])//4
            elif mn=='cbnz':
                if s.reg(o[0])!=0: npc=idx+int(o[1][1:])//4
            elif mn=='cbz':
                if s.reg(o[0])==0: npc=idx+int(o[1][1:])//4
            elif mn=='tbz':
                if not (s.reg(o[0])>>int(o[1][1:]))&1: npc=idx+int(o[2][1:])//4
            elif mn=='tbnz':
                if (s.reg(o[0])>>int(o[1][1:]))&1: npc=idx+int(o[2][1:])//4
            elif mn=='ret':
                if s.x[30]==0xdead0000: break
                npc=(s.x[30]-s.fn)//4
            elif mn=='bl':
                s.x[30]=s.fn+4*(idx+1); npc=idx+int(o[0][1:])//4
            elif mn=='adr': s.setr(o[0],s.fn+idx*4+int(o[1][1:]) if False else s.fn+idx*4+int(o[1][1:],0))
            elif mn=='mov': s.setr(o[0],s.val(o[1]))
            elif mn=='movz':
                sh=int(o[2].split('#')[1]) if len(o)>2 else 0; s.setr(o[0],(int(o[1][1:],0)<<sh))
            elif mn=='movk':
                sh=int(o[2].split('#')[1]) if len(o)>2 else 0; cur=s.reg(o[0]); cur&=~(0xffff<<sh); s.setr(o[0],cur|(int(o[1][1:],0)<<sh))
            elif mn in('add','sub','adds','subs'):
                w=wd(o[0]); a=s.reg(o[1]); 
                b=o[2]
                if len(o)>3 and o[3].startswith('lsl'): bv=(s.val(b)<<int(o[3].split('#')[1]))&M64
                elif len(o)>3 and o[3].startswith('asr'):
                    bv=s.val(b); sh=int(o[3].split('#')[1]); sv=bv-(1<<64) if bv>>63 else bv; bv=(sv>>sh)&M64
                else: bv=s.val(b)
                if mn.startswith('sub'): 
                    if mn=='subs' : r=s.addf(a,(~bv)&M64,1,w)
                    else: r=(a-bv)&M64
                else:
                    r=s.addf(a,bv,0,w) if mn=='adds' else (a+bv)&M64
                s.setr(o[0],r)
            elif mn=='cmp' or mn=='cmn':
                w=wd(o[0]); a=s.reg(o[0]); 
                if len(o)>2 and o[2].startswith('asr'):
                    bv=s.val(o[1]); sh=int(o[2].split('#')[1]); sv=bv-(1<<64) if bv>>63 else bv; bv=(sv>>sh)&M64
                elif len(o)>2 and o[2].startswith('lsl'): bv=(s.val(o[1])<<int(o[2].split('#')[1]))&M64
                else: bv=s.val(o[1])
                if mn=='cmp': s.addf(a,(~bv)&M64 if w==64 else (~bv)&0xffffffff,1,w)
                else: s.addf(a,bv,0,w)
            elif mn in('tst','ands','and','orr','eor'):
                if mn in('tst',): src=s.reg(o[0]); b=s.val(o[1]); r=src&b; w=wd(o[0])
                else:
                    w=wd(o[0]); src=s.reg(o[1]); 
                    b=s.val(o[2])
                    if len(o)>3 and o[3].startswith('lsl'): b=(b<<int(o[3].split('#')[1]))&M64
                    r=src&b if mn in('and','ands') else src|b if mn=='orr' else src^b
                    s.setr(o[0],r)
                if mn in('tst','ands'):
                    bits=w; s.n=(r>>(bits-1))&1; s.z=int((r&((1<<bits)-1))==0); s.c=0; s.v=0
            elif mn in('lsr','lsl','asr'):
                v=s.reg(o[1]); sh=int(o[2][1:],0)
                if mn=='lsr': r=v>>sh
                elif mn=='lsl': r=v<<sh
                else: sv=v-(1<<64) if v>>63 else v; r=sv>>sh
                s.setr(o[0],r)
            elif mn=='mul': s.setr(o[0],(s.reg(o[1])*s.reg(o[2])))
            elif mn=='smulh':
                a=s.reg(o[1]); b=s.reg(o[2]); a=a-(1<<64) if a>>63 else a; b=b-(1<<64) if b>>63 else b; s.setr(o[0],(a*b)>>64)
            elif mn=='csel':
                s.setr(o[0],s.reg(o[1]) if s.cond(o[3]) else s.reg(o[2]))
            elif mn=='cset':
                s.setr(o[0],1 if s.cond(o[1]) else 0)
            elif mn=='ccmp':
                if s.cond(o[3]):
                    a=s.reg(o[0]); b=s.val(o[1]); s.addf(a,(~b)&M64,1,wd(o[0]))
                else:
                    nz=int(o[2][1:],0); s.n=nz>>3&1; s.z=nz>>2&1; s.c=nz>>1&1; s.v=nz&1
            elif mn=='clz':
                v=s.reg(o[1]); s.setr(o[0],64-v.bit_length())
            elif mn in('ldr','ldrb','ldrh','ldrsw','str','strb','strh'):
                a,base,pre,post=s.addr(o[1]+(', '+o[2] if len(o)>2 else '')); n={'ldr':8 if o[0][0]=='x' else 4,'ldrb':1,'ldrh':2,'ldrsw':4,'str':8 if o[0][0]=='x' else 4,'strb':1,'strh':2}[mn]
                if mn.startswith('ldr'):
                    v=s.rd(a,n)
                    if mn=='ldrsw' and v>>31: v|=M64^0xffffffff
                    s.setr(o[0],v)
                else: s.wr(a,n,s.reg(o[0]))
                if pre: s.setr(base,a)
                if post is not None: s.setr(base,a+post)
            elif mn in('ldp','stp'):
                a,base,pre,post=s.addr(o[2]+(', '+o[3] if len(o)>3 else '')); n=8 if o[0][0]=='x' else 4
                if mn=='ldp': s.setr(o[0],s.rd(a,n)); s.setr(o[1],s.rd(a+n,n))
                else: s.wr(a,n,s.reg(o[0])); s.wr(a+n,n,s.reg(o[1]))
                if pre: s.setr(base,a)
                if post is not None: s.setr(base,a+post)
            elif mn=='blr':
                t=s.reg(o[0])
                if s.fn<=t<s.fn+40000: s.x[30]=s.fn+4*(idx+1); npc=(t-s.fn)//4; s.calls[idx]+=1
                else: raise Exception('C call at %d target %x'%(idx,t))
            elif mn=='br':
                t=s.reg(o[0]); npc=(t-s.fn)//4
            else: raise Exception('unknown '+ins)
            s.pc=npc
        return steps
