#!/usr/bin/env python3
"""Convert an SVG path's elliptical arcs to cubic beziers, and emit Swift.

The mark is authored as arcs (the construction is arc-based and must stay that
way in the source of truth, assets/logo.svg). SwiftUI's Path has no SVG-arc
primitive, so the arcs are converted here — offline, once — and the result is
checked by re-emitting an SVG from the beziers and diffing the two renders.
"""
import math, re

def _parse(d):
    toks = re.findall(r'([MmLlAaZzHhVv])|(-?\d*\.?\d+(?:e-?\d+)?)', d)
    out = []
    for cmd, num in toks:
        out.append(cmd if cmd else float(num))
    return out

def arc_to_beziers(x0, y0, rx, ry, phi, large, sweep, x, y):
    """Endpoint -> centre parameterisation (SVG spec F.6.5), then arc -> cubics."""
    if x0 == x and y0 == y:
        return []
    phi = math.radians(phi)
    cp, sp = math.cos(phi), math.sin(phi)
    dx2, dy2 = (x0 - x) / 2.0, (y0 - y) / 2.0
    x1p, y1p = cp * dx2 + sp * dy2, -sp * dx2 + cp * dy2
    rx, ry = abs(rx), abs(ry)
    lam = x1p**2 / rx**2 + y1p**2 / ry**2
    if lam > 1:
        s = math.sqrt(lam); rx, ry = rx * s, ry * s
    num = rx**2 * ry**2 - rx**2 * y1p**2 - ry**2 * x1p**2
    den = rx**2 * y1p**2 + ry**2 * x1p**2
    co = math.sqrt(max(0.0, num / den))
    if large == sweep: co = -co
    cxp, cyp = co * rx * y1p / ry, -co * ry * x1p / rx
    cx = cp * cxp - sp * cyp + (x0 + x) / 2.0
    cy = sp * cxp + cp * cyp + (y0 + y) / 2.0

    def ang(ux, uy, vx, vy):
        d = (ux*vx + uy*vy) / (math.hypot(ux,uy) * math.hypot(vx,vy))
        a = math.acos(max(-1.0, min(1.0, d)))
        return -a if ux*vy - uy*vx < 0 else a

    th1 = ang(1, 0, (x1p-cxp)/rx, (y1p-cyp)/ry)
    dth = ang((x1p-cxp)/rx, (y1p-cyp)/ry, (-x1p-cxp)/rx, (-y1p-cyp)/ry)
    if not sweep and dth > 0: dth -= 2*math.pi
    elif sweep and dth < 0: dth += 2*math.pi

    n = max(1, int(math.ceil(abs(dth) / (math.pi/2))))
    out, delta = [], dth / n
    t = (4.0/3.0) * math.tan(delta/4.0)
    for i in range(n):
        a1 = th1 + i*delta
        a2 = a1 + delta
        def pt(a):
            return (cp*rx*math.cos(a) - sp*ry*math.sin(a) + cx,
                    sp*rx*math.cos(a) + cp*ry*math.sin(a) + cy)
        def dv(a):
            return (-cp*rx*math.sin(a) - sp*ry*math.cos(a),
                    -sp*rx*math.sin(a) + cp*ry*math.cos(a))
        p1, p2 = pt(a1), pt(a2)
        d1, d2 = dv(a1), dv(a2)
        out.append((p1[0]+t*d1[0], p1[1]+t*d1[1],
                    p2[0]-t*d2[0], p2[1]-t*d2[1], p2[0], p2[1]))
    return out

def convert(d):
    """-> list of ('M'|'L'|'C'|'Z', coords) with arcs flattened to cubics."""
    t = _parse(d); i = 0; cur = (0.0, 0.0); start = (0.0, 0.0); ops = []; cmd = None
    while i < len(t):
        if isinstance(t[i], str):
            cmd = t[i]; i += 1
            if cmd in 'Zz':
                ops.append(('Z', [])); cur = start; continue
        if cmd in 'Mm':
            x, y = t[i], t[i+1]; i += 2
            if cmd == 'm': x, y = cur[0]+x, cur[1]+y
            ops.append(('M', [x, y])); cur = start = (x, y); cmd = 'L' if cmd=='M' else 'l'
        elif cmd in 'Ll':
            x, y = t[i], t[i+1]; i += 2
            if cmd == 'l': x, y = cur[0]+x, cur[1]+y
            ops.append(('L', [x, y])); cur = (x, y)
        elif cmd in 'Aa':
            rx, ry, rot, la, sw, x, y = t[i:i+7]; i += 7
            if cmd == 'a': x, y = cur[0]+x, cur[1]+y
            for c in arc_to_beziers(cur[0], cur[1], rx, ry, rot, int(la), int(sw), x, y):
                ops.append(('C', list(c)))
            cur = (x, y)
        else:
            raise ValueError(f"unsupported command {cmd!r}")
    return ops

def to_svg_d(ops):
    p = []
    for op, c in ops:
        if op == 'M': p.append(f"M{c[0]:.4f} {c[1]:.4f}")
        elif op == 'L': p.append(f"L{c[0]:.4f} {c[1]:.4f}")
        elif op == 'C': p.append("C" + " ".join(f"{v:.4f}" for v in c))
        elif op == 'Z': p.append("Z")
    return "".join(p)

def to_swift(ops, box=64.0, indent=" " * 8):
    """Emit SwiftUI Path calls normalised to a unit square scaled by `s`."""
    L = []
    for op, c in ops:
        n = [v / box for v in c]
        if op == 'M':
            L.append(f"{indent}p.move(to: CGPoint(x: {n[0]:.6f} * s + o.x, y: {n[1]:.6f} * s + o.y))")
        elif op == 'L':
            L.append(f"{indent}p.addLine(to: CGPoint(x: {n[0]:.6f} * s + o.x, y: {n[1]:.6f} * s + o.y))")
        elif op == 'C':
            L.append(f"{indent}p.addCurve(to: CGPoint(x: {n[4]:.6f} * s + o.x, y: {n[5]:.6f} * s + o.y),")
            L.append(f"{indent}           control1: CGPoint(x: {n[0]:.6f} * s + o.x, y: {n[1]:.6f} * s + o.y),")
            L.append(f"{indent}           control2: CGPoint(x: {n[2]:.6f} * s + o.x, y: {n[3]:.6f} * s + o.y))")
        elif op == 'Z':
            L.append(f"{indent}p.closeSubpath()")
    return "\n".join(L)
