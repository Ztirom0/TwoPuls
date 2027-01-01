"""Sculpt the Doppelpuls stalker and bake weighted Godot ArrayMeshes."""
from pathlib import Path
import subprocess
import sys
import tempfile

import numpy as np
from skimage.measure import marching_cubes
from scipy.ndimage import map_coordinates
import fast_simplification as fs
V=lambda p:np.asarray(p,dtype='f')
def smooth(x):
    y=np.clip(x,0,1)
    return y*y*(3-2*y)
def grid(lo,hi,step):
    global org,v,res
    org=V(lo);res=step;v=np.full(np.ceil((V(hi)-org)/res).astype(int),.25,'f')
# Smooth unions and cuts operate only within each shape's bounding box.
# The same field supplies the final normals and three-scale occlusion.
def line(a,b,r,t=None,k=.018,scale=(1,1,1),sub=False):
    a=V(a);b=V(b);s=V(scale)
    t=t if t is not None else r
    pad=(max(t,r)+k+res*3)*s
    a0=np.maximum(0,np.floor((np.minimum(a,b)-pad-org)/res).astype(int))
    a1=np.minimum(np.asarray(v.shape),np.ceil((np.maximum(a,b)+pad-org)/res).astype(int))
    ix=tuple(slice(i,j) for i,j in zip(a0,a1))
    u=(b-a)/s
    x,y,z=[((np.arange(a0[i],a1[i],dtype='f')*res+org[i]-a[i])/s[i]).reshape((-1 if i==0 else 1,-1 if i==1 else 1,-1 if i==2 else 1)) for i in range(3)]
    p=np.clip((x*u[0]+y*u[1]+z*u[2])/(u.dot(u)+1e-10),0,1)
    d=np.sqrt((x-p*u[0])**2+(y-p*u[1])**2+(z-p*u[2])**2)-r-p*(t-r)
    d*=s.min();c=-v[ix] if sub else v[ix]
    val=np.minimum(c,d)-np.maximum(k-abs(c-d),0)**2/(4*k)
    v[ix]=-val if sub else val
def bulb(c,rad,k=.01,sub=False):line(c,c,max(rad),None,k,V(rad)/max(rad),sub)
def save(name,target):
    points,tri,_,_=marching_cubes(v,0,allow_degenerate=False)
    print(name,len(points),len(tri),flush=True)
    if len(tri)>target:points,tri=fs.simplify(points,tri,target_count=target,agg=5)
    normal=V([map_coordinates(c,points.T,order=1) for c in np.gradient(v)]).T
    normal/=np.maximum(np.linalg.norm(normal,axis=1,keepdims=True),.00001)
    flip=np.mean(np.sum(np.cross(points[tri[:,1]]-points[tri[:,0]],points[tri[:,2]]-points[tri[:,0]])*normal[tri[:,0]],axis=1))>0
    if flip:tri=tri[:,::-1]
    ao=np.zeros(len(points))
    for distance in (2.,5.,12.):
        q=map_coordinates(v,(points+distance*normal).T,order=1)
        ao+=np.clip(1.-q/(distance*res),0,1)/3.
    pts=V(points*res+org)
    x,y,z=pts.T
    weights=np.zeros((len(pts),17),'f')
    def split(a,b,mask):
        weights[:,b]=mask*weights[:,a]
        weights[:,a]-=weights[:,b]
    # Bone order matches make_creature() in scripts/actors.gd. Transfer
    # weight down each chain so it remains normalized across pivots.
    if name=='skull':
        weights[:,3]=1
        split(3,4,smooth((-.056-y-.008*(1-z/.13))/.079))
    else:
        weights[:,0]=1
        split(0,1,smooth((y-.96)/.25))
        split(1,2,smooth((y-1.6)/.17)*smooth((.25-abs(x))/.18))
        split(2,3,smooth((y-1.716)/.121))
        for s,b in ((-1,5),(1,11)):
            a=s*x
            split(1,b,smooth((a-.203-.12*(1.68-y))/.133)*smooth((y-1.18)/.21))
            # The entire forearm projects clear of the hip at rest.
            sel=(a>.38)&(y<1.38)
            weights[sel]=0
            weights[sel,b]=1
            split(b,b+1,smooth((1.17-y)/.162))
            split(b+1,b+2,smooth((.631-y)/.13))
            split(0,b+3,smooth((1.063-y+.53*(a-.091))/.164)*smooth(a/.04))
            split(b+3,b+4,smooth((.65-y)/.19))
            split(b+4,b+5,smooth((.178-y)/.106))
    idx=weights.argsort(axis=1)[:,-4:]
    w=np.take_along_axis(weights,idx,axis=1)
    cols=np.column_stack([1-ao,pts[:,0]*.5+.5,pts[:,1]*.4,pts[:,2]+.45])
    with open(out / (name+'.dat'),'wb') as fd:
        np.array([len(points),tri.size],'<i4').tofile(fd)
        for arr,typ in [(pts,'f'),(normal,'f'),(cols,'f'),(idx,'i4'),(w,'f'),(tri,'i4')]:np.ascontiguousarray(arr,dtype=typ).tofile(fd)

def hull():
    grid((-.97,-.05,-.46),(.97,1.982,.61),.0067)
    line((0,.975,-.011),(0,1.44,-.072),.143,.107,.04,(1,1,.92))
    bulb((0,.997,-.02),(.189,.126,.133),.028)
    bulb((0,1.509,-.094),(.263,.302,.187),.061)
    line((0,1.611,-.091),(0,1.823,.125),.139,.083,.045)
    for i in range(10):
        y=1.177+.061*i
        bulb((0,y,-.185-.11*np.sin((i-1)*.349)),(.027,.043,.039),.021)
    for s in [-1,1]:
        def tip(x,y,z):return (x*s,y,z)
        def T(a,b,*args):line(tip(*a),tip(*b),*args)
        T((.065,1.66,-.153),(.31,1.648,-.018),.139,.095,.056)
        T((.073,1.72,-.16),(.239,1.686,-.114),.1,.105,.05)
        T((.035,1.572,.102),(.314,1.672,.059),.036,.047,.03)
        T((.072,1.624,.074),(.073,1.81,.141),.044,.031,.023)
        T((.096,1.117,.035),(.149,1.376,.057),.048,.055,.025)
        for i in range(7):
            x=.134+.017*i;y=1.207+.055*i;z=.06+.046*np.sin(.39*i)
            T((.013,y+.07,z),(.125,y,z+.014),.018,.023,.019)
            T((.125,y,z+.014),(x,y-.031,.021-.009*i),.023,.022,.021)
            T((x,y-.031,.021-.009*i),(x*.95,y+.039,-.126),.022,.031,.015)
        for j in range(4):
            x=.192+j*.033;y=1.723-j*.01
            T((x-.069,y-.041,-.165),(x+.027,y+.056,-.216),.061,.026,.026)
            T((x+.027,y+.056,-.216),(x+.05+.011*j,y+.187-j*.028+.026*s,-.281),.026,.004,.009)
        # Posterior, medial and anterior deltoid heads, radial/ulnar muscle groups.
        T((.273,1.645,.015),(.417,1.456,-.029),.115,.083,.036)
        T((.385,1.553,-.023),(.508,1.087,-.085),.083,.044,.022)
        T((.379,1.519,.025),(.446,1.337,.014),.066,.055,.026)
        T((.446,1.337,.014),(.5,1.09,-.04),.055,.019,.016)
        T((.418,1.522,-.064),(.495,1.217,-.125),.063,.036,.03)
        T((.518,1.1,-.101),(.537,1.116,-.16),.048,.018,.019)
        T((.508,1.082,-.087),(.536,.932,-.026),.053,.074,.022)
        T((.536,.932,-.026),(.547,.562,.076),.074,.039,.017)
        T((.482,1.011,-.078),(.498,.864,.018),.032,.039,.012)
        for k in range(3):
            T((.476+.041*k,.936,.034),(.525+.023*k,.531,.104),.022,.008,.009)
        # Large palm with opposed thumb and hooked, uneven fingers.
        T((.547,.568,.076),(.562,.438,.111),.051,.085,.025,(1,1,.53))
        T((.515,.531,.091),(.432,.447,.146),.037,.023,.013)
        T((.432,.447,.146),(.421,.39,.2),.023,.017,.007)
        for i in range(4):
            x=.505+.038*i;h=[.205,.257,.227,.162][i];u=(i-1.42)*.031
            T((.536+i*.01,.56,.091),(x,.422,.142),.009,.013,.008)
            T((x,.435,.115),(x+u,.444-h*.55,.126),.023,.017,.008)
            T((x+u,.444-h*.55,.126),(x+u*1.17,.44-h*.93,.178),.018,.014,.006)
            T((x+u*1.17,.44-h*.93,.178),(x+u,.44-h,.221),.014,.011,.006)
        # Glute, groin, hamstring, patella and tibial ridge.
        T((.103,1.015,-.034),(.158,.763,.019),.117,.098,.034,(1,1,1.21))
        T((.16,.776,.018),(.167,.558,.073),.099,.062,.032)
        T((.166,.941,.033),(.172,.766,.091),.06,.067,.019)
        T((.172,.766,.091),(.159,.565,.104),.067,.033,.016)
        T((.117,.922,-.103),(.157,.585,.011),.062,.037,.023)
        T((.167,.565,.073),(.18,.397,-.037),.07,.064,.017)
        T((.18,.397,-.037),(.182,.128,-.102),.061,.037,.019)
        T((.17,.564,.133),(.17,.519,.136),.036,.034,.013)
        T((.17,.519,.136),(.176,.154,-.056),.033,.013,.015)
        T((.173,.462,-.045),(.18,.34,-.103),.068,.057,.018)
        T((.18,.34,-.103),(.184,.117,-.136),.057,.022,.012)
        T((.18,.141,-.101),(.181,.059,-.11),.043,.053,.013)
        T((.181,.065,-.107),(.182,.045,.086),.054,.069,.014,(1,.63,1))
        for j in range(4):
            x=.135+.032*j
            T((x,.04,.05),(x+.005*(j-2),.031,.16-.016*j),.025,.018,.009)
    save('hull',65000)

def skull():
    grid((-.192,-.216,-.186),(.192,.236,.214),.00131)
    # Neurocranium, narrowed temporal fossa, muzzle, angle and point of jaw.
    bulb((-.003,.067,-.019),(.134,.152,.135))
    bulb((.002,.048,.053),(.122,.108,.089),.039)
    bulb((0,.111,.065),(.115,.087,.07),.022)
    bulb((0,-.013,.064),(.086,.08,.08),.025)
    bulb((0,-.106,.037),(.088,.064,.067),.022)
    bulb((.001,-.156,.098),(.051,.031,.034),.011)
    line((0,.062,.131),(0,-.004,.17),.014,.016,.009,(.79,1,1))
    for s in [-1,1]:
        def tip(x,y,z):return (x*s,y,z)
        def T(a,b,*args):line(tip(*a),tip(*b),*args)
        def B(a,*args):bulb(tip(*a),*args)
        T((.066,-.016,.063),(.088,-.099,.028),.044,.027,.014)
        T((.088,-.099,.028),(.027,-.156,.085),.027,.031,.017)
        T((.093,-.012,.076),(.079,-.121,.056),.033,.013,.012)
        T((.104,-.001,.062),(.046,-.024,.112),.031,.02,.018)
        T((.113,.011,.043),(.074,.006,.107),.028,.02,.013)
        T((.067,-.049,.1),(.029,-.021,.14),.016,.011,.009)
        T((.071,-.056,.088),(.073,-.118,.085),.013,.009,.009)
        T((.021,.066,.132),(.066,.075+.005*s,.113),.018,.021,.017)
        T((.066,.075+.005*s,.113),(.106,.06,.076),.021,.013,.016)
        T((.018,.029,.135),(.048,.011,.124),.012,.013,.011)
        T((.048,.011,.124),(.088,.016,.109),.013,.009,.01)
        T((.018,.051,.14),(.036,.117,.126),.009,.003,.006)
        T((.021,-.009,.15),(.011,-.014,.17),.01,.012,.007)
        T((.006,-.013,.161),(.012,-.041,.149),.004,.006,.006)
        T((.008,-.021,.173),(.016,-.016,.16),.006,.004,.003,(1,1,1),True)
        T((.03,.035,.15),(.069,.041+.004*s,.129),.021,.032,.01,(1,.9,1.36),True)
        B((.117,.005,-.004),(.031,.054,.021),.009)
        B((.133,.008,.019),(.018,.034,.014),.005,True)
        T((.116,-.036,.025),(.125,.013,.003),.011,.016,.01)
        # Thin lip ridges, slashing corners, sunken temples and fissures.
        T((.0,-.041,.147),(.034,-.045,.139),.012,.013,.01)
        T((.034,-.045,.139),(.059,-.069,.115),.013,.008,.009)
        T((.0,-.146,.119),(.04,-.136,.109),.012,.01,.007)
        T((.04,-.136,.109),(.061,-.104,.097),.01,.012,.008)
        for j in range(3):
            T((.032+j*.009,-.018,.137-j*.003),(.067+j*.007,-.103,.094-j*.007),.0047,.002,.003)
    # Excised throat joined to an oval lip aperture, receding towards the molars.
    line((0,-.092,.022),(0,-.092,.197),.053,.066,.004,(1,.818,1),True)
    for s in [-1,1]:
        line((.045*s,-.067,.14),(.067*s,-.079,.09),.011,.015,.006,(1,1.22,1),True)
    save('skull',46000)

if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit("Pass the path to the Godot console executable.")
    script = Path(__file__).resolve().with_name("pack.gd")
    project = script.parents[2]
    with tempfile.TemporaryDirectory(prefix="stalker_") as folder:
        out = Path(folder)
        hull()
        skull()
        subprocess.run([sys.argv[1], "--headless", "--path", str(project),
                        "--script", str(script), "--", folder], check=True)
