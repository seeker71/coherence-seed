import pickle,re,collections,sys
tot,steps,dis=pickle.load(open(sys.argv[1] if len(sys.argv)>1 else 'emu.pkl','rb'))
def cat(i):
    t=dis[i]; mn,_,ops=t.partition('\t'); ops=ops.split('//')[0].strip(); mn=mn.strip()
    prev=dis[i-1].partition('\t')[2] if i>0 else ''
    if re.search(r'\[x29, #',ops) and mn in('ldr','str'): return 'frame slot (let/arg) load/store'
    if mn in('stp','ldp') : return 'row prologue/epilogue save/restore'
    if mn=='ret' or (mn=='mov' and re.match(r'x29, sp',ops)) or (mn=='adr') : return 'row prologue/epilogue save/restore'
    if mn in('ldr','str','ldrb','strb') and re.search(r'\[x28, #',ops): 
        return 'head field (machine state) load/store'
    if mn in('ldr','str') and re.search(r'\[x10, x\d+\]',ops): return 'area data load/store'
    if mn in('ldr',) and re.match(r'(x10|x11|x15|w12|x12), \[x28',ops): return 'area base+bound compute'
    if mn=='add' and ops.startswith('x10, x28'): return 'area base+bound compute'
    if mn in('cmp','csel','mul') and re.search(r'x11',ops) and 'x15' in ops: return 'area base+bound compute'
    if mn=='mul' and ops.startswith('x11, x11, x12'): return 'area base+bound compute'
    if mn=='tst' or (mn=='add' and ops.startswith('x14')) or (mn=='cmp' and ops.startswith('x14')) or (mn.startswith('b.') and prev.startswith(('tst','cmp\tx14'))): return 'bound/alignment check'
    if mn=='cbnz' and ops.startswith('x26'): return 'status guard (cbnz x26)'
    if mn in('smulh',) or re.match(r'x\d+, x\d+, asr #63',ops) or (mn=='cset' and 'vs' in ops) or (mn=='orr' and ops.startswith('x26')) or mn in('adds','subs') or (mn=='and' and ops.startswith('x16, x26')): return 'overflow/status tracking'
    if mn=='mul': return 'overflow/status tracking'
    if mn in('blr','bl') : return 'row call (blr/bl)'
    if mn in('cmp','ccmp','cset','cbz','tbz','tbnz','csel') or mn.startswith('b.'): return 'compare/branch'
    if mn=='b': return 'branch (jump)'
    if mn in('mov','movz','movk','lsr','and','orr','add','sub'): return 'moves/constants/arith'
    return 'other:'+mn
c=collections.Counter()
for i,n in tot.items(): c[cat(i)]+=n
n=len(steps); print('calls',n,'instr/call',sum(steps)/n,'total',sum(steps))
for k,v in c.most_common(): print('%-45s %6d %5.1f%%'%(k,v,100*v/sum(c.values())))
