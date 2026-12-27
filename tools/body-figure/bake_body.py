"""Makes figure-male.dat and figure-female.dat, the bodies the body figure is
drawn from, out of MakeHuman's CC0 shape files
(https://github.com/makehumancommunity/makehuman, LICENSE.ASSETS.md).
Only its CC0 assets are read; none of its AGPL program code is used.

    python3 -I bake_body.py <makehuman checkout> <output folder> [male | female]

One file per sex: the skin's triangles, which part each point belongs to, and
six shapes, one for each body type in the order of Swift's BodyType. A shape
is its points, ten ways its skin can move, and where the 13 tapes cross it.
Lengths are in cm here and in metres in the file.
"""
import math, multiprocessing, os, struct, sys

D = sys.argv[1].rstrip('/') + '/makehuman/data/'
N = 13380    # the body's own points; helpers follow them
HEIGHT = 175.0
#        lean      average   muscular   skinny fat  higher     much higher
BUILD = {'male': [(.62, .28), (.50, .50), (.88, .48), (.18, .52), (.42, .80), (.38, 1.0)],
         'female': [(.60, .25), (.50, .50), (.85, .45), (.18, .52), (.42, .80), (.38, 1.0)]}
LEVEL = {  # heights of the level tapes, the neck cut in front of x=z=0, and the crotch
    'male': dict(shoulders=135.5, chest=126.5, waist=107.0, hips=90.0, cut=155.0, neck=150.6, crotch=80.0),
    'female': dict(shoulders=135.0, chest=126.0, waist=106.5, hips=87.5, cut=153.0, neck=148.6, crotch=78.0)}
DOWN = {'male': [27, 26, 25, 27, 22, 17], 'female': [26, 26, 25, 26, 22, 17]}   # how far the arms are lowered
STRAIGHTEN = 27
SLOPE = .5    # the neck cut and the neck tape fall this much towards the front
PARTS = ['neck', 'shoulders', 'chest', 'waist', 'hips', 'arm', 'forearm', 'thigh', 'calf']
MOVES = ['neck', 'shoulders', 'chest', 'more waist', 'less waist', 'hips', 'arm', 'forearm', 'thigh', 'calf']

def read_obj():
    v, f, j, g = [], [], {}, ''
    for l in open(D + '3dobjs/base.obj'):
        p = l.split()
        if not p: continue
        if p[0] == 'v': v.append(tuple(map(float, p[1:4])))
        elif p[0] == 'g': g = p[1]
        elif p[0] == 'f':
            q = [int(x.split('/')[0]) - 1 for x in p[1:]]
            if g == 'body': f.append(q)
            elif g.startswith('joint'): j.setdefault(g, set()).update(q)
    return v, f, j
v0, quads, JOINTS = read_obj()
near = [set() for _ in range(N)]
for q in quads:
    for i in range(4): near[q[i]].add(q[i-1]); near[q[i-1]].add(q[i])
near = [sorted(n) for n in near]

def smooth(w, n):
    for _ in range(n): w = [.5*w[i] + .5*sum(w[j] for j in near[i])/len(near[i]) if near[i] else w[i] for i in range(N)]
    return w
def smooth3(F, n): return list(zip(*[smooth([d[k] for d in F], n) for k in range(3)]))
def dot(a, b): return a[0]*b[0] + a[1]*b[1] + a[2]*b[2]
def unit(a): L = math.hypot(*a) or 1; return [c/L for c in a]
def sub(a, b): return [a[k]-b[k] for k in range(3)]
def cross(p, r): return [p[1]*r[2]-p[2]*r[1], p[2]*r[0]-p[0]*r[2], p[0]*r[1]-p[1]*r[0]]
def step(x, lo, hi): t = min(1, max(0, (x-lo)/(hi-lo))); return t*t*(3-2*t)
def bump(y, lo, peak, hi):
    if not lo < y < hi: return 0.0
    a = (peak-y)/(peak-lo) if y < peak else (y-peak)/(hi-peak)
    return (1-a*a)**2
def hull(P):
    P = sorted(set(P))
    def half(P):
        h = []
        for p in P:
            while len(h) > 1 and (h[-1][0]-h[-2][0])*(p[1]-h[-2][1])-(h[-1][1]-h[-2][1])*(p[0]-h[-2][0]) <= 0: h.pop()
            h.append(p)
        return h[:-1]
    h = half(P)+half(P[::-1]); return sum(math.dist(h[i], h[i-1]) for i in range(len(h)))

def solve(rows, right):
    rows = [r+[b] for r, b in zip(rows, right)]; n = len(rows)
    for i in range(n):
        j = max(range(i, n), key=lambda j: abs(rows[j][i])); rows[i], rows[j] = rows[j], rows[i]
        for r in range(n):
            if r != i: f = rows[r][i]/rows[i][i]; rows[r] = [x-f*y for x, y in zip(rows[r], rows[i])]
    return [rows[i][n]/rows[i][i] for i in range(n)]

def macro(sex, muscle, weight):
    """MakeHuman's own mix for a young adult; 0.5 is average."""
    def split(x, names): return list(zip(names, (max(0, 1-2*x), 1-abs(2*x-1), max(0, 2*x-1))))
    out = [('macrodetails/%s-%s-young' % (r, sex), 1/3) for r in ('african', 'asian', 'caucasian')]
    for m, a in split(muscle, ('minmuscle', 'averagemuscle', 'maxmuscle')):
        for w, b in split(weight, ('minweight', 'averageweight', 'maxweight')):
            out += [('macrodetails/universal-%s-young-%s-%s' % (sex, m, w), a*b),
                    ('macrodetails/proportions/%s-young-%s-%s-idealproportions' % (sex, m, w), a*b)]
    v = [list(p) for p in v0]
    for name, share in out:
        if not share: continue
        for l in open(D + 'targets/' + name + '.target'):
            if l[0] == '#' or not l.strip(): continue
            p = l.split(); q = v[int(p[0])]
            for k in range(3): q[k] += share*float(p[k+1])
    low = min(p[1] for p in v[:N]); S = HEIGHT/(max(p[1] for p in v[:N])-low)
    v = [[p[0]*S, (p[1]-low)*S, p[2]*S] for p in v]
    joint = lambda k: [sum(v[i][a] for i in JOINTS['joint-l-'+k])/len(JOINTS['joint-l-'+k]) for a in range(3)]
    return v[:N], {k: joint(k) for k in ('shoulder', 'elbow', 'hand', 'upper-leg', 'knee', 'ankle')}

def left(p): return [abs(p[0]), p[1], p[2]]
def mirror(d, p): return [d[0] if p[0] >= 0 else -d[0], d[1], d[2]]
def along(p, a, b):
    """How far a point is along the line from a to b, in cm, and its offset square to that line."""
    u = unit(sub(b, a)); q = sub(p, a); t = dot(q, u)
    return t, [q[k]-t*u[k] for k in range(3)]

def shared(sex):
    """What all six shapes have in common: which points are arm or leg, and which triangles stay below the neck cut."""
    L = LEVEL[sex]; V, J = macro(sex, .5, .5); sh, el, ha = J['shoulder'], J['elbow'], J['hand']
    def in_arm(p):
        t, r = along(p, sh, el)
        return p[0] > sh[0]-4 and t > 3 and (math.hypot(*r) < 11 or p[0] > sh[0]+9) and p[1] > 60
    inside = [in_arm(left(p)) for p in V]
    arm = smooth([float(a) for a in inside], 14)
    fore = smooth([float(a and along(left(p), sh, el)[0] > math.dist(sh, el)) for a, p in zip(inside, V)], 8)
    # Swinging an arm out turns it below the tape around the shoulders.
    swing = [a*step(along(left(p), sh, el)[0], 6.5, 12) if s else 0.0 for a, s, p in zip(arm, inside, V)]
    swing = [w if w > .02 else 0.0 for w in swing]
    leg = [step(L['crotch']-p[1], 0, 5)*(1-a) for p, a in zip(V, arm)]
    def label(p, a):
        q = left(p)
        if a > .5: return 6 if along(q, sh, el)[0] > math.dist(sh, el)-2 else 5
        if p[1] < J['knee'][1]: return 8
        if p[1] < L['crotch']+.35*q[0]: return 7
        if p[1] < (L['hips']+L['waist'])/2-1: return 4
        if p[1] < (L['chest']+L['waist'])/2-1: return 3
        if p[1] < (L['chest']+L['shoulders'])/2+1: return 2
        return 1 if p[1] < L['neck']-4 + SLOPE*-p[2]+.15*q[0] or q[0] > 9 else 0
    labels = [label(p, a) for p, a in zip(V, arm)]
    tip = max((i for i in range(N) if arm[i] < .1 and 118 < V[i][1] < 134 and 4 < V[i][0] < 15), key=lambda i: V[i][2])
    # The head comes off with a flat cut that slopes to the front.
    over = [p[1]-(L['cut']-SLOPE*p[2]) for p in V]
    out = lambda i: over[i] > 0 and abs(V[i][0]) < 25
    keys, tris, rim = {}, [], []
    def add(key): return keys.setdefault(key, len(keys))
    for q in quads:
        if all(out(i) for i in q): continue
        poly, cut = [], []
        for k in range(4):
            a, b = q[k], q[(k+1) % 4]
            if not out(a): poly.append(add((a, a)))
            if out(a) != out(b): c = add((min(a, b), max(a, b))); poly.append(c); cut.append((c, not out(a)))
        for k in range(1, len(poly)-1): tris.append((poly[0], poly[k], poly[k+1]))
        if len(cut) == 2: rim.append((cut[0][0], cut[1][0]) if cut[0][1] else (cut[1][0], cut[0][0]))
    # Drop anything not joined to the feet, such as the inside of the mouth.
    link = list(range(len(keys)))
    def root(i):
        while link[i] != i: link[i] = link[link[i]]; i = link[i]
        return i
    for t in tris: link[root(t[0])] = root(t[1]); link[root(t[1])] = root(t[2])
    names = list(keys); foot = root(min(range(len(names)), key=lambda i: V[names[i][0]][1]))
    tris = [t for t in tris if root(t[0]) == foot]; follow = dict(r for r in rim if root(r[0]) == foot)
    first = next(iter(follow)); loop = [first]
    while follow[loop[-1]] != first: loop.append(follow[loop[-1]])
    assert len(loop) == len(follow), 'the neck must be one closed cut'
    used = sorted({i for t in tris for i in t}); at = {i: k for k, i in enumerate(used)}
    return dict(tip=tip, arm=arm, fore=fore, swing=swing, leg=leg, labels=labels, points=[names[i] for i in used],
                tris=[tuple(at[i] for i in t) for t in tris], loop=[at[i] for i in loop])

def shape(sex, kind, S):
    L = LEVEL[sex]; V, J = macro(sex, *BUILD[sex][kind]); arm, fore, leg = S['arm'], S['fore'], S['leg']
    sh, el, ha = J['shoulder'], J['elbow'], J['hand']; up = L['chest']-126.5; mid = L['waist']-107; low = L['hips']-90
    if sex == 'female':
        # A shop dummy is plain and rounded there: replace the front of each
        # breast by the smooth curve that best fits the skin around it.
        c = V[S['tip']]; out = unit([.35, .05, 1]); e1 = unit(cross([0, 1, 0], out)); e2 = cross(out, e1)
        def patch(p): q = sub(left(p), c); return dot(q, e1), dot(q, e2), dot(q, out)
        def terms(x, y): return [1, x, y, x*x, x*y, y*y]
        ring = []
        for i, p in enumerate(V):
            x, y, z = patch(p); d = math.hypot(x, y)
            if p[0] > 0 and arm[i] < .3 and 2.6 < d < 5.5 and z > -6:
                ring.append((terms(x, y), z, sum(math.dist(p, V[j]) for j in near[i])**2))    # by the skin each point stands for
        fit = solve([[sum(w*t[r]*t[k] for t, _, w in ring) for k in range(6)] for r in range(6)], [sum(w*t[r]*z for t, z, w in ring) for r in range(6)])
        new = []
        for p in V:
            x, y, z = patch(p); d = math.hypot(x, y)
            k = 1-step(d, 2.6, 5) if z > -6 and p[2] > 0 else 0
            z2 = k*(sum(a*b for a, b in zip(fit, terms(x, y)))-z)
            new.append([p[a]+mirror(out, p)[a]*z2 for a in range(3)])
        V = new
    # Torso moves, level, by different amounts at the front, sides and back.
    nrm = [[0.0]*3 for _ in V]
    for q in quads:
        x = cross(sub(V[q[2]], V[q[0]]), sub(V[q[3]], V[q[1]]))
        for i in q:
            for k in range(3): nrm[i][k] += x[k]
    nrm = smooth3([unit(n) for n in nrm], 12)
    def inflate(lo, peak, hi, front, side, back):
        F = []
        for p, n, w in zip(V, nrm, arm):
            r = math.hypot(p[0], p[2]-2) or 1; ux, uz = p[0]/r, (p[2]-2)/r
            k = bump(p[1], lo, peak, hi)*(side*ux*ux + (front if uz > 0 else back)*uz*uz)*max(0.0, n[0]*ux+n[2]*uz)*(1-w)
            F.append((ux*k, 0.0, uz*k))
        return smooth3(F, 6)
    moves = {'chest': inflate(108+up, 128+up, 146+up, 1.0, .80, .80),
             'more waist': inflate(80+mid, 110+mid, 138+mid, 1.15, .75, .40),
             'less waist': inflate(84+mid, 108+mid, 130+mid, .70, 1.0, .45),
             'hips': inflate(70+low, 90+low, 106+low, .35, .80, 1.0)}
    # Broader shoulders carry the arms out with them and widen the upper chest.
    F = []
    for p, w in zip(V, arm):
        x = min(1.0, abs(p[0])/(sh[0]-3)); k = bump(p[1], 106+up, 138+up, 153+up)
        F.append(((1 if p[0] >= 0 else -1)*(w+(1-w)*k*x), 0.0, .22*k*(1-w)*(p[2]-2)/9))
    moves['shoulders'] = smooth3(F, 8)
    # Lower and straighten the arms, towards how a dummy stands.
    down, straight = math.radians(DOWN[sex][kind]), math.radians(STRAIGHTEN)
    def lower(p, w):
        x, y = abs(p[0])-sh[0], p[1]-sh[1]; c, s = math.cos(-down*w), math.sin(-down*w)
        return mirror([sh[0]+x*c-y*s, sh[1]+x*s+y*c, p[2]], p)
    def bend(p, w):
        y, z = p[1]-el[1], p[2]-el[2]; c, s = math.cos(straight*w), math.sin(straight*w)
        return [p[0], el[1]+y*c-z*s, el[2]+z*c+y*s]
    V = [lower(bend(p, g), w) for p, g, w in zip(V, fore, arm)]
    ha = lower(bend(ha, 1), 1); el = lower(el, 1)
    # Limbs and neck grow around the line through their middle.
    U, W = math.dist(sh, el), math.dist(el, ha); hip, knee, ankle = J['upper-leg'], J['knee'], J['ankle']
    H = math.dist(hip, knee); C = math.dist(knee, ankle); low = hip[1]-L['crotch']
    limbs = {'arm': (sh, el, 2, .57*U, U+4, arm), 'forearm': (el, ha, -5, .26*W, W+1, arm),
             'thigh': (hip, knee, .1*H, .47*H, H+7, None), 'calf': (knee, ankle, -7, .33*C, C, None)}
    centre = [0, L['neck'], sum(p[2] for p in V if abs(p[1]-L['neck']+SLOPE*p[2]) < 1.5 and abs(p[0]) < 12)/max(1, len([p for p in V if abs(p[1]-L['neck']+SLOPE*p[2]) < 1.5 and abs(p[0]) < 12]))]
    centre[1] -= SLOPE*centre[2]; axis = unit([0, 1, SLOPE]); planes = {'neck': (centre, axis)}
    for name, (a, b, lo, peak, hi, mask) in limbs.items():
        F = []
        for i, p in enumerate(V):
            q = left(p); t, r = along(q, a, b); w = mask[i] if mask else 1-arm[i]
            k = bump(t, lo, peak, hi)*w/10
            if name in ('thigh', 'calf') and r[0] < 0: r = [r[0]*.45, r[1], r[2]]   # less where the legs meet
            F.append(mirror([c*k for c in r], p))
        moves[name] = smooth3(F, 3)
        u = unit(sub(b, a)); planes[name] = ([a[k]+peak*u[k] for k in range(3)], u)
    F = []
    for p, w in zip(V, arm):
        q = sub(p, centre); t = dot(q, axis); k = bump(t, -9, 0, 12)*(1-w)*step(13-abs(p[0]), 0, 5)/6
        F.append([(q[c]-t*axis[c])*k for c in range(3)])
    moves['neck'] = smooth3(F, 3)
    for name in ('shoulders', 'chest', 'waist', 'hips'): planes[name] = ([0, L[name], 0], [0, 1, 0])

    # Down to the points that are kept; ones on the cut lie between two others.
    share = []
    over = lambda p: p[1]-(L['cut']-SLOPE*p[2])
    for a, b in S['points']: share.append(0 if a == b else min(.97, max(.03, over(V[a])/((over(V[a])-over(V[b])) or 1e-9))))
    def cut(F):
        out = [[F[a][k]+t*(F[b][k]-F[a][k]) for k in range(3)] for (a, b), t in zip(S['points'], share)]
        edge = [out[i] for i in S['loop']]    # the cut has its own points, so its edge is shaded sharp
        return out + edge + [[sum(p[k] for p in edge)/len(edge) for k in range(3)]]
    P = cut(V); G = [cut(moves[m]) for m in MOVES]
    one = lambda w: [p[0] for p in cut([(c, 0, 0) for c in w])]
    limb, legs = one(arm), one(leg); n = len(S['points']); start, end = n, n+len(S['loop'])
    T = S['tris'] + [(start+(k+1) % (end-start), start+k, end) for k in range(end-start)]
    edges = sorted({(min(a, b), max(a, b)) for t in S['tris'] for a, b in zip(t, t[1:]+t[:1])})
    tapes, sizes = [], []
    for name in PARTS:
        o, u = planes[name]; sides = (1, -1) if name in PARTS[5:] else (0,)
        for side in sides:
            m = (lambda p: [p[0]*side, p[1], p[2]]) if side else (lambda p: p)
            far = [dot(sub(m(p), o), u) for p in P[:n]]; reach = 14 if name in ('neck', 'thigh') else 11
            def fits(i):
                p = m(P[i])
                if name == 'shoulders': return True
                if name in ('chest', 'waist', 'hips'): return limb[i] < .5
                if name == 'neck': return abs(p[0]) < 13
                if name in ('arm', 'forearm'): return limb[i] > .5 and p[0] > 0
                return p[0] >= 0 and limb[i] < .5
            c = [(a, b, far[a]/(far[a]-far[b])) for a, b in edges if (far[a] < 0) != (far[b] < 0) and fits(a) and fits(b)]
            e1 = unit(sub([1, 0, 0], [u[0]*u[k] for k in range(3)])); e2 = cross(u, e1)
            pts = [m([P[a][k]+t*(P[b][k]-P[a][k]) for k in range(3)]) for a, b, t in c]
            tapes.append((m(o), m(u), c)); sizes.append(hull([(dot(p, e1), dot(p, e2)) for p in pts]))
    out = b''.join(struct.pack('<3f', *(c/100 for c in p)) for p in P)
    for F in G:
        some = [(i, [round(c*1000) for c in d]) for i, d in enumerate(F) if max(map(abs, d)) > .002]
        assert all(abs(c) < 32767 for _, d in some for c in d)
        out += struct.pack('<I', len(some)) + b''.join(struct.pack('<I3hH', i, *d, 0) for i, d in some)
    pivot = lower(sh, 1)
    out += struct.pack('<2f', pivot[0]/100, pivot[1]/100)
    for o, u, c in tapes:
        out += struct.pack('<3fI', *u, len(c)) + b''.join(struct.pack('<2If', a, b, t) for a, b, t in c)
    line = '%-6s %d ' % (sex, kind) + ' '.join('%s %.1f' % (n, s) for n, s in zip(PARTS[:5]+['armL', 'armR', 'foreL', 'foreR', 'thighL', 'thighR', 'calfL', 'calfR'], sizes))
    return out, T, line, dict(swing=one(S['swing']), leg=legs)

def body(sex):
    S = shared(sex); n = len(S['points']); lab = [S['labels'][a] for a, _ in S['points']]
    lab += [0]*(len(S['loop'])+1)
    shapes = [shape(sex, k, S) for k in range(6)]
    T = shapes[0][1]; extra = shapes[0][3]
    out = b'FIG2' + struct.pack('<2I', len(lab), len(T)) + b''.join(struct.pack('<3I', *t) for t in T)
    out += bytes(lab) + bytes(-len(lab) % 4)
    for key in ('swing', 'leg'): out += b''.join(struct.pack('<f', c) for c in extra[key])
    for s in shapes: out += s[0]
    path = os.path.join(sys.argv[2], 'figure-%s.dat' % sex); open(path, 'wb').write(out)
    return '\n'.join(s[2] for s in shapes) + '\n%s: %d points, %d triangles, %d KB' % (sex, len(lab), len(T), len(out)//1024)

if __name__ == '__main__':
    sexes = sys.argv[3:] or ['male', 'female']
    with multiprocessing.get_context('fork').Pool(2) as pool:
        for text in pool.imap(body, sexes): print(text)
