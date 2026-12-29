"""Balancing-Schaetzung Himmelswall über alle 48 Stockwerke. Rechnet Welle fuer Welle, kein Spielcode.
Alle Werte stehen in P. Aufruf: python3 tests/gesamtlauf.py. Die ersten drei Stockwerke rechnet balancing.sh mit den echten Spielregeln."""
import math, copy
P=dict(
 ende=48, mindest=3, zone=6,
 # Gegner
 hp0=150, hp_g=1.77, geld0=30, geld_g=1.50,
 welle_plus=0.10, anf_hp=1.5, anf_geld=2.0, boss_hp=2.2, boss_geld=4.0,
 # Zeit
 t_min=36, t_plus=1.6, t_anlauf=14, t_grenze=80, t_grenze_anf=110, pause=20,
 # Eigene Staerke
 dps0=8.4, schmiede_d=1.10, schmiede_c0=14, schmiede_g=1.17,
 meister_d=0.25, meister_max=5, skill=0.025, punkte=3, punkte_schicht=5, preis_waffe=1.0, preis_ruf=1.2, preis_meister=2.0,
 # Tuerme
 werk_d=1.10, werk_c0=12, werk_g=1.18, turm_basis=0.17, turm_art=9.0, ausbau=[1,1.6,2.4],
 stock_wellen=3.4, stock_plus=0.1,
 # Spieler
 hp_n=[1,1.8,2.6,3.4], geld_n=[1,1.1,1.2,1.3], koop=0.95,
 # Prestige
 spl_f=10, spl_e=1.16, fund_c0=4, fund_g=1.39, fund_schaden=0.25, fund_geld=0.25, schicht=0.08, sockel_ab=5, rabatt=0.4, startgeld=60,
)
WAFFEN_AB=[1,2,5,6,8,9,10,11,13,14,15,17,18,20,21,22,24,25,27,28,30,32,33,35,36,38,39,41,43,45]
WAFFEN=[(f,5.8**(i/29)) for i,f in enumerate(WAFFEN_AB)]          # Grundstaerke 1,0 bis 5,8
RUFE_AB=[4,7,12,16,19,23,26,29,31,34,37,40,42,44,46]
RUFE=[(f,.045+.004*i) for i,f in enumerate(RUFE_AB)]             # Anteil am eigenen Schaden, zusammen gut 1,1
SLOTS=[2,6,10,13,16,19,23,27,31,35,39,43]
TURM_AB=[2,5,8,10,13,15,18,21,25,28,30,33,36,41,47]
TURMART=[(f,P['turm_art']**(i/14)) for i,f in enumerate(TURM_AB)]
def wellen(f): return {1:3,2:4}.get(f,5 if f<=18 else 6 if f<=30 else 7)
def boss(f): return f%P['zone']==0
def stufe(n,d,c0,g,k=20):
    """Kosten der naechsten Stufe und Staerke: ab Stufe k halb so grosse, billigere Schritte"""
    if n<k: return c0*g**n, d**n
    e=k+(n-k)/2; return c0*g**e*.48, d**e
class Lauf:
    def __init__(s,p,n=1,treff=.7,schaden=0,geldl=0,start=1,strat='mix',rekord=0,lauf=1):
        s.p=p;s.n=n;s.treff=treff;s.ds=schaden;s.gl=geldl;s.f=start;s.strat=strat
        s.w=1;s.t=0;s.m=0;s.S=0;s.W=0;s.waffe=0;s.me=0;s.pt=p['punkte']*(start-1+(start-1)//P['zone'])+p['punkte_schicht']*(lauf-1);s.ruf=0;s.turm=0;s.ab=0
        s.log=[];s.ftime={start:0};s.fehl=0;s.anf=False;s.bau=0;s.rekord=rekord;s.lauf=lauf;s.sturm=0;s.kauf=[]
        if start>1: s.waffe=sum(f<=start for f in WAFFEN_AB)-1; s.ruf=sum(f<=start for f in RUFE_AB); s.m=s.geld(start,1)*s.p['startgeld']; s.einkaufen()
    def eink(s,f): return s.p['geld0']*s.p['geld_g']**(f-1)
    def geld(s,f,w):
        a=s.eink(f)*(1+s.p['welle_plus']*(w-1))
        if w==wellen(f): a*=s.p['boss_geld'] if boss(f) else s.p['anf_geld']
        return a*s.p['geld_n'][s.n-1]*(1+s.p['fund_geld'])**s.gl
    def hp(s,f,w):
        a=s.p['hp0']*s.p['hp_g']**(f-1)*(1+s.p['welle_plus']*(w-1))
        if w==wellen(f): a*=s.p['boss_hp'] if boss(f) else s.p['anf_hp']
        return a*s.p['hp_n'][s.n-1]
    def dps(s,teile=False):
        p=s.p; perm=(1+p['fund_schaden'])**s.ds*(1+p['schicht']*(s.lauf-1))
        e=p['dps0']*s.treff/.7*WAFFEN[s.waffe][1]*(1+p['meister_d']*s.me)*stufe(s.S,p['schmiede_d'],1,2)[1]*(1+p['skill']*s.pt)*perm
        e*=1+sum(r for _,r in RUFE[:s.ruf])
        e*=1 if s.n==1 else s.n*p['koop']
        art=max([k for fl,k in TURMART if fl<=s.f],default=0)
        t=p['dps0']*p['turm_basis']*s.turm*art*p['ausbau'][s.ab]*stufe(s.W,p['werk_d'],1,2)[1]*perm*(1+p['skill']*.5*s.pt)*p['hp_n'][s.n-1]
        return (e,t) if teile else e+t
    def stock(s): return (s.p['rabatt'] if s.f<s.rekord else 1)*s.eink(s.f)*(s.p['stock_wellen']+s.p['stock_plus']*(s.f-1))
    def angebote(s):
        p=s.p;o=[('Schmiede',stufe(s.S,1,p['schmiede_c0'],p['schmiede_g'])[0])]
        if s.waffe+1<len(WAFFEN) and WAFFEN[s.waffe+1][0]<=s.f: o.append(('Waffe',s.eink(WAFFEN[s.waffe+1][0])*p['preis_waffe']))
        if s.me<p['meister_max'] and s.f>=4: o.append(('Meister',s.eink(WAFFEN[s.waffe][0])*p['preis_meister']*2.0**s.me))
        if s.ruf<len(RUFE) and RUFE[s.ruf][0]<=s.f: o.append(('Ruf',s.eink(RUFE[s.ruf][0])*p['preis_ruf']))
        if s.turm<len(SLOTS) and SLOTS[s.turm]<=s.f: o.append(('Turm',s.eink(SLOTS[s.turm])*1.2))
        if s.turm:
            o.append(('Werkstatt',stufe(s.W,1,p['werk_c0'],p['werk_g'])[0]))
            if s.ab<2 and s.f>=(4,15)[s.ab]: o.append(('Ausbau',s.eink((4,15)[s.ab])*1.2*s.turm))
        if s.strat=='waffen': o=[x for x in o if x[0] not in('Turm','Werkstatt','Ausbau')]
        if s.strat=='tuerme': o=[x for x in o if x[0] in('Turm','Werkstatt','Ausbau')] or o
        return o
    def tu(s,k,r=1):
        if k=='Schmiede': s.S+=r
        elif k=='Waffe': s.waffe+=r; s._m=(s.me if r>0 else 0); s.me=max(0,s.me-1) if r>0 and s.waffe%5==0 else s.me
        elif k=='Meister': s.me+=r
        elif k=='Ruf': s.ruf+=r
        elif k=='Turm': s.turm+=r
        elif k=='Werkstatt': s.W+=r
        elif k=='Ausbau': s.ab+=r
    def wert(s,k,c):
        z=(s.S,s.W,s.waffe,s.me,s.ruf,s.turm,s.ab);a=s.dps();s.tu(k);b=s.dps();s.S,s.W,s.waffe,s.me,s.ruf,s.turm,s.ab=z
        return math.log(b/a)/c if b>a else 0
    def bereit(s):
        f=s.f+1;return s.hp(f,wellen(f)-1)/s.dps()+s.p['t_anlauf']<(s.p['t_grenze']+2*s.p['t_plus']*f)*.95
    def einkaufen(s):
        while True:
            if s.anf and s.f<P['ende'] and s.bereit():
                teile=4 if s.f>=4 else 1
                if s.m>=s.stock()/teile:
                    s.m-=s.stock()/teile;s.bau+=1
                    if s.bau<teile: s.kauf.append((s.t,'Bauabschnitt %d'%s.bau));continue
                    s.bau=0;s.f+=1;s.w=1;s.anf=False;s.ftime[s.f]=s.t;s.kauf.append((s.t,'Stockwerk %d'%s.f))
                    s.t+=8;continue
                return
            o=s.angebote();k,c=max(o,key=lambda x:s.wert(*x))
            if c>s.m: return
            s.m-=c;s.tu(k);s.kauf.append((s.t,k))
    def welle(s):
        f,w=s.f,s.w
        if w<1: f,w=max(1,f-1),max(1,wellen(max(1,f-1))-1)
        if s.lauf>1 and w==1 and f==s.f and not s.anf:
            N=wellen(f);ges=sum(s.hp(f,i) for i in range(1,N+1));T=ges/s.dps()+s.p['t_anlauf']
            if T<(s.p['t_grenze']+2*s.p['t_plus']*f)*(1.6 if f<s.rekord else .8):
                s.sturm+=1;s.t+=max(s.p['t_min']+s.p['t_plus']*f+6,T)+s.p['pause'];s.m+=sum(s.geld(f,i) for i in range(1,N+1))
                s.pt+=(2 if boss(f) else 1)*s.p['punkte'];s.anf=True;s.w=N-1
                if f==P['ende']:return 'ENDE'
                s.einkaufen();return
        letzte=w==wellen(f)
        T=s.hp(f,w)/s.dps()+s.p['t_anlauf'];g=s.p['t_grenze_anf'] if letzte else s.p['t_grenze']
        g+=2*s.p['t_plus']*f
        if boss(f) and letzte:g*=1.3
        if T<=g:
            s.t+=max(s.p['t_min']+s.p['t_plus']*f,T)+s.p['pause'];s.m+=s.geld(f,w)
            if letzte and f==s.f:
                if not s.anf: s.pt+=(2 if boss(f) else 1)*s.p['punkte']
                s.anf=True
                if f==P['ende']:return 'ENDE'
                s.w=wellen(f)-1
            else:s.w=min(s.w+1,wellen(s.f)) if not s.anf else wellen(s.f)-1
        else:
            s.fehl+=1;s.t+=g+s.p['pause'];s.m+=s.geld(f,w)*g/T*.8;s.w=max(0,s.w-1)
        s.einkaufen()
def spiel(p,n=1,treff=.7,plan='zeit',strat='mix',geduld=2.5,ziel=None,verbose=False,maxh=80):
    T=0;ds=gl=0;best=0;runs=[];spl_ges=0
    guth=0;sockel=0
    while T<maxh*3600:
        start=1+sockel
        L=Lauf(p,n,treff,ds,gl,start,strat,best,len(runs)+1);best0=best;e=None
        while L.t<12*3600:
            e=L.welle()
            if e:break
            if L.f<P['ende'] and (L.f>=12 and L.anf or L.f>12) and (L.f>=best+p['mindest'] or L.f>=P['ende']-1 and L.f>best):
                # aufhoeren, wenn das aktuelle Stockwerk viel laenger dauert als sinnvoll
                h=ziel[len(runs)] if ziel and len(runs)<len(ziel) else None
                if h:
                    if L.f>=h and L.anf:break
                elif not ziel and L.t-L.ftime[L.f]>geduld*60*(6):break
        T+=L.t;a,b=L.dps(True)
        spl=round(p['spl_f']*p['spl_e']**(L.f-12))
        runs.append((L.f,L.t/60,T/3600,spl,b/(a+b),L.fehl,start,ds,gl,L))
        if e:return T/3600,runs
        guth+=spl;best=max(best,L.f)
        # abwechselnd Schaden / Geld / Sockel
        while True:
            opts=[(p['fund_c0']*p['fund_g']**ds,'d'),(p['fund_c0']*p['fund_g']**gl,'g')]
            c,k=min(opts)
            if c>guth:break
            guth-=c
            if k=='d':ds+=1
            else:gl+=1
        sockel=max(0,best-(p['sockel_ab'] if len(runs)<5 else p['sockel_ab']-1 if len(runs)<8 else p['sockel_ab']-2)-1)
    return None,runs
def zeige(titel,**k):
    p=k.pop('p',P);T,r=spiel(p,**k)
    print('\n==',titel,'Gesamt: %s h, Laeufe %d'%('%.1f'%T if T else '>80',len(r)))
    alt=0
    for i,(f,m,t,s,a,x,st,d,g,L) in enumerate(r,1):
        neu=L.ftime.get(alt+1,0)/60;alt=max(alt,f)
        ks=[0]+[k[0] for k in L.kauf]+[L.t];lk=max(b-a for a,b in zip(ks,ks[1:]))/60
        print('  neu ab %3.0f min, laengste Kaufpause %.1f (mittel %.1f), Sturm %d'%(neu,lk,L.t/60/len(set(ks)),L.sturm),end='')
        print('  Lauf %d: Start %2d bis %2d, %4.0f min, gesamt %4.1f h, Splitter %3d, Turmanteil %2.0f%%, Durchbrueche %d, Fund %d/%d'%(i,st,f,m,t,s,a*100,x,d,g))
    return r
def neu(r):
    alt=0;o=[]
    for x in r:
        L=x[-1];o.append(L.ftime.get(alt+1,L.t)/60);alt=max(alt,x[0])
    return o
if __name__=='__main__':
    r=zeige('Solo normal');L=r[0][-1]
    print('Stockwerk ab min:',{f:round(t/60,1) for f,t in L.ftime.items()})
    print('erste Kaeufe:',[(round(t/60,1),k) for t,k in L.kauf if t<1500])
    n=neu(r);print('bis neu:',[round(x) for x in n],'Anteil Wiederholung %.0f%%'%(100*sum(n)/60/r[-1][2]))
    for name,k in (('Zielt schwach',dict(treff=.5)),('Zielt stark',dict(treff=.9)),('ungeduldig 9 min',dict(geduld=1.5)),('geduldig 24 min',dict(geduld=4)),
      ('2 Spieler',dict(n=2)),('3 Spieler',dict(n=3)),('4 Spieler',dict(n=4)),('nur Waffen',dict(strat='waffen')),('nur Tuerme',dict(strat='tuerme'))):
        T,r=spiel(P,**k);q=neu(r)
        print('%-18s'%name,'Gesamt',T and round(T,1),'Laeufe',len(r),'1. Prestige min %d bei Stockw. %d'%(r[0][1],r[0][0]),'Stock2 %.1f Stock3 %.1f'%(r[0][-1].ftime.get(2,0)/60,r[0][-1].ftime.get(3,0)/60),'Turm max %.0f%%'%(100*max(x[4] for x in r)),'Durchbr.',sum(x[5] for x in r),'Wdh %.0f%%'%(100*sum(q)/60/(T or 80)))
