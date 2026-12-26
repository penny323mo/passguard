#!/usr/bin/env python3
"""Source of game/data/stages.json. Wave line: `time foes [>card] [?tip] [!due]`, foes = kind@column:across x deep[+depth], joined by commas.
kinds: l light, x axe, g giant, G general. Run it, then tests/tune.gd and tests/battle.sh."""
import json,os,re
K=dict(l='light',x='axe',g='giant',G='general'); R=os.path.dirname(os.path.abspath(__file__))+'/../game/data/stages.json'
def waves(t,more=0):
    o=[]
    for ln in t.strip().splitlines():
        p=ln.split(); w={'t':float(p[0]),'foes':[]}
        for f in p[1].split(','):
            m=re.fullmatch(r'([lxgG])@([\d.]+):(\d)x(\d)([+-][\d.]+)?',f); assert m,(ln,f); w['foes'].append([K[m[1]],float(m[2]),int(m[3]),int(m[4])+(more if m[1] in 'lx' and w['t']>10 else 0)]+([float(m[5])] if m[5] else []))
        for q in p[2:]: w[{'>':'card','?':'say','!':'due'}[q[0]]]=float(q[1:]) if q[0]=='!' else q[1:]
        o.append(w)
    assert all(a['t']<=b['t'] for a,b in zip(o,o[1:])); return o
S={}
def stage(id,seed,scene,start,hand,cards,txt,gate=5,more=0): S[id]=dict(mode=id[0],scene=scene,gate=gate,seed=seed,due=20,start=[[s.split('@')[0],s.split('@')[1]] for s in start.split()],hand=hand.split(),cards=cards.split(),waves=waves(txt,more))
AC='hero ice thunder fire arcane tornado'; BC='archer guard catapult cavalry'
stage('A01',101,'forest','hero@R4','',AC,'''
0 l@2:3x1-5 >ice ?tip_move
7 g@4:1x1 >hero
12 l@3:3x1 >thunder ?tip_enchant
16 l@2:3x2 >hero
23 x@4:3x1 >arcane
30 x@3:3x2 >fire
39 l@1.5:3x1,l@4.5:3x1 >arcane
46 G@2:1x1 >tornado ?tip_general
54 G@4:1x1 >hero
61 l@3:3x1''',more=1)
stage('A02',102,'forest','hero@R2 hero@R4','',AC,'''
0 l@1.6:3x1-5,l@4.4:3x1-5 >thunder
7 l@3:3x2 >fire
13 x@1.6:3x1 >hero
17 x@4.4:3x1 >ice
23 l@3:3x3 >arcane
30 l@1.6:3x2,l@4.4:3x2 >thunder
37 g@3:1x1 >hero
43 x@1.6:3x2 >fire
47 x@4.4:3x2 >arcane
54 l@3:3x3 >tornado
60 G@3:1x1 >ice ?tip_general
66 l@1.6:3x2,l@4.4:3x2 >hero
74 x@3:3x2''',more=1)
stage('A03',103,'forest','hero@R2 hero@R4','ice',AC,'''
0 l@3:3x2-5 >arcane
7 g@2:1x1 >hero
13 g@4:1x1 >thunder
19 l@1.6:3x2,l@4.4:3x2 >fire
26 g@3:2x1 >hero
33 x@3:3x2 >ice
39 g@1.8:1x1,g@4.2:1x1 >arcane
46 l@3:3x3 >tornado
52 x@1.6:3x2 >thunder
56 x@4.4:3x2 >hero
63 g@3:2x1 >fire
70 G@2:1x1 >hero ?tip_general
75 l@4:3x3 >ice
82 g@4:1x1,x@2:3x1''',more=1)
stage('A04',104,'fort','hero@R3 hero@R4','thunder',AC,'''
0 l@3:3x2-5 >fire
6 x@3:3x1 >hero
12 l@3:3x3 >ice
18 l@2.4:3x2,l@3.6:3x2 >arcane
25 g@3:1x1,x@3:3x1+1.5 >hero
32 x@2.4:3x2 >thunder
37 x@3.6:3x2 >fire
44 l@3:3x3,l@3:3x2+2 >hero
51 G@3:1x1 >arcane ?tip_general
57 x@3:3x3 >tornado
64 g@2.3:1x1,g@3.7:1x1 >ice
70 l@3:3x3,l@3:3x3+2 >hero
78 G@2.5:1x1,x@4:3x1 >tornado
85 x@3:3x2''',more=1)
stage('A05',105,'fort','hero@R2 hero@R4','fire',AC,'''
0 l@1.5:3x2-5 >ice
5 l@4.5:3x2 >thunder
11 x@1.5:3x1 >hero
15 x@4.5:3x1 >arcane
21 l@1.5:3x3 >hero
26 l@4.5:3x3 >fire
33 g@1.6:1x1 >thunder
37 g@4.4:1x1 >hero
44 x@1.5:3x2 >ice
48 x@4.5:3x2 >arcane
55 l@3:3x3 >tornado
60 G@1.8:1x1 >hero ?tip_general
65 l@4.5:3x3 >thunder
71 G@4.2:1x1 >fire
76 l@1.5:3x3 >tornado
83 x@1.5:3x2,x@4.5:3x2 >hero
91 g@3:2x1''',more=1)
stage('A06',106,'fort','hero@R2 hero@R3 hero@R4','ice',AC,'''
0 l@1.6:3x2-5,l@4.4:3x2-5 >thunder
7 x@3:3x2 >arcane
13 l@3:3x3 >hero
19 g@2:1x1,g@4:1x1 >fire
26 x@1.6:3x2 >hero
30 x@4.4:3x2 >ice
37 G@3:1x1 >thunder ?tip_general
42 l@1.5:3x3,l@4.5:3x3 >arcane
50 x@3:3x3 >hero
57 g@3:2x1 >fire
62 l@2:3x3,l@4:3x3 >tornado
69 G@2:1x1 >hero
74 G@4:1x1 >ice
80 x@1.6:3x2,x@4.4:3x2 >tornado
88 l@1.5:3x3,l@3:3x3,l@4.5:3x3 >thunder
96 g@2:1x1,G@3:1x1+1.5,g@4:1x1''',more=1)
stage('B01',201,'forest','archer@R2','guard',BC,'''
0 l@2:3x1-5 >archer ?tip_line
8 l@4:3x2 >catapult
16 x@2:3x2 >guard ?tip_merge
17 x@4:3x2 >guard
23 l@3:3x3 >cavalry
30 g@4:1x1 >archer
36 l@1.6:3x2,l@4.4:3x2 >archer
42 x@3:3x2 >catapult
50 G@3:1x1 >cavalry ?tip_general
57 l@1.8:3x3 >guard
61 x@4:3x2
66 g@2:1x1''')
stage('B02',202,'forest','archer@R2 archer@R4','guard',BC,'''
0 l@2:3x2-5 >guard
6 l@4:3x3 >archer
13 l@1.5:3x2,l@3:3x2,l@4.5:3x2 >catapult
21 x@2:3x2 >guard
25 x@4:3x3 >archer
32 l@3:3x3,l@1.5:3x3 >cavalry
39 g@2:1x1,x@4:3x2 >guard
46 l@1.5:3x3,l@4.5:3x3 >archer
53 x@3:3x3 >catapult
59 g@4:2x1 >cavalry
65 G@2:1x1 >guard ?tip_general
70 l@3:3x3,l@4.5:3x3 >archer
78 x@1.6:3x2,x@4.4:3x2''',more=1)
stage('B03',203,'forest','archer@R2 archer@R4 guard@F3','catapult',BC,'''
0 l@3:3x3-5 >guard
7 g@2:1x1 >archer
12 l@4:3x3 >catapult
18 g@4:2x1 >guard
24 l@1.5:3x3,l@3:3x2 >cavalry
31 x@2:3x3 >archer
36 x@4:3x2 >guard
43 g@3:2x1,g@1.5:1x1 >cavalry
50 l@1.5:3x3,l@3:3x3,l@4.5:3x3 >catapult
58 x@3:3x3 >archer
64 g@2:2x1 >guard
69 g@4:2x1 >cavalry
75 G@3:1x1 >guard ?tip_general
80 l@1.5:3x3,l@4.5:3x3 >archer
88 g@3:2x1,x@1.5:3x2''',more=1)
stage('B04',204,'fort','archer@R2 archer@R3 guard@F3','guard catapult',BC,'''
0 l@3:3x3-5 >archer
6 x@3:3x2 >guard
12 l@2.3:3x3,l@3.7:3x3 >guard
19 x@3:3x3 >archer
25 g@2.5:1x1,g@3.5:1x1,l@3:3x3+1.5 >cavalry
33 l@2:3x3,l@3:3x3,l@4:3x3 >catapult
41 x@2.4:3x2,x@3.6:3x2 >guard
48 G@3:1x1,l@3:3x3+1.5 >archer ?tip_general
56 l@2:3x3,l@3:3x3,l@4:3x3 >cavalry
63 g@3:2x1,x@3:3x3+1.5 >guard
71 x@3:3x3 >archer
77 G@2:1x1 >catapult
82 l@2:3x3,l@3:3x3,l@4:3x3 >cavalry
90 g@2:1x1,g@4:1x1,x@3:3x2''',more=1)
stage('B05',205,'fort','archer@R2 archer@R4 guard@F2 guard@F4','guard',BC,'''
0 l@1.5:3x3-5 >archer
5 l@4.5:3x3 >guard
11 x@1.5:3x2 >catapult
15 x@4.5:3x3 >guard
21 l@1.5:3x3,l@3:3x3 >archer
27 l@4.5:3x3,l@3:3x3+2 >cavalry
34 g@1.6:2x1 >guard
38 g@4.4:2x1 >archer
45 x@1.5:3x3,x@4.5:3x3 >cavalry
53 l@1.5:3x3,l@3:3x3,l@4.5:3x3 >catapult
60 G@1.8:1x1 >guard ?tip_general
64 x@4.2:3x3 >archer
70 G@4.2:1x1 >cavalry
74 l@1.5:3x3,l@1.5:3x3+1.5 >guard
80 l@4.5:3x3,l@4.5:3x3+1.5 >cavalry
88 x@1.5:3x2,g@3:2x1,x@4.5:3x2''',more=1)
stage('B06',206,'fort','archer@R2 archer@R3 archer@R4 guard@F2 guard@F4','guard catapult',BC,'''
0 l@2:3x3-5,l@4:3x3-5 >guard
7 x@3:3x3 >archer
13 l@1.5:3x3,l@4.5:3x3 >guard
19 g@2:1x1,g@4:1x1,l@3:3x3 >archer
26 x@1.5:3x3,x@4.5:3x3 >cavalry
33 l@1.5:3x3,l@3:3x3,l@4.5:3x3 >catapult
40 G@3:1x1,l@3:3x2+1.5 >guard ?tip_general
47 g@1.8:2x1,g@4.2:2x1 >archer
54 x@1.5:3x2,x@3:3x3,x@4.5:3x2 >cavalry
62 l@1.5:3x3,l@4.5:3x3 >guard
66 G@2:1x1,G@4:1x1 >cavalry
72 l@3:3x3 >cavalry
80 l@1.2:3x3,l@2.1:3x3,l@3:3x3,l@3.9:3x3,l@4.8:3x3 >cavalry !8
83 l@1.2:3x3,l@2.1:3x3,l@3:3x3,l@3.9:3x3,l@4.8:3x3 >guard !8
86 x@1.2:3x3,l@2.1:3x3,g@3:2x1,l@3.9:3x3,x@4.8:3x3 >cavalry !8''')
def siege(id,seed,scene,gate,time,think,start,deck,txt):
    """The player attacks. start and `+` lines: kind@cell[*tier | *element:tier]; `ride:n` a cavalry sortie down column n (0 = the busiest)."""
    def unit(s):
        k,c=s.split('@'); c,_,x=c.partition('*'); return [k,c]+([] if not x else [int(x)] if x.isdigit() else [x.split(':')[0],int(x.split(':')[1])])
    w=[]
    for ln in txt.strip().splitlines():
        p=ln.split(); o={'t':float(p[0])}
        for q in p[1:]:
            if q[0]=='?': o['say']=q[1:]
            elif q.startswith('ride:'): o['ride']=int(q[5:])
            else: o.setdefault('units',[]).append(unit(q))
        w.append(o)
    S[id]=dict(mode='C',scene=scene,gate=gate,seed=seed,time=time,think=think,start=[unit(s) for s in start.split()],hand=[],deck=deck.split(),cards=list(dict.fromkeys(deck.split())),waves=w)
siege('C01',301,'forest',22,120,0,'archer@R3','light axe light giant light axe','''
0 ?tip_siege
28 archer@R2
55 guard@F3
80 archer@R4''')
siege('C02',302,'forest',16,120,6,'archer@R2 archer@R4 guard@F3','light axe drum giant light axe light','''
0 ?tip_shift
22 guard@F2
45 archer@R3 guard@F4
75 archer@R2 archer@R4
95 guard@F3''')
siege('C03',303,'forest',17,130,6,'hero@R2*ice:1 hero@R4*thunder:1 guard@F3','light rocks axe giant light drum axe','''
0 ?tip_rocks
20 archer@R3
45 guard@F2 guard@F4
70 hero@R1*fire:1
95 archer@R3 guard@F3''')
siege('C04',304,'fort',13,130,6,'archer@R3*2 guard@F2 guard@F4 catapult@R5','light giant axe rocks light drum axe general','''
0 ?tip_spread
28 ride:0 ?tip_ride
50 archer@R1 guard@F3
72 ride:0
95 archer@R3 guard@F2 guard@F4''')
siege('C05',305,'fort',16,140,5,'archer@R2*2 hero@R4*ice:2 guard@F2 guard@F3 guard@F4','axe light rocks giant drum light axe general rocks','''
24 ride:0
40 catapult@R5
58 archer@R2 guard@F3
75 ride:0
92 archer@R1 guard@F2 guard@F4
115 ride:0''')
siege('C06',306,'fort',16,150,5,'archer@R2*2 archer@R4 guard@F2 guard@F3 guard@F4 catapult@R1','light giant rocks axe drum general light axe giant rocks','''
20 ride:0
42 hero@R3*thunder:2
62 guard@F2 guard@F4
80 ride:0
98 archer@R2 guard@F3
118 ride:0''')
# the three last cities have a warlord (PG-REQ-113): when he comes, in which column, how many times a general's strength
S['A06']['boss']={'col':3,'hp':4,'t':106}; S['B06']['boss']={'col':3,'hp':3,'t':94}; S['C06']['boss']={'col':0,'hp':0,'t':16}
# the last stand (PG-REQ-103): waves that grow until the gate falls. Strength comes from hp, so the crowd stays inside what a phone can show.
import random; g=random.Random(7); W=[]; deal='archer guard catapult archer guard cavalry archer catapult guard archer'.split()
for n in range(80):
    k=n+1; cols=[g.choice((1.4,2,3)),g.choice((3,4,4.6))]; foes=[]
    if k%10==0: foes=[['general',float(g.choice((2,3,4))),1,1],['light',3.0,3,2,1.5]]
    elif k%5==0: foes=[['giant',cols[0],1,1],['giant',cols[1],1,1]]+([['axe',3.0,3,1]] if k>12 else [])
    else:
        a='axe' if (k%3==0 and k>3) else 'light'; foes=[[a,float(cols[0]),3,min(3,1+k//4)]]+([['light',float(cols[1]),3,min(3,k//5)]] if k>=5 else [])
    W.append({'t':round(4+n*8.0,1),'foes':foes,'hp':round(1.0+.09*n+.0085*n*n,3),'card':deal[n%10],'due':9.0})
S['E01']={'mode':'B','endless':True,'scene':'fort','gate':5,'seed':901,'due':9.0,'start':[['archer','R2'],['archer','R4'],['guard','F3']],'hand':['guard','archer'],'waves':W,'cards':['archer','guard','catapult','cavalry']}
d={'_note':'Generated by tools/stages.py. foes = [kind, column 1-5, across, deep, extra depth]. card falls when the wave is wiped out, or at the latest `due` seconds after it entered (DEC-001).','order':{m:[k for k in S if k[0]==m] for m in 'ABCE'},**S}
s=json.dumps(d,ensure_ascii=False); s=re.sub(r'(\{"t":)',r'\n   \1',s); s=re.sub(r'(, )("[ABCE]\d\d": \{"mode")',r',\n \2',s); open(R,'w').write(s+'\n'); print({k:(len(v['waves']),sum(f[2]*f[3] for w in v['waves'] for f in w.get('foes',[]))) for k,v in S.items()})
