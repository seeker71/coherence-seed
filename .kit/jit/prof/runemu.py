import sys,emu,collections,pickle
tot=collections.Counter(); steps=[]
for n in sys.argv[1:]:
    fnp,fbp,k,code,mem,rb=emu.load(n)
    dis=emu.disasm(code,'c')
    e=emu.Emu(fnp,fbp,k,code,mem,dis,rb)
    try: st=e.run()
    except Exception as ex: print(n,'ERR',ex, 'pc',e.pc, dis[e.pc] if e.pc<len(dis) else ''); continue
    steps.append(st); tot.update(e.count); print(n.split('/')[-1],'k',k,'steps',st,'x0',e.x[0],'x1',e.x[1])
pickle.dump((dict(tot),steps,dis),open('emu.pkl','wb'))
print(sum(steps)/max(1,len(steps)))
