"""recipe_hunt.py's model for: starter decks (DECK), crafting at stations, a parts shelf, shorter recipes (SHORT).
Run recipe_pools.tscn first. Results: playtests/2026-12-27_recipes.md."""
import sys,random,json,time
import recipe_hunt as H
from recipe_hunt import C,PO,T,PTS,KEYS,ODDS,P,RARE,STN,draw
from multiprocessing import Pool
REC=H.REC; ALL={n:[p for p in c['parts'] if p in C] for n,c in C.items() if c['parts']}
DECK={
'The Ocean':'Water Seaweed Limestone Sand Bone DNA Sugar Furnace Tree Egg Cloud Banana',
'The Power Plant':'Wire Battery Glass Magnet Tools Natural_Gas Steel Furnace Water Light_Bulb Microchip Engine',
'Greenhouse':'Soil Water Tools Fertilizer Sugar DNA Furnace Wire Glass Tree Apple Egg',
'Deep Mine':'Clay Natural_Gas Steel Tools Furnace Magnet Glass Stainless_Steel Water Limestone Engine Tree',
'Old Growth Forest':'Water Tree Bone Soil Clay Sand Seaweed Egg Tools Furnace Cloud Sugar',
'The Bakery':'Water Sugar Furnace Yeast Tree Egg Tools Apple Banana Glass Wire Battery',
'The City':'Sand Limestone Steel Concrete Glass Tools Tree Water Stainless_Steel Building Wire Battery',
'The Observatory':'Tools Magnet Wire Glass Water Sugar Tree Furnace Star Microchip Battery Compass'}
DECK={k:[x.replace('_',' ') for x in v.split()] for k,v in DECK.items()}
SHORT={'Museum':['Building','Fossil','Canoe'],'Cruise Ship':['Speedboat','Fireworks','Fish Cakes','Trumpet'],'Éclair':['Dough','Milk','Chocolate'],'Car':['Engine','Wheel','Rubber'],'Chicken':['Farm','Egg'],'Cow':['Farm','Bone'],'Biofuel':['Grain','Seaweed'],'Apple Pie':['Dough','Apple','Furnace'],'Banana Bread':['Dough','Banana','Furnace'],'Tractor':['Engine','Wheel','Steel'],'Speedboat':['Canoe','Engine','Compass'],'Building':['Steel','Glass','Concrete'],'Computer':['Microchip','Plastic','Battery']}
def nets(own,want,parts):  # what trading these in loses
    return sum(p in want for p in parts)
def run(v,target,horizon=14):
    i=random.randrange(len(P['starts'])); home=P['cap'][i]
    own=set(DECK[home]) if v.get('deck')==12 else set(P['starts'][i])
    if v.get('deck')==6:
        f=DECK[home][:]; random.shuffle(f); f=f[:6]; r=[c for c in P['starts'][i] if c not in f]; random.shuffle(r); own=set(f+r[:6])
    ed=v.get('ed',{}); R={n:set(ed.get(n,p)) for n,p in REC.items()}; A={n:set(ed.get(n,p)) for n,p in ALL.items()}
    big=[n for n in R if T[n]==2 and n not in RARE]; h=[]; hit=[None,None]; mid=[n for n in R if T[n]==1]
    for n in range(1,horizon+1):
        done=[x for x in R if R[x]<=own]
        h.append((any(T[x]==1 for x in done),any(T[x]==2 for x in done),any(T[x]==2 and PTS[x]>21 for x in done),any(T[x]==2 and x in own for x in done),len(done),len({x for x in done if T[x]==2})))
        if target:
            if R[target]<=own and not hit[0]: hit[0]=n
            if R[target]|{target}<=own and not hit[1]: hit[1]=n
            if hit[1]: h+=[h[-1]]*(horizon-n); break
            want=R[target]|{target}
        else:
            pool=mid if n<=3 else big
            near=sorted(pool,key=lambda b:(len(R[b]-own)==0,len(R[b]-own)+(b not in own)*.5,-PTS[b]))[:3]
            want=set().union(*[R[x]|{x} for x in near])
        craft=v.get('craft'); sub=set()
        if craft:
            for m in want-own:
                if m in A and not (T[m]==2 and m!=target): sub|=A[m]
        full=want|sub
        val=lambda c:0 if c in own else 1 if c in want else .4 if c in sub else 0
        t=H.tier(n)
        def pick(cards):
            g=max(cards,key=val,default=None)
            if g and val(g): own.add(g)
        station=n>=3 and n%2==1
        if station:
            sts=random.sample(STN,3)
            top=1 if n>=v.get('stock',99) else 0
            full_=lambda st:[c for c in C if T[c]<=top and st in C[c]['stations']]
            some={q:sum((random.sample(g,min(v['show'],len(g))) for g in ([c for c in full_(q) if T[c]==k] for k in (0,1))),[]) if v.get('show') else full_(q) for q in sts}
            shelf=lambda st:some[st]
            st=max(sts,key=lambda s:max(map(val,shelf(s)),default=0)) if v.get('shelf') else random.choice(sts)
            ft=min(t,2) if v.get('free2') else t; pick([c for c in draw('station|'+st,ft,own,3,ODDS[ft-1],0) if t==1 or T[c]>0])
            for _ in range(v.get('shelf',0)): pick(shelf(st))
        if random.random()<.37:
            tr=0 if (n<8 or random.random()<.5) else random.choice([1,1,2])
            own.add(random.choice([c for c in C if T[c]==tr and c not in own] or ['Water']))
        ks=KEYS[:]; random.shuffle(ks); offers=[(k,2 if t==3 and v.get('mixoffer') and random.random()<v['mixoffer'] else t) for k in ks[:2 if t<3 else 3]]
        def worth(o):
            k,tt=o; s=0; pool=PO['%s|%d'%(k,tt)]
            for x in range(3):
                of=[c for c in pool if T[c]==x]
                if of: s+=ODDS[tt-1][x]*sum(map(val,of))/len(of)
            return s
        o=max(offers,key=worth)
        if worth(o)>0: pick(draw(o[0],o[1],own,v.get('size',3),ODDS[o[1]-1],0))
        if craft and (station or craft=='any'):
            for _ in range(3):
                best=None
                for m in full-own:
                    if m in A and A[m]<=own:
                        lose=0 if v.get('keep') else sum(2*(p in want)+.8*(p in sub) for p in A[m])
                        g=2*(m in want)+.8*(m in sub)-lose
                        if g>0 and (not best or g>best[0]): best=(g,m)
                if not best: break
                own.add(best[1])
                if not v.get('keep'): own-=A[best[1]]
    return h,hit
def job(a):
    name,v,k=a; random.seed(11)
    F=[run(v,None)[0] for _ in range(k*9)]
    f=lambda n,j:sum(x[n-1][j] for x in F)/len(F)
    r1=['%d'%round(100*f(n,0)) for n in(1,4)]; r2=['%d/%d'%(round(100*f(n,1)),round(100*f(n,3))) for n in(4,7,10,14)]; r3=['%.1f'%f(n,4) for n in(1,4,7,14)]
    out={}
    for t in REC:
        if T[t]>0:
            q=[run(v,t)[1] for _ in range(k//4)]
            out[t]=(100*sum(bool(x[0]) for x in q)/len(q),100*sum(bool(x[1]) for x in q)/len(q))
    m=lambda fn,j:round(sum(out[t][j] for t in out if fn(t))/sum(1 for t in out if fn(t)))
    G=[lambda t:T[t]==1 and PTS[t]<=12,lambda t:T[t]==1 and PTS[t]>12,lambda t:T[t]==2 and t not in RARE]
    return name,r1,r2,r3,['%d/%d'%(m(g,0),m(g,1)) for g in G],out
if __name__=='__main__':
    t0=time.time()
    for st,dk in DECK.items():
        ok=[n for n in REC if set(REC[n])<=set(dk)]; away=[n for n in REC if T[n]==2 and len(set(REC[n])-set(dk))==1]
        assert len(set(dk))==12 and all(c in C for c in dk),st
        print(st,'| in it:',ok,'| 1 away:',[(n,(set(REC[n])-set(dk)).pop()) for n in away],'locked:',[c for c in dk if c in P['locked']])
    n=len(P['starts']); print('random openings: complete recipes avg',round(sum(sum(set(REC[x])<=set(s) for x in REC) for s in P['starts'])/n,1),'tier2 any',round(100*sum(any(T[x]==1 and set(REC[x])<=set(s) for x in REC) for s in P['starts'])/n))
    cr=dict(craft='st')
    b=dict(cr,shelf=1)
    V={'now':{},'craft+shelf t1':b,'+t2 from 7':dict(b,stock=7),'+t2 from 10':dict(b,stock=10),'+t2 from 4':dict(b,stock=4),
     'show 3 t1':dict(b,show=3),'show 3+3, t2 from 7':dict(b,show=3,stock=7),'show 2+2, t2 from 7':dict(b,show=2,stock=7),
     't2 from 7, no craft':dict(shelf=1,stock=7),'free card t2 late':dict(b,free2=1),'late offers half II':dict(b,mixoffer=.5),
     'show3+3 +6 fixed':dict(b,show=3,stock=7,deck=6)}
    with Pool(7) as p: res=p.map(job,[(a,b,240) for a,b in V.items()],1)
    print('any tier2 @1,4 | any tier3 parts/with item @4,7,10,14 | recipes in deck @1,4,7,14 | one chosen, parts/with item by 14: t2<=12, t2 13+, t3')
    for r in res: print('%-24s'%r[0],*r[1],'|',*r[2],'|',*r[3],'|',*r[4])
    a={r[0]:r[5] for r in res}
    for t in sorted([t for t in REC if T[t]>0],key=lambda t:a['now'][t][0]): print(t,len(REC[t]),[round(a[k][t][0]) for k in('now','craft+shelf t1','show 3+3, t2 from 7')],end='; ')
    print(round(time.time()-t0),'s')
