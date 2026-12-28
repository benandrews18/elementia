"""recipe_hunt.py, for a player after whichever 3 tier 3 recipes are nearest."""
import json,random,sys,time
from multiprocessing import Pool
from functools import lru_cache
P=json.load(open(__import__('pathlib').Path(__file__).parents[2]/'build/recipe_pools.json',encoding='utf8'))
C=P['cards'];PO=P['pools'];TI={'MATERIAL':0,'COMPONENT':1,'CREATION':2}
T={n:TI[c['tier']] for n,c in C.items()}; PTS={n:c['pts'] for n,c in C.items()}
RARE={'Cruise Ship'}
KEYS=[k.rsplit('|',1)[0] for k in PO if k.endswith('|1')]
ODDS=[[.6,.4,0],[.3,.6,.1],[0,0,1]]
LATE=7
def tier(n): return 1 if n<4 else 2 if n<LATE else 3
def draw(key,t,own,n,odds,mixed):
    pool=PO[key+'|%d'%(2 if (t==3 and mixed) else t)]
    if t==3 and mixed: pool=list(dict.fromkeys(pool+PO[key+'|3']))
    left=[c for c in pool if (c not in own or random.random()<.35) and (c not in RARE or random.random()<.35)]
    if len(left)<n: left=[c for c in pool]
    out=[]
    for _ in range(min(n,len(left))):
        r=random.random();w=0 if r<odds[0] else 1 if r<odds[0]+odds[1] else 2
        of=[c for c in left if T[c]==w]
        if not of and not(t==3 and not mixed): of=[c for c in left if T[c]!=2]
        g=random.choice(of or left); left.remove(g); out.append(g)
    return out
def run(target,parts,v,horizon=16):
    i=random.randrange(len(P['starts'])); own=set(P['starts'][i]); need=set(parts); want=need|{target}
    home=P['cap'][i]; done={}; 
    for n in range(1,horizon+1):
        if need<=own and 'p' not in done: done['p']=n
        if want<=own and 'i' not in done: done['i']=n
        if len(done)==2: break
        t=tier(n)
        # a beaten station's 3 cards, a third of the rounds' ends from challenge 3
        def pick(cards,k=1):
            for _ in range(k):
                g=[c for c in cards if c in want and c not in own]
                g.sort(key=lambda c:(c==target,))
                if g: own.add(g[0])
        if n>=3 and n%2==1:
            st='station|'+random.choice(STN); pick([c for c in draw(st,min(t,2) if v.get('mixed') else t,own,3,ODDS[t-1],0) if t==1 or T[c]>0])
        if random.random()<.37:   # the board's finds
            tr=0 if (n<8 or random.random()<.5) else random.choice([1,1,2])
            own.add(random.choice([c for c in C if T[c]==tr and c not in own] or ['Water']))
        offers=[]
        kinds=KEYS[:]; random.shuffle(kinds)
        cnt=(2 if t<3 else 3)+v.get('more',0)
        for j,k in enumerate(kinds[:cnt]):
            tt=t
            if t==3 and j<v.get('low',0): tt=v.get('lowt',2)
            if t==3 and j<v.get('low',0) and v.get('lowt')=='both': tt=random.choice([1,2])
            offers.append((k,tt))
        if random.random()<v.get('craft',0): offers[-1]=('recipe',random.choice(CR[t]))
        b=v['buys']; b=int(b)+(random.random()<b-int(b))
        while b>0 and offers:
            b-=1
            def worth(o):
                k,tt=o
                if k=='recipe':
                    pool=[tt]+C[tt]['parts']; return sum(c in want and c not in own for c in pool)*3/len(pool)
                od=v['late'] if (tt==3 and v.get('late')) else ODDS[tt-1]
                pool=list(dict.fromkeys(PO[k+'|2']+PO[k+'|3'])) if tt==3 and v.get('late') else PO[k+'|%d'%tt]
                s=0
                for x in range(3):
                    of=[c for c in pool if T[c]==x]
                    if of: s+=od[x]*sum((1 if c!=target else .8) for c in of if c in want and c not in own)/len(of)
                return s
            o=max(offers,key=worth); 
            if worth(o)==0: break
            offers.remove(o); k,tt=o
            if k=='recipe':
                pool=[tt]+C[tt]['parts']; random.shuffle(pool); got=pool[:3]
            else:
                late=tt==3 and v.get('late'); got=draw(k,tt,own,v.get('size',3),v['late'] if late else ODDS[tt-1],bool(late))
            pick(got,v.get('take',1))
    return done
STN=[k.split('|')[1] for k in KEYS if k.startswith('station')]
REC={n:c['parts'] for n,c in C.items() if len(c['parts'])>=2 and all(p in C for p in c['parts'])}
CR={1:[n for n in REC if T[n]==1 and PTS[n]<=12],2:[n for n in REC if T[n]==1 or PTS[n]<=21],3:[n for n in REC if T[n]==2 and n not in RARE]}
def flex(v,horizon=16):
    i=random.randrange(len(P['starts'])); own=set(P['starts'][i]); target=None; ed=v.get('edit') or {}; big=[(n,set(ed.get(n,REC[n]))) for n in REC if T[n]==2 and n not in RARE]; hist={}
    home=P['cap'][i]; done={}; 
    for n in range(1,horizon+1):
        a=[x for x,p in big if p<=own]
        hist[n]=(len(a)>0, any(PTS[x]>=22 for x in a), any(x in own for x in a), len(a))
        near=sorted(big,key=lambda b:(len(b[1]-own)==0,len(b[1]-own)+(b[0] not in own)*.5,-PTS[b[0]]))[:3]
        want=set().union(*[p|{x} for x,p in near])
        t=tier(n)
        # a beaten station's 3 cards, a third of the rounds' ends from challenge 3
        def pick(cards,k=1):
            for _ in range(k):
                g=[c for c in cards if c in want and c not in own]
                g.sort(key=lambda c:(T[c]==2,))
                if g: own.add(g[0])
        if n>=3 and n%2==1:
            st='station|'+random.choice(STN); pick([c for c in draw(st,min(t,2) if v.get('mixed') else t,own,3,ODDS[t-1],0) if t==1 or T[c]>0])
        if random.random()<.37:   # the board's finds
            tr=0 if (n<8 or random.random()<.5) else random.choice([1,1,2])
            own.add(random.choice([c for c in C if T[c]==tr and c not in own] or ['Water']))
        offers=[]
        kinds=KEYS[:]; random.shuffle(kinds)
        cnt=(2 if t<3 else 3)+v.get('more',0)
        for j,k in enumerate(kinds[:cnt]):
            tt=t
            if t==3 and j<v.get('low',0): tt=v.get('lowt',2)
            if t==3 and j<v.get('low',0) and v.get('lowt')=='both': tt=random.choice([1,2])
            offers.append((k,tt))
        if random.random()<v.get('craft',0): offers[-1]=('recipe',random.choice(CR[t]))
        b=v['buys']; b=int(b)+(random.random()<b-int(b))
        while b>0 and offers:
            b-=1
            def worth(o):
                k,tt=o
                if k=='recipe':
                    pool=[tt]+C[tt]['parts']; return sum(c in want and c not in own for c in pool)*3/len(pool)
                od=v['late'] if (tt==3 and v.get('late')) else ODDS[tt-1]
                pool=list(dict.fromkeys(PO[k+'|2']+PO[k+'|3'])) if tt==3 and v.get('late') else PO[k+'|%d'%tt]
                s=0
                for x in range(3):
                    of=[c for c in pool if T[c]==x]
                    if of: s+=od[x]*sum((1 if 1 else .8) for c in of if c in want and c not in own)/len(of)
                return s
            o=max(offers,key=worth); 
            if worth(o)==0: break
            offers.remove(o); k,tt=o
            if k=='recipe':
                pool=[tt]+C[tt]['parts']; random.shuffle(pool); got=pool[:3]
            else:
                late=tt==3 and v.get('late'); got=draw(k,tt,own,v.get('size',3),v['late'] if late else ODDS[tt-1],bool(late))
            pick(got,v.get('take',1))
    return hist

def job(a):
    global LATE
    name,v,n=a; LATE=v.get('from',7); random.seed(5)
    h=[flex(v) for _ in range(n)]
    return name,[[round(100*sum(x[k][j] for x in h)/n) if j<3 else round(sum(x[k][3] for x in h)/n,1) for j in range(4)] for k in(4,7,10,14)]
if __name__=='__main__':
    t0=time.time()
    ed={'Museum':['Building','Fossil','Wheel'],'Éclair':['Dough','Milk','Chocolate'],'Car':['Engine','Wheel','Rubber'],'Chicken':['Farm','Egg'],'Cow':['Farm','Bone'],'Apple Pie':['Dough','Apple'],'Banana Bread':['Dough','Banana'],'Speedboat':['Canoe','Engine'],'Tractor':['Engine','Wheel','Steel'],'Biofuel':['Grain','Seaweed'],'Building':['Steel','Glass','Concrete'],'Dough':['Flour','Water'],'Cruise Ship':['Speedboat','Stainless Steel','Satellite Dish','Trumpet']}
    V={'your pace, now':dict(buys=.55),'hunter, now':dict(buys=1.),
     'mix .1/.3/.6':dict(buys=1.,late=[.1,.3,.6],mixed=1),'mix .2/.4/.4':dict(buys=1.,late=[.2,.4,.4],mixed=1),
     '1 of 3 is tier II':dict(buys=1.,low=1),'2 of 3 are tier II':dict(buys=1.,low=2),'tier III from ch 10':dict(buys=1.,**{'from':10}),
     '3+1 tier II':dict(buys=1.,more=1,low=1),'1 tier II, your pace':dict(buys=.55,low=1),
     'recipe edits only':dict(buys=1.,edit=ed),'tier II + edits':dict(buys=1.,low=1,edit=ed),'3+1 + edits':dict(buys=1.,more=1,low=1,edit=ed)}
    with Pool(2) as p: res=p.map(job,[(k,v,1500) for k,v in V.items()],1)
    print('challenge 4/7/10/14: [any tier3 recipe parts %, a 22+ pt one %, with its item %, how many]')
    [print('%-22s'%a,b) for a,b in res]; print(round(time.time()-t0),'s')
