#!/usr/bin/env python3
"""Checks Benji's cube advice (scripts/cube_coach.gd) on a simulated cube.

Usage:   python3 tools/check_coach.py      (plain Python 3, nothing to install)

  - a cube simulator with the game's conventions (rubik_cube.gd): cubies at positions
    centred on 0, a slice is the coordinate x 2, U = +Y, F = +Z, R = +X;
  - a line-by-line port of cube_coach.gd's checks (which step a cube is at);
  - a "player" that follows the radio's written instructions to the letter (circling
    around = turning the whole cube around y: the coach does not care which side faces
    the camera), on random cubes: 3x3 (half of them with the middle slices turned), 2x2,
    4x4 with both parities, 5x5 with its last-edge parity, and the edge pairing of the
    4x4 and the 5x5 (no finished edge may ever be broken).

If cube_coach.gd's checks or texts change, change the port and the player here too, and
run it again: every cube must end up solved.
"""
import itertools
import random

# --- The cube --------------------------------------------------------------------------

def rot(v, axis, d):
    # Right-handed rotation by d*90 deg about the axis.
    x, y, z = v
    if axis == 0:
        return (x, -z, y) if d == 1 else (x, z, -y)
    if axis == 1:
        return (z, y, -x) if d == 1 else (-z, y, x)
    return (-y, x, z) if d == 1 else (y, -x, z)

NORMALS = [(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)]

class Cube:
    def __init__(s, n):
        s.n = n
        h = n - 1  # positions x2
        s.st = {}  # (pos2, normal) -> color
        for x in range(n):
            for y in range(n):
                for z in range(n):
                    p = (2*x-h, 2*y-h, 2*z-h)
                    for i, nn in enumerate(NORMALS):
                        if sum(a*b for a, b in zip(p, nn)) == h:
                            s.st[(p, nn)] = i
    def move(s, axis, layer, d):
        new = {}
        for (p, nn), c in s.st.items():
            if p[axis] == layer:
                new[(rot(p, axis, d), rot(nn, axis, d))] = c
            else:
                new[(p, nn)] = c
        s.st = new
    def copy(s):
        c = Cube(s.n); c.st = dict(s.st); return c
    def solved(s):
        fc = {}
        for (p, nn), c in s.st.items():
            if fc.setdefault(nn, c) != c:
                return False
        return True
    def color(s, p2, nn):
        return s.st[(tuple(p2), tuple(nn))]

def parse(alg, n):
    """Standard notation -> moves. R U F (outer), r u f (inner slice next to it), Rw (two
    outer layers), x y z (whole cube)."""
    h = n - 1
    out = []
    faces = {'R': (0, 1), 'L': (0, -1), 'U': (1, 1), 'D': (1, -1), 'F': (2, 1), 'B': (2, -1)}
    for tok in alg.split():
        times = 1
        if tok.endswith("2"):
            times = 2; tok = tok[:-1]
        prime = tok.endswith("'")
        if prime:
            tok = tok[:-1]
        if tok in "xyz":
            axis = "xyz".index(tok)
            layers = list(range(-h, h+1, 2))
            d = -1  # like R, U, F
        else:
            wide = tok.endswith("w")
            base = tok[0]
            axis, side = faces[base.upper()]
            if base.islower():
                layers = [side * (h - 2)]
            elif wide:
                layers = [side * h, side * (h - 2)]
            else:
                layers = [side * h]
            d = -side  # clockwise seen from that face
        if prime:
            d = -d
        for _ in range(times):
            for l in layers:
                out.append((axis, l, d))
    return out

def apply(c, alg):
    for m in parse(alg, c.n):
        c.move(*m)
    return c

def inverse(alg):
    out = []
    for tok in reversed(alg.split()):
        if tok.endswith("2"): out.append(tok)
        elif tok.endswith("'"): out.append(tok[:-1])
        else: out.append(tok + "'")
    return " ".join(out)

def diff(a, b):
    return [k for k in a.st if a.st[k] != b.st[k]]


# --- cube_coach.gd's checks ------------------------------------------------------------

NORMALS = [(1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)]
UP, DOWN = (0,1,0), (0,-1,0)
SIDES = [(0,0,1),(1,0,0),(0,0,-1),(-1,0,0)]
def add(*vs): return tuple(sum(x) for x in zip(*vs))
def neg(v): return tuple(-x for x in v)
def mul(v, k): return tuple(x*k for x in v)
def right_of(f): return (f[2], 0, -f[0])

class GD:
    def __init__(s, cube):
        s.n = cube.n; s.h = s.n - 1
        s._st = dict(cube.st)
        s._cells = [(p, nn, c) for (p, nn), c in cube.st.items()]
    def _col(s, p, nn): return s._st.get((tuple(p), tuple(nn)), -1)
    def _rep(s, v):
        if v != 0: return s.h * v
        return 0 if s.n % 2 == 1 else 1
    def _c3(s, p, nn): return s._col(tuple(s._rep(v) for v in p), nn)
    def _center(s, nn): return s._c3(nn, nn)
    def _face_colors(s, nn, inner):
        out = set()
        for p, normal, c in s._cells:
            if normal != nn: continue
            if inner and not s._in_center(p, nn): continue
            out.add(c)
        return out
    def _middle_color(s, nn):
        c = s._face_colors(nn, s.n > 2)
        return next(iter(c)) if len(c) == 1 else -1
    def _in_center(s, p, nn):
        return (nn[0] != 0 or abs(p[0]) < s.h) and (nn[1] != 0 or abs(p[1]) < s.h) and (nn[2] != 0 or abs(p[2]) < s.h)
    def _solved(s):
        return all(len(s._face_colors(nn, False)) == 1 for nn in NORMALS)
    def _cross(s):
        return sum(1 for x in SIDES if s._c3(add(DOWN, x), DOWN) == s._center(DOWN) and s._c3(add(DOWN, x), x) == s._center(x))
    def _bottom_corners(s):
        k = 0
        for i in range(4):
            a, b = SIDES[i], SIDES[(i+1) % 4]
            p = add(DOWN, a, b)
            if s._c3(p, DOWN) == s._center(DOWN) and s._c3(p, a) == s._center(a) and s._c3(p, b) == s._center(b): k += 1
        return k
    def _middle(s):
        k = 0
        for i in range(4):
            a, b = SIDES[i], SIDES[(i+1) % 4]
            if s._c3(add(a, b), a) == s._center(a) and s._c3(add(a, b), b) == s._center(b): k += 1
        return k
    def _top_cross(s):
        return sum(1 for x in SIDES if s._c3(add(UP, x), UP) == s._center(UP))
    def _top_edges(s):
        now = best = 0
        for turn in range(4):
            m = 0
            for i in range(4):
                if s._c3(add(UP, SIDES[i]), SIDES[i]) == s._center(SIDES[(i + turn) % 4]): m += 1
            if turn == 0: now = m
            best = max(best, m)
        return now, best
    def _top_corner_target(s, i):
        a, b = SIDES[i], SIDES[(i+1) % 4]
        p = add(UP, a, b)
        have = sorted([s._c3(p, UP), s._c3(p, a), s._c3(p, b)])
        for j in range(4):
            want = sorted([s._center(UP), s._center(SIDES[j]), s._center(SIDES[(j+1) % 4])])
            if have == want: return j
        return -1
    def _top_corners_placed(s): return sum(1 for i in range(4) if s._top_corner_target(i) == i)
    def _parity_mismatch(s):
        edges, corners = [], []
        for i in range(4):
            color = s._c3(add(UP, SIDES[i]), SIDES[i])
            target = -1
            for j in range(4):
                if s._center(SIDES[j]) == color: target = j
            edges.append(target); corners.append(s._top_corner_target(i))
        if not perm(edges) or not perm(corners): return False
        return parity(edges) != parity(corners)
    def _centers_done(s): return sum(1 for nn in NORMALS if len(s._face_colors(nn, True)) == 1)
    def _centers_in_order(s):
        colors = {nn: next(iter(s._face_colors(nn, True))) for nn in NORMALS}
        for i in range(3):
            if (colors[NORMALS[i*2]] ^ 1) != colors[NORMALS[i*2+1]]: return False
        x = NORMALS[colors[NORMALS[0]]]; y = NORMALS[colors[NORMALS[2]]]; z = NORMALS[colors[NORMALS[4]]]
        det = x[0]*(y[1]*z[2]-y[2]*z[1]) - x[1]*(y[0]*z[2]-y[2]*z[0]) + x[2]*(y[0]*z[1]-y[1]*z[0])
        return det == 1
    def _edges_paired(s):
        k = 0
        for i in range(6):
            for j in range(i+1, 6):
                a, b = NORMALS[i], NORMALS[j]
                if add(a, b) == (0,0,0): continue
                along = tuple(1 - abs(a[q]) - abs(b[q]) for q in range(3))
                pairs = set()
                for t in range(-s.h + 2, s.h - 1, 2):
                    p = add(mul(add(a, b), s.h), mul(along, t))
                    pairs.add((s._col(p, a), s._col(p, b)))
                if len(pairs) == 1: k += 1
        return k
    # 2x2
    def _row_2x2(s, side, y):
        along = (side[2], 0, -side[0])
        return [s._col(add(side, along, (0, y, 0)), side), s._col(add(side, neg(along), (0, y, 0)), side)]
    def _layer_done_2x2(s):
        bottom = {s._col((x, -1, z), DOWN) for x in [-1, 1] for z in [-1, 1]}
        if len(bottom) != 1: return False
        for side in SIDES:
            r = s._row_2x2(side, -1)
            if r[0] != r[1]: return False
        return True
    def _top_face_done(s): return len(s._face_colors(UP, False)) == 1
    def _only_top_turn_left_2x2(s):
        for turn in range(4):
            ok = True
            for i in range(4):
                top = s._row_2x2(SIDES[i], 1); bottom = s._row_2x2(SIDES[(i + turn) % 4], -1)
                if top[0] != top[1] or top[0] != bottom[0]: ok = False
            if ok: return True
        return False
    def _headlights_2x2(s):
        return sum(1 for side in SIDES if len(set(s._row_2x2(side, 1))) == 1)
    def _bottom_color(s):
        c = s._middle_color(DOWN)
        return c if c >= 0 else 3
    # the advice: (step, note)
    def advice(s):
        if s._solved(): return ("solved", "")
        if s.n == 2:
            if not s._layer_done_2x2(): return ("layer", "")
            if not s._top_face_done(): return ("top_face", "")
            if s._only_top_turn_left_2x2(): return ("top_corners_2x2", "turn")
            return ("top_corners_2x2", "headlights" if s._headlights_2x2() > 0 else "none")
        if s.n >= 4:
            if s._centers_done() < 6: return ("centers", "")
            if not s._centers_in_order(): return ("centers", "order")
            e = s._edges_paired()
            if e < 12: return ("edges", "parity5" if (e == 11 and s.n == 5) else "")
        if s._cross() < 4: return ("cross", "")
        if s._bottom_corners() < 4: return ("corners", "")
        if s._middle() < 4: return ("middle", "")
        k = s._top_cross()
        if k < 4: return ("top_cross", "oll_parity" if k % 2 == 1 else "")
        e = s._top_edges()
        if s.n == 4 and s._parity_mismatch(): return ("top_edges", "pll_parity")
        if e[0] < 4: return ("top_edges", "turn" if e[1] == 4 else "")
        if s._top_corners_placed() < 4: return ("top_corners", "")
        return ("twist", "")

def perm(v): return all(x >= 0 for x in v) and len(set(v)) == len(v)
def parity(v): return sum(1 for i in range(len(v)) for j in range(i+1, len(v)) if v[i] > v[j]) % 2


# --- A player who follows the instructions ----------------------------------------------

F, R = (0,0,1), (1,0,0)
LOG = []
def do(c, alg):
    if alg:
        LOG.append(alg)
        apply(c, alg)
def front(c, t):  # circle around: face t comes in front
    do(c, {(0,0,1): "", (1,0,0): "y", (-1,0,0): "y'", (0,0,-1): "y2"}[t])

def cross(c):
    for _ in range(60):
        g = GD(c)
        if g._cross() == 4: return
        d = g._center(DOWN)
        tops = [s for s in SIDES if d in (g._c3(add(UP, s), UP), g._c3(add(UP, s), s))]
        if tops:
            for _k in range(5):
                g = GD(c)
                hit = None
                for s in SIDES:
                    top, side = g._c3(add(UP, s), UP), g._c3(add(UP, s), s)
                    if d in (top, side):
                        other = side if top == d else top
                        if g._center(s) == other: hit = (s, top == d)
                if hit: break
                do(c, "U")
            assert hit, "cross: no U turn puts it above its center"
            front(c, hit[0])
            do(c, "F2" if hit[1] else "U' R' F R")
            continue
        mids = [s for s in SIDES if d in (g._c3(add(s, right_of(s)), s), g._c3(add(s, right_of(s)), right_of(s)))]
        if mids:
            front(c, mids[0]); do(c, "R U R'"); continue
        bad = [s for s in SIDES if d in (g._c3(add(DOWN, s), DOWN), g._c3(add(DOWN, s), s))
               and not (g._c3(add(DOWN, s), DOWN) == d and g._c3(add(DOWN, s), s) == g._center(s))]
        front(c, bad[0]); do(c, "F2")
    raise Exception("cross: too long")

def corner_ok_bottom(g, a, b):
    p = add(DOWN, a, b)
    return g._c3(p, DOWN) == g._center(DOWN) and g._c3(p, a) == g._center(a) and g._c3(p, b) == g._center(b)

def corners(c):
    for _ in range(40):
        g = GD(c)
        if g._bottom_corners() == 4: return
        d = g._center(DOWN)
        def top_cols(g, i):
            a, b = SIDES[i], SIDES[(i+1) % 4]; p = add(UP, a, b)
            return {g._c3(p, UP), g._c3(p, a), g._c3(p, b)}
        if any(d in top_cols(g, i) for i in range(4)):
            for _k in range(5):
                g = GD(c); hit = None
                for i in range(4):
                    cols = top_cols(g, i)
                    if d in cols and cols - {d} == {g._center(SIDES[i]), g._center(SIDES[(i+1) % 4])}: hit = i
                if hit is not None: break
                do(c, "U")
            assert hit is not None
            front(c, SIDES[hit])
            for k in range(7):
                if corner_ok_bottom(GD(c), F, R): break
                assert k < 5, "corners: more than 5 times"
                do(c, "R U R' U'")
            continue
        for i in range(4):
            if not corner_ok_bottom(g, SIDES[i], SIDES[(i+1) % 4]):
                front(c, SIDES[i]); do(c, "R U R' U'"); break
    raise Exception("corners: too long")

def middle(c):
    for _ in range(40):
        g = GD(c)
        if g._middle() == 4: return
        u = g._center(UP)
        def free(g, s): return u not in (g._c3(add(UP, s), UP), g._c3(add(UP, s), s))
        if any(free(g, s) for s in SIDES):
            for _k in range(5):
                g = GD(c); hit = None
                for s in SIDES:
                    if free(g, s) and g._c3(add(UP, s), s) == g._center(s): hit = s
                if hit: break
                do(c, "U")
            assert hit
            front(c, hit)
            g = GD(c)
            top = g._c3(add(UP, F), UP)
            if top == g._center(R): do(c, "U R U' R' U' F' U F")
            elif top == g._center(neg(R)): do(c, "U' L' U L U F U' F'")
            else: raise Exception("middle: top color matches neither side")
            continue
        for i in range(4):
            a, b = SIDES[i], SIDES[(i+1) % 4]
            if not (g._c3(add(a, b), a) == g._center(a) and g._c3(add(a, b), b) == g._center(b)):
                front(c, a); do(c, "U R U' R' U' F' U F"); break
    raise Exception("middle: too long")

OLL_PARITY = "r2 B2 U2 l U2 r' U2 r U2 F2 r F2 l' B2 r2"
PLL_PARITY = "r2 U2 r2 Uw2 r2 u2"

def top_cross(c):
    for _ in range(8):
        g = GD(c)
        step, note = g.advice()
        if step != "top_cross": return
        u = g._center(UP)
        if note == "oll_parity":
            wrong = [s for s in SIDES if g._c3(add(UP, s), s) == u]
            front(c, wrong[0]); do(c, OLL_PARITY); continue
        up = [s for s in SIDES if g._c3(add(UP, s), UP) == u]
        if len(up) == 2:
            a, b = up
            if add(a, b) == (0,0,0):  # a line: left to right
                front(c, right_of(a))
            else:  # an L: at the back and on the left
                for f in SIDES:
                    if set(up) == {neg(f), neg(right_of(f))}: front(c, f)
        do(c, "F R U R' U' F'")
    raise Exception("top cross: too long")

def top_edges(c):
    for _ in range(8):
        g = GD(c)
        step, note = g.advice()
        if step != "top_edges": return
        if note == "pll_parity":
            do(c, PLL_PARITY); continue
        if note == "turn":
            for _k in range(4):
                if GD(c).advice()[0] != "top_edges": break
                do(c, "U")
            continue
        for _k in range(5):
            g = GD(c)
            ok = [s for s in SIDES if g._c3(add(UP, s), s) == g._center(s)]
            if len(ok) >= 2: break
            do(c, "U")
        assert len(ok) == 2, ok
        a, b = ok
        if add(a, b) != (0,0,0):  # side by side: at the back and on the right
            for f in SIDES:
                if set(ok) == {neg(f), right_of(f)}: front(c, f)
        do(c, "R U R' U R U2 R' U")
    raise Exception("top edges: too long")

def top_corners(c):
    for k in range(5):
        g = GD(c)
        placed = [i for i in range(4) if g._top_corner_target(i) == i]
        if len(placed) == 4: return
        if len(placed) == 1: front(c, SIDES[placed[0]])
        do(c, "U R U' L' U R' U' L")
    raise Exception("top corners: too long")

def twist(c):
    g = GD(c); u = g._center(UP)
    tw = [i for i in range(4) if g._c3(add(UP, SIDES[i], SIDES[(i+1) % 4]), UP) != u]
    if tw:
        front(c, SIDES[tw[0]])
        for _ in range(4):
            n = 0
            while GD(c)._c3(add(UP, F, R), UP) != u:
                do(c, "R' D' R D"); n += 1
                assert n <= 4
            # the next twisted corner: turn only the top
            for _k in range(4):
                g = GD(c)
                if any(g._c3(add(UP, SIDES[i], SIDES[(i+1) % 4]), UP) != u for i in range(4)) and \
                        g._c3(add(UP, F, R), UP) == u:
                    do(c, "U")
                else: break
    for _ in range(4):
        if GD(c)._solved(): return
        do(c, "U")

def solve3(c):
    cross(c); assert GD(c).advice()[0] in ("corners", "middle", "top_cross", "top_edges", "top_corners", "twist", "solved")
    corners(c); middle(c); top_cross(c); top_edges(c); top_corners(c); twist(c)

# --- 2x2
SUNE = "R U R' U R U2 R'"
PERM2 = "R' F R' B2 R F' R' B2 R2"
def solve2(c):
    g = GD(c); d = g._bottom_color()
    def bottom_slot(g, i):
        a, b = SIDES[i], SIDES[(i+1) % 4]; p = add(DOWN, a, b)
        return g._col(p, DOWN), g._col(p, a), g._col(p, b)
    def top_cols(g, i):
        a, b = SIDES[i], SIDES[(i+1) % 4]; p = add(UP, a, b)
        return {g._col(p, UP), g._col(p, a), g._col(p, b)}
    for _ in range(40):
        g = GD(c)
        if g._layer_done_2x2(): break
        anchor = [i for i in range(4) if bottom_slot(g, i)[0] == d]
        if not anchor:
            tops = [i for i in range(4) if d in top_cols(g, i)]
            if not tops:
                bad = [i for i in range(4) if d in set(bottom_slot(g, i))]
                front(c, SIDES[bad[0]]); do(c, "R U R' U'"); continue
            front(c, SIDES[tops[0]])
            while GD(c)._col(add(DOWN, F, R), DOWN) != d: do(c, "R U R' U'")
            continue
        i = anchor[0]
        _, A, B = bottom_slot(g, i)
        side = {SIDES[i]: A, SIDES[(i+1) % 4]: B, SIDES[(i+2) % 4]: A ^ 1, SIDES[(i+3) % 4]: B ^ 1}
        def good(g, j):
            return bottom_slot(g, j) == (d, side[SIDES[j]], side[SIDES[(j+1) % 4]])
        if any(d in top_cols(g, j) for j in range(4)):
            for _k in range(5):
                g = GD(c); hit = None
                for j in range(4):
                    cols = top_cols(g, j)
                    if d in cols and cols - {d} == {side[SIDES[j]], side[SIDES[(j+1) % 4]]}: hit = j
                if hit is not None: break
                do(c, "U")
            assert hit is not None
            # (side is fixed to the cube: circling around must not change it)
            rot = {(0,0,1): 0, (1,0,0): 1, (0,0,-1): 2, (-1,0,0): 3}[SIDES[hit]]
            front(c, SIDES[hit])
            for k in range(6):
                g = GD(c)
                a, b = F, R
                p = add(DOWN, a, b)
                want_a = side[SIDES[(hit) % 4]]; want_b = side[SIDES[(hit+1) % 4]]
                if (g._col(p, DOWN), g._col(p, a), g._col(p, b)) == (d, want_a, want_b): break
                do(c, "R U R' U'")
            continue
        for j in range(4):
            if not good(g, j):
                front(c, SIDES[j]); do(c, "R U R' U'"); break
    else:
        raise Exception("2x2 layer: too long")
    assert GD(c).advice()[0] != "layer"
    t = d ^ 1
    for _ in range(6):
        g = GD(c)
        if g._top_face_done(): break
        up = [i for i in range(4) if g._col(add(UP, SIDES[i], SIDES[(i+1) % 4]), UP) == t]
        L = (-1, 0, 0)
        if len(up) == 1:
            front(c, SIDES[(up[0] + 1) % 4])
        else:
            facing = L if len(up) == 0 else F
            for _k in range(5):
                if GD(c)._col(add(UP, F, L), facing) == t: break
                do(c, "U")
            assert GD(c)._col(add(UP, F, L), facing) == t, len(up)
        do(c, SUNE)
    else:
        raise Exception("2x2 top: too long")
    for _ in range(5):
        g = GD(c)
        step, note = g.advice()
        if step == "solved": return
        assert step == "top_corners_2x2", step
        if note == "turn":
            for _k in range(4):
                if GD(c)._solved(): return
                do(c, "U")
            raise Exception("2x2: turn did not solve")
        if note == "headlights":
            for s in SIDES:
                r = g._row_2x2(s, 1)
                if r[0] == r[1]: front(c, neg(s)); break
        do(c, PERM2)
    raise Exception("2x2 perm: too long")

MOVES = ["R", "L", "U", "D", "F", "B"]
def scramble(c, k, rng, faces=MOVES, slices=False):
    alg = []
    for _ in range(k):
        m = rng.choice(faces + (["M", "E", "S"] if slices else [])) + rng.choice(["", "'", "2"])
        alg.append(m)
    s = " ".join(alg)
    if slices:  # middle slices of a 3x3: as inner moves
        s = s.replace("M", "l").replace("E", "d").replace("S", "f")
    apply(c, s)
    return s


# --- Edge pairing (4x4, 5x5) ------------------------------------------------------------

FL = ((0,0,1), (-1,0,0)); FR = ((0,0,1), (1,0,0))
UW = "Uw' R U R' F R' F' R Uw"; DW = "Dw R U R' F R' F' R Dw'"; FLIP = "R U R' F R' F' R"
def pieces(g, a, b):
    along = tuple(1 - abs(a[q]) - abs(b[q]) for q in range(3))
    base = tuple(x * g.h for x in add(a, b))
    return [(t, (g._col(add(base, tuple(x * t for x in along)), a), g._col(add(base, tuple(x * t for x in along)), b)))
            for t in range(-g.h + 2, g.h - 1, 2)]
def edge_slots():
    for i in range(6):
        for j in range(i + 1, 6):
            a, b = NORMALS[i], NORMALS[j]
            if add(a, b) != (0, 0, 0): yield a, b
def paired(g, a, b): return len({p for _, p in pieces(g, a, b)}) == 1
OUTER = [m + s for m in "RLUDFB" for s in ["", "'", "2"]]
RUDB = [m + s for m in "RUDB" for s in ["", "'", "2"]]
def search(c, moves, goal, depth=4):
    for d in range(depth + 1):
        for seq in itertools.product(moves, repeat=d):
            e = c.copy(); apply(e, " ".join(seq))
            if goal(GD(e)): return " ".join(seq)
    return None

def pair_edges(c, n):
    for _ in range(80):
        g = GD(c)
        k = g._edges_paired()
        if k == 12 or (k == 11 and n == 5): return
        # put an edge that is missing a piece at the front-left (outer turns)
        if paired(g, *FL):
            do(c, search(c, OUTER, lambda g: not paired(g, *FL), 3))
            g = GD(c)
        fl = pieces(g, *FL)
        h = g.h
        ref = fl[len(fl) // 2][1] if n == 5 else fl[0][1]  # the middle piece (5x5), or the bottom one
        X, Y = ref
        # its missing piece: a wing with these colors, not already right in the front-left edge
        def wing_at_fr(g):
            for t, p in pieces(g, *FR):
                if t != 0 and set(p) == {X, Y}: return t, p
            return None
        here = {t for t, p in fl if p == ref and t != 0}
        # both its side pieces in it, but at the wrong heights (5x5): send one away first
        if sum(1 for t, p in fl if t != 0 and set(p) == {X, Y}) == 2:
            # (an unfinished edge at the front-right first, with R U D B)
            seq = search(c, RUDB, lambda g: not paired(g, *FR) and pieces(g, *FL) == fl, 3)
            assert seq is not None
            do(c, seq)
            k_before = GD(c)._edges_paired()
            do(c, UW)
            assert GD(c)._edges_paired() >= k_before, "a finished edge was broken"
            continue
        # bring it into the front-right edge with R U D B only
        seq = search(c, RUDB, lambda g: wing_at_fr(g) is not None and pieces(g, *FL) == fl, 4)
        assert seq is not None, "no R U D B way"
        do(c, seq)
        t, p = wing_at_fr(GD(c))
        if p[0] != X:  # the other color faces you: flip the front-right edge
            do(c, FLIP)
            assert pieces(GD(c), *FL) == fl
            t, p = wing_at_fr(GD(c))
            assert p[0] == X, "flip did not turn it"
        before = sum(1 for _, q in fl if q == ref)
        k_before = GD(c)._edges_paired()
        do(c, UW if t < 0 else DW)
        assert GD(c)._edges_paired() >= k_before, "a finished edge was broken"
        after = sum(1 for _, q in pieces(GD(c), *FL) if q == ref)
        assert after == before + 1, (n, t, fl, pieces(GD(c), *FL))
    raise Exception("pairing: too long")


def test_3x3_2x2():
        rng = random.Random(7)
        stats = {}
        for n, count in [(3, 400), (2, 400)]:
            moves = []
            for t in range(count):
                c = Cube(n)
                scramble(c, 25, rng, slices=(n == 3 and t % 2 == 0))
                LOG.clear()
                (solve3 if n == 3 else solve2)(c)
                assert GD(c)._solved(), (n, t)
                moves.append(sum(len(a.split()) for a in LOG))
            print(n, "x", n, ": solved", count, "of", count, " moves: avg", sum(moves) // len(moves), "max", max(moves))


def test_pairing():
    rng = random.Random(5)
    for n in (4, 5):
        worst = 0
        for trial in range(60):
            c = Cube(n)
            for _ in range(12):  # scramble the edges, keep the centers
                apply(c, " ".join(rng.choice(OUTER) for _ in range(4)))
                apply(c, rng.choice([UW, DW]))
            apply(c, " ".join(rng.choice(OUTER) for _ in range(10)))
            g = GD(c); assert g._centers_done() == 6
            LOG.clear()
            pair_edges(c, n)
            g = GD(c)
            if g.advice()[1] == "parity5":
                pass
            assert g._centers_done() == 6
            worst = max(worst, len(LOG))
        print(f"{n}x{n}: 60 of 60 paired by the new instructions (centers kept), up to {worst} steps")


def test_parities():
    rng = random.Random(11)
    OUTER = [m + s for m in "RLUDFB" for s in ["", "'", "2"]]
    counts = {}
    for t in range(300):
        c = Cube(4)
        scramble(c, 20, rng)
        if t % 3 != 2: apply(c, OLL_PARITY)   # a flipped dedge
        scramble(c, 10, rng)
        if t % 2 == 0: apply(c, PLL_PARITY)   # two dedges swapped
        scramble(c, 15, rng)
        LOG.clear()
        solve3(c)
        assert GD(c)._solved(), t
        used = [a for a in LOG if a in (OLL_PARITY, PLL_PARITY)]
        counts[len(used)] = counts.get(len(used), 0) + 1
    print("4x4: 300 of 300 solved; parity algorithms used per solve:", counts)

    def unpaired(g):
        for i in range(6):
            for j in range(i + 1, 6):
                a, b = NORMALS[i], NORMALS[j]
                if add(a, b) == (0, 0, 0): continue
                along = tuple(1 - abs(a[q]) - abs(b[q]) for q in range(3))
                if len({(g._col(add(tuple(x * g.h for x in add(a, b)), tuple(x * t for x in along)), a),
                         g._col(add(tuple(x * g.h for x in add(a, b)), tuple(x * t for x in along)), b))
                        for t in range(-g.h + 2, g.h - 1, 2)}) > 1:
                    return (a, b)
    for t in range(100):
        c = Cube(5)
        apply(c, OLL_PARITY)
        scramble(c, 20, rng)
        g = GD(c)
        assert g.advice() == ("edges", "parity5"), g.advice()
        # "Put that edge at the front of the top": the shortest outer turns that bring it there
        done = False
        for depth in range(4):
            for seq in itertools.product(OUTER, repeat=depth):
                d = c.copy(); apply(d, " ".join(seq))
                if set(unpaired(GD(d))) == {(0, 1, 0), (0, 0, 1)}:
                    c = d; done = True; break
            if done: break
        assert done
        apply(c, OLL_PARITY)
        assert GD(c)._edges_paired() == 12
        LOG.clear(); solve3(c)
        assert GD(c)._solved()
    print("5x5: 100 of 100 last-edge parities seen, fixed and solved")


if __name__ == "__main__":
    test_3x3_2x2()
    test_parities()
    test_pairing()
    print("All good: every cube was solved by following the instructions.")
