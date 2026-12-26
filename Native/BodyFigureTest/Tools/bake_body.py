"""Makes figure-body.dat, the body that Figure Test draws, from MakeHuman's
CC0 shape files (https://github.com/makehumancommunity/makehuman, LICENSE.ASSETS.md).
Only its CC0 assets are read; none of its AGPL program code is used.

    python3 -I bake_body.py <makehuman checkout> <figure-body.dat>
"""
import math, struct, sys

D = sys.argv[1].rstrip('/') + '/makehuman/data/'
def base():
    v=[];f=[];g=''
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append(tuple(map(float,p[1:4])))
        elif p[0]=='g': g=p[1]
        elif p[0]=='f' and g=='body': f.append([int(x.split('/')[0])-1 for x in p[1:]])
    return v,f
def target(n):
    d={}
    for l in open(D+'targets/'+n+'.target'):
        if l[0]=='#' or not l.strip(): continue
        p=l.split(); d[int(p[0])]=tuple(map(float,p[1:4]))
    return d
def mix(v,parts):
    v=[list(p) for p in v]
    for n,w in parts:
        if not w: continue
        for i,d in target(n).items():
            for k in range(3): v[i][k]+=w*d[k]
    return v
def macro(muscle,weight,ideal=1.0):
    # muscle, weight in 0...1, 0.5 = average
    def s(x,lo,mid,hi): return [(lo,max(0,1-2*x)),(mid,1-abs(2*x-1)),(hi,max(0,2*x-1))]
    out=[('macrodetails/%s-male-young'%r,1/3) for r in('african','asian','caucasian')]
    for m,a in s(muscle,'minmuscle','averagemuscle','maxmuscle'):
        for w,b in s(weight,'minweight','averageweight','maxweight'):
            if a*b:
                out.append(('macrodetails/universal-male-young-%s-%s'%(m,w),a*b))
                out.append(('macrodetails/proportions/male-young-%s-%s-idealproportions'%(m,w),a*b*ideal))
    return out

def joints():
    g='';j={}
    for l in open(D+'3dobjs/base.obj'):
        p=l.split()
        if p and p[0]=='g': g=p[1]
        elif p and p[0]=='f' and g.startswith('joint'): j.setdefault(g,set()).update(int(x.split('/')[0])-1 for x in p[1:])
    return j
def hull(P):
    P=sorted(set(P))
    def half(P):
        h=[]
        for p in P:
            while len(h)>1 and (h[-1][0]-h[-2][0])*(p[1]-h[-2][1])-(h[-1][1]-h[-2][1])*(p[0]-h[-2][0])<=0: h.pop()
            h.append(p)
        return h[:-1]
    h=half(P)+half(P[::-1]); return sum(math.dist(h[i],h[i-1]) for i in range(len(h)))
v0,f=base(); N=13380
E=sorted({tuple(sorted((q[i],q[i-1]))) for q in f for i in range(4)})
nb=[[] for _ in range(N)]
for a,b in E: nb[a].append(b); nb[b].append(a)
def smooth(w,n):
    for _ in range(n): w=[.5*w[i]+.5*sum(w[j] for j in nb[i])/len(nb[i]) if nb[i] else w[i] for i in range(N)]
    return w
J=joints()

HEIGHT = 175.0
CHEST, WAIST, HIPS = 126.5, 107.0, 90.0    # tape heights in cm

raw = mix(v0, macro(.85, .45))[:N]
low = min(p[1] for p in raw); S = HEIGHT / (max(p[1] for p in raw) - low)
full = mix(v0, macro(.85, .45))
V = [[p[0]*S, (p[1]-low)*S, p[2]*S] for p in raw]
def joint(k): return [(sum(full[i][a] for i in J[k])/len(J[k]) - (low if a == 1 else 0))*S for a in range(3)]

# How much each point belongs to an arm, 0 to 1, blended across the shoulder.
sh, el = joint('joint-l-shoulder'), joint('joint-l-elbow')
L = math.dist(sh, el); u = [(el[k]-sh[k])/L for k in range(3)]
def in_arm(p):
    q = [abs(p[0])-sh[0], p[1]-sh[1], p[2]-sh[2]]
    t = sum(q[k]*u[k] for k in range(3))
    away = math.dist(q, [t*c for c in u])
    return abs(p[0]) > 17 and t > 3 and (away < 11 or abs(p[0]) > 30) and p[1] > 60
arm = smooth([1.0 if in_arm(p) else 0.0 for p in V], 14)
fore = smooth([1.0 if in_arm(p) and sum((abs(p[0])-el[0], p[1]-el[1], p[2]-el[2])[k]*u[k] for k in range(3)) > 0 else 0.0 for p in V], 8)

def normals(V):
    n = [[0.0]*3 for _ in V]
    for q in f:
        a, b, c, d = (V[i] for i in q)
        p = [c[k]-a[k] for k in range(3)]; r = [d[k]-b[k] for k in range(3)]
        x = (p[1]*r[2]-p[2]*r[1], p[2]*r[0]-p[0]*r[2], p[0]*r[1]-p[1]*r[0])
        for i in q:
            for k in range(3): n[i][k] += x[k]
    return [[c/(math.hypot(*m) or 1) for c in m] for m in n]
def smooth3(F, n):
    cols = [smooth([d[k] for d in F], n) for k in range(len(F[0]))]
    return list(zip(*cols))
def bump(y, lo, peak, hi):
    if not lo < y < hi: return 0.0
    a = (peak-y)/(peak-lo) if y < peak else (y-peak)/(hi-peak)
    return (1-a*a)**2
Nrm = smooth3(normals(V), 12)
def inflate(lo, peak, hi, front, side, back):
    """Moves the skin outwards, level, by a different amount at the front, sides and back."""
    F = []
    for p, n, w in zip(V, Nrm, arm):
        axis = 2.0
        r = math.hypot(p[0], p[2]-axis) or 1; ux, uz = p[0]/r, (p[2]-axis)/r
        out = max(0.0, n[0]*ux + n[2]*uz)
        amount = side*ux*ux + (front if uz > 0 else back)*uz*uz
        k = bump(p[1], lo, peak, hi)*amount*out*(1-w)
        F.append((ux*k, uz*k))
    return smooth3(F, 6)
fields = [
    inflate(80, 110, 138, 1.15, .75, .40),   # waist, larger: mostly belly, some flank
    inflate(84, 108, 130, .70, 1.0, .45),    # waist, smaller: mostly the sides
    inflate(108, 128, 146, 1.0, .80, .80),   # chest
    inflate(70, 90, 106, .35, .80, 1.0),     # hips
]

# Lower the arms, towards how a dummy stands.
DOWN = math.radians(27)
def lower(p, w):
    side = 1 if p[0] >= 0 else -1; a = -DOWN*w
    x, y = abs(p[0])-sh[0], p[1]-sh[1]
    return [side*(sh[0]+x*math.cos(a)-y*math.sin(a)), sh[1]+x*math.sin(a)+y*math.cos(a), p[2]]
STRAIGHTEN = math.radians(27)
def straighten(p, w):
    a = STRAIGHTEN*w; y, z = p[1]-el[1], p[2]-el[2]
    return [p[0], el[1]+y*math.cos(a)-z*math.sin(a), el[2]+z*math.cos(a)+y*math.sin(a)]
V = [lower(straighten(p, g), w) for p, g, w in zip(V, fore, arm)]

# Take the head off with a flat cut that slopes a little to the front.
def above(p): return p[1] - (154.0 - .5*p[2])
P = []; Fd = [[] for _ in fields]; new = {}
def add(key, p, ds):
    if key not in new:
        new[key] = len(P); P.append(p)
        for a, d in zip(Fd, ds): a.append(d)
    return new[key]
def keep(i): return add(i, V[i], [F[i] for F in fields])
def crossing(i, j):
    i, j = min(i, j), max(i, j); t = above(V[i])/(above(V[i])-above(V[j]))
    m = lambda a, b: tuple(x+t*(y-x) for x, y in zip(a, b))
    return add((i, j), m(V[i], V[j]), [m(F[i], F[j]) for F in fields])
T = []; rim = []
for q in f:
    if all(above(V[i]) > 0 for i in q) or any(abs(V[i][0]) < 25 and V[i][1] > 165 for i in q): continue
    poly = []; cut = []
    for k in range(4):
        a, b = q[k], q[(k+1) % 4]
        if above(V[a]) <= 0: poly.append(keep(a))
        if (above(V[a]) <= 0) != (above(V[b]) <= 0): c = crossing(a, b); poly.append(c); cut.append((c, above(V[a]) <= 0))
    for k in range(1, len(poly)-1): T.append((poly[0], poly[k], poly[k+1]))
    if len(cut) == 2: rim.append((cut[0][0], cut[1][0]) if cut[0][1] else (cut[1][0], cut[0][0]))
# Drop anything not joined to the feet (the inside of the mouth).
link = list(range(len(P)))
def root(i):
    while link[i] != i: link[i] = link[link[i]]; i = link[i]
    return i
for t in T: link[root(t[0])] = root(t[1]); link[root(t[1])] = root(t[2])
foot = root(min(range(len(P)), key=lambda i: P[i][1]))
T = [t for t in T if root(t[0]) == foot]; rim = [r for r in rim if root(r[0]) == foot]
follow = dict(rim); assert len(follow) == len(rim)
loop = [rim[0][0]]
while follow[loop[-1]] != loop[0]: loop.append(follow[loop[-1]])
assert len(loop) == len(rim), 'the neck must be one closed cut'
used = sorted({i for t in T for i in t}); at = {i: k for k, i in enumerate(used)}
T = [tuple(at[i] for i in t) for t in T]; loop = [at[i] for i in loop]
P = [P[i] for i in used]; Fd = [[F[i] for i in used] for F in Fd]
# The cut gets its own points, so its edge is shaded sharp.
start = len(P); P += [P[i] for i in loop]; centre = len(P)
P.append([sum(P[i][k] for i in loop)/len(loop) for k in range(3)])
for F in Fd: F += [F[i] for i in loop] + [tuple(sum(F[i][k] for i in loop)/len(loop) for k in range(2))]
for k in range(len(loop)): T.append((start+(k+1) % len(loop), start+k, centre))
def volume(T): return sum(P[a][0]*(P[b][1]*P[c][2]-P[b][2]*P[c][1])-P[a][1]*(P[b][0]*P[c][2]-P[b][2]*P[c][0])+P[a][2]*(P[b][0]*P[c][1]-P[b][1]*P[c][0]) for a, b, c in T)/6000
print('points', len(P), 'triangles', len(T), 'neck points', len(loop), 'volume in litres', round(volume(T)), 'cap', round(volume(T[-len(loop):]), 2))

# Where a level tape touches the skin: points along triangle edges.
edges = sorted({(min(a, b), max(a, b)) for t in T for a, b in zip(t, t[1:]+t[:1])})
def is_arm(p): return abs(p[0]) > (19.6 if p[1] > 115 else 22)
tapes = []
for y in (WAIST, CHEST, HIPS):
    c = [(a, b, (y-P[a][1])/(P[b][1]-P[a][1])) for a, b in edges if (P[a][1] < y) != (P[b][1] < y) and not (is_arm(P[a]) and is_arm(P[b]))]
    pts = [(P[a][0]+t*(P[b][0]-P[a][0]), P[a][2]+t*(P[b][2]-P[a][2])) for a, b, t in c]
    tapes.append(c); print('tape at', y, round(hull(pts), 1), 'cm from', len(c), 'points; widest', round(max(p[0] for p in pts), 1))

out = b'FIG1' + struct.pack('<4I', len(P), len(T), len(Fd), len(tapes))
for p in P: out += struct.pack('<3f', *(c/100 for c in p))
for F in Fd:
    for d in F: out += struct.pack('<2f', *(c/100 for c in d))
for t in T: out += struct.pack('<3I', *t)
for c in tapes:
    out += struct.pack('<I', len(c))
    for a, b, t in c: out += struct.pack('<2If', a, b, t)
open(sys.argv[2], 'wb').write(out); print(len(out)//1024, 'KB')
