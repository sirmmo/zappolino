#!/usr/bin/env python3
"""Builds Zappolino 1325's two maps from open data:

  python3 tools/build_maps.py [--preview]

Inputs (data/raw/, filled by tools/fetch_data.sh, not committed):
  dem.bil/.hdr      Copernicus DEM GLO-30, cropped to 11.02-11.38 E, 44.39-44.54 N (float32)
  osm-lines.json    OpenStreetMap: roads, rivers and streams, woods, vineyards, Bologna's walls
  osm-places.json   OpenStreetMap: villages, hamlets, castles, gates

Outputs (maps/, committed):
  campo.json/.bin   the field of Zappolino: Modena's camp on the Ziribega plateau, Bologna's on the
                    slope below Zappolino's castle (the deployments in it.wikipedia's account),
                    the Bersagliera in between, Monteveglio and Oliveto to the north.
  strada.json/.bin  the road to Bologna: from the field to Porta San Felice and the walls,
                    squeezed along its length (about 1:75) more than across it (about 1:33).

The .bin holds the heights, uint16 little-endian, row by row from the north-west: the low 15
bits are (height - base) / step in game metres, the top bit marks water. Only the standard
library is used (--preview needs Pillow, to draw maps/preview-*.png for checking by eye).
"""
import json
import math
import os
import random
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, "data", "raw")
OUT = os.environ.get("MAPS_OUT") or os.path.join(ROOT, "maps")

M_LAT = 110574.0
M_LON0 = 111320.0


# ---------------------------------------------------------------------------------------------
# Inputs

class DEM:
    def __init__(self, path):
        hdr = open(path[:-4] + ".hdr").read()
        kv = {}
        for line in hdr.splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                kv[k.strip()] = v.strip()
        self.nx = int(kv["samples"])
        self.ny = int(kv["lines"])
        info = kv["map info"].strip("{}").split(",")
        self.lon0 = float(info[3])
        self.lat0 = float(info[4])
        self.dlon = float(info[5])
        self.dlat = float(info[6])
        raw = open(path, "rb").read()
        self.z = struct.unpack("<%df" % (self.nx * self.ny), raw)

    def at(self, lat, lon):
        px = (lon - self.lon0) / self.dlon - 0.5
        py = (self.lat0 - lat) / self.dlat - 0.5
        px = min(max(px, 0), self.nx - 1.001)
        py = min(max(py, 0), self.ny - 1.001)
        ix, iy = int(px), int(py)
        tx, ty = px - ix, py - iy
        i = iy * self.nx + ix
        a, b = self.z[i], self.z[i + 1]
        c, d = self.z[i + self.nx], self.z[i + self.nx + 1]
        return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


class Frame:
    """Game coordinates for a box of the world: x along theta (from east, counter-clockwise),
    z across it (game z grows to the right of x, i.e. southward when x points east)."""

    def __init__(self, lat, lon, theta_deg, mx, mz, vs):
        self.lat, self.lon = lat, lon
        self.th = math.radians(theta_deg)
        self.mx, self.mz, self.vs = mx, mz, vs
        self.klon = M_LON0 * math.cos(math.radians(lat))

    def game(self, lat, lon):
        e = (lon - self.lon) * self.klon
        n = (lat - self.lat) * M_LAT
        u = e * math.cos(self.th) + n * math.sin(self.th)
        v = -e * math.sin(self.th) + n * math.cos(self.th)
        return (u / self.mx, -v / self.mz)

    def geo(self, x, z):
        u, v = x * self.mx, -z * self.mz
        e = u * math.cos(self.th) - v * math.sin(self.th)
        n = u * math.sin(self.th) + v * math.cos(self.th)
        return (self.lat + n / M_LAT, self.lon + e / self.klon)


def load_osm():
    lines = json.load(open(os.path.join(RAW, "osm-lines.json")))["elements"]
    places = json.load(open(os.path.join(RAW, "osm-places.json")))["elements"]
    return lines, places


# ---------------------------------------------------------------------------------------------
# Geometry helpers

def simplify(pts, tol):
    """Douglas-Peucker."""
    if len(pts) < 3:
        return pts
    a, b = pts[0], pts[-1]
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = math.hypot(dx, dz) or 1e-9
    best, bi = 0.0, 0
    for i in range(1, len(pts) - 1):
        p = pts[i]
        d = abs((p[0] - a[0]) * dz - (p[1] - a[1]) * dx) / L
        if d > best:
            best, bi = d, i
    if best <= tol:
        return [a, b]
    return simplify(pts[: bi + 1], tol)[:-1] + simplify(pts[bi:], tol)


def clip_polyline(pts, xmin, xmax, zmin, zmax):
    """Keeps the runs of a polyline inside a box (points just outside kept, to reach the edge)."""
    runs, cur = [], []
    inside = lambda p: xmin <= p[0] <= xmax and zmin <= p[1] <= zmax
    for i, p in enumerate(pts):
        if inside(p) or (i > 0 and inside(pts[i - 1])) or (i + 1 < len(pts) and inside(pts[i + 1])):
            cur.append(p)
        elif cur:
            runs.append(cur)
            cur = []
    if cur:
        runs.append(cur)
    return [r for r in runs if len(r) >= 2]


def seg_dist(p, a, b):
    dx, dz = b[0] - a[0], b[1] - a[1]
    l2 = dx * dx + dz * dz
    t = 0.0 if l2 == 0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / l2))
    q = (a[0] + dx * t, a[1] + dz * t)
    return math.hypot(p[0] - q[0], p[1] - q[1])


def poly_dist(p, pts):
    return min(seg_dist(p, pts[i], pts[i + 1]) for i in range(len(pts) - 1))


def in_poly(p, poly):
    x, z = p
    c = False
    j = len(poly) - 1
    for i in range(len(poly)):
        xi, zi = poly[i]
        xj, zj = poly[j]
        if (zi > z) != (zj > z) and x < (xj - xi) * (z - zi) / ((zj - zi) or 1e-12) + xi:
            c = not c
        j = i
    return c


def r2(v):
    return round(v, 2)


# ---------------------------------------------------------------------------------------------
# A map

class Map:
    def __init__(self, mid, name, frame, size, grid_size, cell, seed):
        self.id, self.name, self.f = mid, name, frame
        self.w, self.h = size
        self.gw, self.gh = grid_size
        self.cell = cell
        self.nx = int(round(self.gw / cell)) + 1
        self.nz = int(round(self.gh / cell)) + 1
        self.x0 = -self.gw / 2
        self.z0 = -self.gh / 2
        self.rng = random.Random(seed)
        self.points, self.labels = {}, []
        self.roads, self.rivers, self.places = [], [], []
        self.houses, self.castles, self.trees, self.vines = [], [], [], []
        self.circles, self.boxes, self.segs = [], [], []
        self.waypoints, self.links = [], []
        self.keep_clear = []   # (x, z, r): no houses or trees here
        self.extra = {}

    def inside(self, x, z, margin=0.0):
        return abs(x) <= self.w / 2 - margin and abs(z) <= self.h / 2 - margin

    def in_grid(self, x, z):
        return abs(x) <= self.gw / 2 and abs(z) <= self.gh / 2

    def at(self, lat, lon):
        return self.f.game(lat, lon)

    def free(self, x, z, r):
        for (cx, cz, cr) in self.keep_clear:
            if math.hypot(x - cx, z - cz) < cr + r:
                return False
        for (hx, hz, rot, hw, hd, _s) in self.houses:
            if math.hypot(x - hx, z - hz) < max(hw, hd) + r + 0.8:
                return False
        return True

    # -- terrain
    def heights(self, dem, carve):
        hs = []
        for j in range(self.nz):
            z = self.z0 + j * self.cell
            for i in range(self.nx):
                x = self.x0 + i * self.cell
                lat, lon = self.f.geo(x, z)
                hs.append(dem.at(lat, lon) / self.f.vs)
        base = min(hs)
        water = [0] * len(hs)
        for rv in self.rivers:
            pts, w = rv["pts"], rv["w"]
            for k in range(len(pts) - 1):
                a, b = pts[k], pts[k + 1]
                x1, x2 = min(a[0], b[0]) - w, max(a[0], b[0]) + w
                z1, z2 = min(a[1], b[1]) - w, max(a[1], b[1]) + w
                for j in range(max(0, int((z1 - self.z0) / self.cell)), min(self.nz, int((z2 - self.z0) / self.cell) + 2)):
                    for i in range(max(0, int((x1 - self.x0) / self.cell)), min(self.nx, int((x2 - self.x0) / self.cell) + 2)):
                        p = (self.x0 + i * self.cell, self.z0 + j * self.cell)
                        d = seg_dist(p, a, b)
                        if d <= w * 0.5 + self.cell * 0.5:
                            water[j * self.nx + i] = 1
        # Carve the beds a little, after marking (so the carving does not spread).
        out = list(hs)
        for idx, wv in enumerate(water):
            if wv:
                out[idx] = hs[idx] - carve
        base = min(out)
        step = 0.02
        data = bytearray()
        for idx, v in enumerate(out):
            q = int(round((v - base) / step))
            q = max(0, min(0x7FFF, q)) | (0x8000 if water[idx] else 0)
            data += struct.pack("<H", q)
        self.base, self.step, self.bin = base, step, bytes(data)
        self._hs = out

    def height(self, x, z):
        fx = min(max((x - self.x0) / self.cell, 0), self.nx - 1.001)
        fz = min(max((z - self.z0) / self.cell, 0), self.nz - 1.001)
        ix, iz = int(fx), int(fz)
        tx, tz = fx - ix, fz - iz
        i = iz * self.nx + ix
        a, b, c, d = self._hs[i], self._hs[i + 1], self._hs[i + self.nx], self._hs[i + self.nx + 1]
        return (a * (1 - tx) + b * tx) * (1 - tz) + (c * (1 - tx) + d * tx) * tz

    # -- features from OSM
    def add_lines(self, lines, road_kinds, river_min_w=1.2):
        widths = {"trunk": 3.4, "primary": 3.0, "secondary": 2.6, "tertiary": 2.2, "unclassified": 1.8}
        hx, hz = self.gw / 2, self.gh / 2
        for e in lines:
            t = e.get("tags", {})
            geom = e.get("geometry")
            if not geom:
                continue
            pts = [self.at(g["lat"], g["lon"]) for g in geom]
            if t.get("highway") in road_kinds:
                for run in clip_polyline(pts, -hx, hx, -hz, hz):
                    run = simplify(run, 0.6)
                    self.roads.append({"k": t["highway"], "w": widths.get(t["highway"], 2.0), "name": t.get("name", ""),
                                       "pts": [[r2(p[0]), r2(p[1])] for p in run]})
            elif t.get("waterway") in ("river", "stream"):
                river = t.get("waterway") == "river"
                w = 4.0 if river else river_min_w
                for run in clip_polyline(pts, -hx, hx, -hz, hz):
                    run = simplify(run, 0.5)
                    self.rivers.append({"name": t.get("name", ""), "w": w, "river": river,
                                        "pts": [[r2(p[0]), r2(p[1])] for p in run]})

    def add_places(self, places, kinds, house_counts, box=None):
        for e in places:
            t = e.get("tags", {})
            kind = t.get("place") or t.get("historic")
            if kind not in kinds or not t.get("name"):
                continue
            lat = e.get("lat", e.get("center", {}).get("lat"))
            lon = e.get("lon", e.get("center", {}).get("lon"))
            x, z = self.at(lat, lon)
            if not self.in_grid(x, z):
                continue
            self.places.append({"name": t["name"], "kind": kind, "x": r2(x), "z": r2(z)})
            n = house_counts.get(kind, 0)
            self.village(x, z, n)

    def village(self, x, z, n, spread=None, storeys=1):
        spread = spread or (3.0 + n * 0.9)
        tries = 0
        made = 0
        while made < n and tries < n * 30:
            tries += 1
            a = self.rng.uniform(0, math.tau)
            d = self.rng.uniform(0 if made == 0 else 3.0, spread)
            hx, hz = x + math.cos(a) * d, z + math.sin(a) * d
            hw, hd = self.rng.uniform(1.6, 2.6), self.rng.uniform(1.3, 2.0)
            if not self.in_grid(hx, hz) or not self.free(hx, hz, max(hw, hd)):
                continue
            if any(poly_dist((hx, hz), rd["pts"]) < rd["w"] * 0.5 + max(hw, hd) + 0.5 for rd in self.roads if len(rd["pts"]) > 1 and self._near_poly(hx, hz, rd["pts"])):
                continue
            if any(poly_dist((hx, hz), rv["pts"]) < rv["w"] + max(hw, hd) for rv in self.rivers if len(rv["pts"]) > 1 and self._near_poly(hx, hz, rv["pts"])):
                continue
            # Face the nearest road, roughly.
            rot = self.rng.choice([0, math.pi / 2]) + self.rng.uniform(-0.25, 0.25)
            self.houses.append((r2(hx), r2(hz), round(rot, 3), r2(hw), r2(hd), storeys if made else max(storeys, self.rng.choice([1, 1, 2]))))
            made += 1

    def _near_poly(self, x, z, pts, r=12):
        return any(abs(p[0] - x) < r + 30 and abs(p[1] - z) < r + 30 for p in pts)

    def woods(self, lines, density, kinds=("wood", "forest")):
        """Trees inside the woods of OSM (oak and some cypress: autumn colours in the game)."""
        for e in lines:
            t = e.get("tags", {})
            if t.get("natural") not in kinds and t.get("landuse") not in kinds:
                continue
            geom = e.get("geometry")
            if not geom or len(geom) < 3:
                continue
            poly = [self.at(g["lat"], g["lon"]) for g in geom]
            xs = [p[0] for p in poly]
            zs = [p[1] for p in poly]
            area = 0.0
            for i in range(len(poly)):
                a, b = poly[i], poly[(i + 1) % len(poly)]
                area += a[0] * b[1] - b[0] * a[1]
            area = abs(area) / 2
            n = int(area * density)
            for _ in range(min(n, 400)):
                p = (self.rng.uniform(min(xs), max(xs)), self.rng.uniform(min(zs), max(zs)))
                if not in_poly(p, poly) or not self.in_grid(*p):
                    continue
                self.tree(p[0], p[1], "oak" if self.rng.random() < 0.85 else "cypress")

    def vineyards(self, lines, kinds=("vineyard", "orchard")):
        for e in lines:
            t = e.get("tags", {})
            if t.get("landuse") not in kinds:
                continue
            geom = e.get("geometry")
            if not geom or len(geom) < 3:
                continue
            poly = [self.at(g["lat"], g["lon"]) for g in geom]
            xs = [p[0] for p in poly]
            zs = [p[1] for p in poly]
            if not self.in_grid(sum(xs) / len(xs), sum(zs) / len(zs)):
                continue
            kind = t["landuse"]
            if kind == "vineyard":
                z = min(zs) + 1.0
                while z < max(zs):
                    run = None
                    x = min(xs)
                    while x <= max(xs):
                        ok = in_poly((x, z), poly) and self.free(x, z, 0.5)
                        if ok and run is None:
                            run = x
                        if (not ok or x + 0.5 > max(xs)) and run is not None:
                            if x - run > 2.0:
                                self.vines.append([r2(run), r2(z), r2(x), r2(z)])
                            run = None
                        x += 0.5
                    z += 1.6
            else:
                for _ in range(60):
                    p = (self.rng.uniform(min(xs), max(xs)), self.rng.uniform(min(zs), max(zs)))
                    if in_poly(p, poly):
                        self.tree(p[0], p[1], "fruit")

    def tree(self, x, z, kind, scale=None, solid=True):
        if not self.free(x, z, 0.8):
            return False
        for rd in self.roads:
            if self._near_poly(x, z, rd["pts"], 4) and poly_dist((x, z), rd["pts"]) < rd["w"] * 0.5 + 0.8:
                return False
        for rv in self.rivers:
            if self._near_poly(x, z, rv["pts"], 4) and poly_dist((x, z), rv["pts"]) < rv["w"] * 0.5 + 0.5:
                return False
        s = scale or round(self.rng.uniform(0.8, 1.3), 2)
        self.trees.append([r2(x), r2(z), kind, s])
        if solid and self.inside(x, z):
            self.circles.append([r2(x), r2(z), 0.45 if kind != "cypress" else 0.35])
        return True

    def scatter_trees(self, n, kinds):
        made = 0
        for _ in range(n * 6):
            if made >= n:
                break
            x = self.rng.uniform(-self.gw / 2, self.gw / 2)
            z = self.rng.uniform(-self.gh / 2, self.gh / 2)
            if self.tree(x, z, self.rng.choice(kinds)):
                made += 1

    def lines_of_cypresses(self, a, b, step=3.0):
        d = math.hypot(b[0] - a[0], b[1] - a[1])
        n = max(2, int(d / step))
        for k in range(n + 1):
            t = k / n
            self.tree(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, "cypress", 1.0)

    def finish_obstacles(self):
        for (x, z, rot, hw, hd, s) in self.houses:
            if self.inside(x, z):
                self.boxes.append([x, z, rot, hw, hd])
        # The wells' brick curbs (the bucket is still within reach from the curb).
        for k, p in self.points.items():
            if k.startswith("pozzo"):
                self.circles.append([r2(p[0]), r2(p[1]), 1.15])

    def clear_pt(self, x, z, r=0.8):
        """Is (x, z) clear of every obstacle (for spawns)?"""
        for (cx, cz, cr) in self.circles:
            if math.hypot(x - cx, z - cz) < cr + r:
                return False
        for (bx, bz, rot, hw, hd) in self.boxes:
            lx = (x - bx) * math.cos(-rot) - (z - bz) * math.sin(-rot)
            lz = (x - bx) * math.sin(-rot) + (z - bz) * math.cos(-rot)
            if abs(lx) < hw + r and abs(lz) < hd + r:
                return False
        for (x1, z1, x2, z2, t) in self.segs:
            if seg_dist((x, z), (x1, z1), (x2, z2)) < t + r:
                return False
        return self.inside(x, z, 1.5)

    def spawn_ring(self, x, z, n, r0, r1):
        out = []
        k = 0
        while len(out) < n and k < n * 20:
            a = k * 2.39996
            d = r0 + (r1 - r0) * ((k * 0.618) % 1.0)
            p = (x + math.cos(a) * d, z + math.sin(a) * d)
            if self.clear_pt(*p):
                out.append([r2(p[0]), r2(p[1])])
            k += 1
        return out

    def write(self, extra_json=None):
        os.makedirs(OUT, exist_ok=True)
        j = {
            "id": self.id, "name": self.name,
            "size": [self.w, self.h],
            "grid": {"nx": self.nx, "nz": self.nz, "cell": self.cell, "x0": self.x0, "z0": self.z0,
                     "base": round(self.base, 3), "step": self.step},
            "geo": {"lat": self.f.lat, "lon": self.f.lon, "theta": round(math.degrees(self.f.th), 3),
                    "mx": self.f.mx, "mz": self.f.mz, "vs": self.f.vs},
            "points": {k: [r2(v[0]), r2(v[1])] for k, v in self.points.items()},
            "labels": self.labels,
            "roads": self.roads, "rivers": self.rivers, "places": self.places,
            "houses": self.houses, "castles": self.castles, "trees": self.trees, "vines": self.vines,
            "circles": self.circles, "boxes": self.boxes, "segs": self.segs,
            "waypoints": self.waypoints, "links": self.links,
            "sources": {
                "dem": "Copernicus DEM GLO-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA",
                "osm": "© OpenStreetMap contributors, ODbL 1.0 (https://www.openstreetmap.org/copyright)",
            },
        }
        j.update(self.extra)
        if extra_json:
            j.update(extra_json)
        with open(os.path.join(OUT, self.id + ".json"), "w") as fh:
            json.dump(j, fh, separators=(",", ":"), ensure_ascii=False)
        with open(os.path.join(OUT, self.id + ".bin"), "wb") as fh:
            fh.write(self.bin)
        print("%s: %dx%d heights, %d roads, %d rivers, %d places, %d houses, %d trees, %d vine rows, %d KB json" % (
            self.id, self.nx, self.nz, len(self.roads), len(self.rivers), len(self.places), len(self.houses),
            len(self.trees), len(self.vines), os.path.getsize(os.path.join(OUT, self.id + ".json")) // 1024))


def ring(x, z, n, r0, r1, rng):
    out = []
    for k in range(n):
        a = k * 2.39996
        d = r0 + (r1 - r0) * ((k * 0.618) % 1.0)
        out.append([r2(x + math.cos(a) * d), r2(z + math.sin(a) * d)])
    return out


def row(a, b, n):
    return [[r2(a[0] + (b[0] - a[0]) * k / max(1, n - 1)), r2(a[1] + (b[1] - a[1]) * k / max(1, n - 1))] for k in range(n)]


# ---------------------------------------------------------------------------------------------
# The field of Zappolino

def build_campo(dem, lines, places):
    # 1:15 across the ground, heights 1:7.5 (twice as steep, to read as hills).
    f = Frame(44.4410, 11.0935, 0.0, 15.0, 15.0, 7.5)
    m = Map("campo", "Zappolino", f, (250, 190), (480, 450), 2.5, 1325)
    P = lambda lat, lon: m.at(lat, lon)
    ziribega = P(44.4425, 11.0820)
    bersagliera = P(44.4416, 11.0956)
    castello = P(44.4383, 11.1082)
    # The camps: Modena on the Ziribega plateau, Bologna on the slope below the castle
    # ("Prati di Saletto", between the Bersagliera and Zappolino).
    modena = (ziribega[0] - 6, ziribega[1] - 4)
    bologna = (castello[0] - 14, castello[1] - 6)
    mid = ((modena[0] + bologna[0]) / 2, (modena[1] + bologna[1]) / 2)
    # La Secchia's well: between the camps where both sides take as long to reach it and to get
    # home with it (measured with tests/reach.gd: the way from Modena's plateau is quicker, so
    # the well sits a little nearer Bologna than half-way; tests/sim_bots.gd swept the
    # offset: 0.75 m gave 8 wins each in 16 matches).
    to_bo = ((bologna[0] - mid[0]), (bologna[1] - mid[1]))
    L = math.hypot(*to_bo)
    shift = float(os.environ.get("WELL_SHIFT", "0.75"))
    pozzo_campo = (mid[0] + to_bo[0] / L * shift, mid[1] + to_bo[1] / L * shift - 8)
    # Zappolino 1325's well: Bologna's, in front of its line on the slope, a good way from its camp.
    pozzo_bologna = (bologna[0] + (modena[0] - bologna[0]) * 0.3, bologna[1] + (modena[1] - bologna[1]) * 0.3 - 6)
    m.points.update({"campo_modena": modena, "campo_bologna": bologna, "pozzo_campo": pozzo_campo,
                     "pozzo_bologna": pozzo_bologna, "castello": castello, "centro": mid})
    for (x, z, r) in [(modena[0], modena[1], 16), (bologna[0], bologna[1], 16), (pozzo_campo[0], pozzo_campo[1], 14),
                      (pozzo_bologna[0], pozzo_bologna[1], 13), (castello[0], castello[1], 12)]:
        m.keep_clear.append((x, z, r))
    m.add_lines(lines, ("primary", "secondary", "tertiary", "unclassified"))
    m.add_places(places, ("village", "hamlet", "town", "isolated_dwelling", "farm"),
                 {"town": 9, "village": 6, "hamlet": 3, "isolated_dwelling": 1, "farm": 2})
    # Castles: Zappolino's (documented from 1155), Monteveglio's and Oliveto's, where the
    # beaten Bolognese fled (it.wikipedia, Battaglia di Zappolino).
    for name, lat, lon, kind in [("Castello di Zappolino", 44.4383, 11.1082, "castle"),
                                 ("Monteveglio", 44.4691, 11.0921, "abbey"),
                                 ("Oliveto", 44.4732, 11.1239, "castle")]:
        x, z = P(lat, lon)
        m.castles.append({"name": name, "x": r2(x), "z": r2(z), "kind": kind})
        if m.inside(x, z):
            m.boxes.append([r2(x), r2(z), 0.0, 2.6, 2.6])
    m.woods(lines, 0.06)
    m.vineyards(lines)
    m.scatter_trees(160, ["oak", "oak", "oak", "cypress"])
    # Cypresses along the way up to the castle and by the wells.
    m.lines_of_cypresses((castello[0] - 4, castello[1] + 9), (castello[0] - 18, castello[1] + 14), 3.0)
    m.finish_obstacles()
    m.heights(dem, 0.5)
    # Spawns: on each camp, in a loose ring.
    camps = [bologna, modena]
    m.extra["goals"] = [{"x": r2(bologna[0]), "z": r2(bologna[1]), "r": 9.0}, {"x": r2(modena[0]), "z": r2(modena[1]), "r": 9.0}]
    m.extra["spawns"] = [m.spawn_ring(c[0], c[1], 12, 3, 11) for c in camps]
    m.extra["modes"] = {
        # Zappolino 1325: Bologna holds the field at its well; Modena attacks from the plateau.
        "zappolino": {
            "goals": [{"x": r2(pozzo_bologna[0]), "z": r2(pozzo_bologna[1]), "r": 6.0},
                      {"x": r2(modena[0]), "z": r2(modena[1]), "r": 9.0}],
            "spawns": [m.spawn_ring(bologna[0] + 8, bologna[1] + 4, 12, 4, 13), m.spawn_ring(modena[0] - 4, modena[1], 12, 3, 11)],
        }
    }
    m.labels = [{"t": "Ziribega", "x": r2(ziribega[0]), "z": r2(ziribega[1])},
                {"t": "Prati di Saletto", "x": r2((bersagliera[0] + castello[0]) / 2), "z": r2((bersagliera[1] + castello[1]) / 2 + 4)}]
    m.write()
    return m


# ---------------------------------------------------------------------------------------------
# The road to Bologna

def build_strada(dem, lines, places):
    # Along the plain at the foot of the hills, where the pursuers razed Crespellano and Zola
    # and the Reno weir at Casalecchio (it.wikipedia, Battaglia di Zappolino), to Porta San Felice.
    a = (44.4920, 11.1250)       # below Crespellano, the way back to the field and to Modena
    b = (44.4992, 11.3272)       # Porta San Felice
    klon = M_LON0 * math.cos(math.radians((a[0] + b[0]) / 2))
    e = (b[1] - a[1]) * klon
    n = (b[0] - a[0]) * M_LAT
    theta = math.degrees(math.atan2(n, e))
    length = math.hypot(e, n)
    # The way to the field at x = -125, the gate at x = +118: about 1:66 along, 1:36 across,
    # heights 1:10.
    mx = length / 243.0
    centre_m = ((125 - 118) / 2.0) * mx
    clat = a[0] + (n / length) * (length / 2 + centre_m) / M_LAT
    clon = a[1] + (e / length) * (length / 2 + centre_m) / klon
    f = Frame(clat, clon, theta, mx, 36.0, 10.0)
    m = Map("strada", "La strada di Bologna", f, (280, 120), (360, 200), 2.0, 1326)
    P = lambda lat, lon: m.at(lat, lon)
    gate = P(*b)
    m.add_lines(lines, ("trunk", "primary", "secondary"), river_min_w=1.0)
    # Inside the walls the modern streets mean nothing: drop them (the city is drawn as houses).
    gx = P(*b)[0]
    m.roads = [r for r in m.roads if min(p[0] for p in r["pts"]) < gx - 2]
    m.rivers = [r for r in m.rivers if r["river"] or min(p[0] for p in r["pts"]) < gx - 2]
    def crossing(name):
        best = None
        for rv in m.rivers:
            if name in rv["name"]:
                for p in rv["pts"]:
                    if best is None or abs(p[1]) < abs(best[1]):
                        best = p
        return best
    reno = crossing("Reno")
    lavino = crossing("Lavino")
    chase = (reno[0] - 10.0, 0.0)
    home = (lavino[0] - 8.0, 0.0)
    m.points["guado_lavino"] = home
    m.keep_clear.append((chase[0], chase[1], 14))
    m.keep_clear.append((home[0], home[1], 13))
    # The walls in 1325: the third circle (the "Circla") was still a palisade and ditch; its
    # brick walls were begun in 1327 (it.wikipedia, Mura di Bologna). The gates near San Felice.
    ring_pts = []
    for e2 in lines:
        t = e2.get("tags", {})
        if t.get("highway") and t.get("name", "").startswith("Viale ") and e2.get("geometry"):
            for g in e2["geometry"]:
                x, z = P(g["lat"], g["lon"])
                if abs(z) < m.gh / 2 + 20 and x > gate[0] - 20:
                    ring_pts.append((x, z))
    # The palisade: a line through the gates (fitted to the ring roads where they are).
    gates = []
    for name, lat, lon in [("Porta San Felice", 44.4992, 11.3272), ("Porta Lame", 44.5023, 11.3333),
                           ("Porta Saragozza", 44.4905, 11.3299)]:
        x, z = P(lat, lon)
        if abs(z) < m.h / 2 - 6:
            gates.append({"name": name, "x": r2(x), "z": r2(z)})
    # The wall runs north-south through the gates; outside it, open country.
    gates.sort(key=lambda g: g["z"])
    wall = [(gates[0]["x"] + (gates[0]["x"] - gates[-1]["x"]) * 0.0, -m.gh / 2)] + [(g["x"], g["z"]) for g in gates] + [(gates[-1]["x"], m.gh / 2)]
    gap = 3.2
    for k in range(len(wall) - 1):
        p, q = wall[k], wall[k + 1]
        dx, dz = q[0] - p[0], q[1] - p[1]
        L = math.hypot(dx, dz)
        ux, uz = dx / L, dz / L
        s0 = gap if k > 0 else 0.0
        s1 = L - (gap if k + 1 < len(wall) - 1 else 0.0)
        if s1 > s0:
            m.segs.append([r2(p[0] + ux * s0), r2(p[1] + uz * s0), r2(p[0] + ux * s1), r2(p[1] + uz * s1), 0.7])
    for g in gates:
        # The gate's towers: each side of the opening.
        for side in (-1, 1):
            m.boxes.append([r2(g["x"]), r2(g["z"] + side * (gap + 1.6)), 0.0, 1.9, 1.6])
        m.keep_clear.append((g["x"], g["z"], 9))
        out_p = (g["x"] - 7, g["z"])
        in_p = (g["x"] + 7, g["z"])
        i = len(m.waypoints)
        m.waypoints += [[r2(out_p[0]), r2(out_p[1])], [r2(in_p[0]), r2(in_p[1])]]
        m.links.append([i, i + 1])
    nwp = len(m.waypoints)
    for i in range(0, nwp, 2):
        for j in range(i + 2, nwp, 2):
            m.links.append([i, j])
            m.links.append([i + 1, j + 1])
    m.extra["walls"] = {"line": [[r2(p[0]), r2(p[1])] for p in wall], "gates": gates, "gap": gap, "kind": "palisade"}
    sf = gates[[g["name"] for g in gates].index("Porta San Felice")]
    # The well "not far from the gate" (Tassoni, canto I, 43), in front of Porta San Felice.
    pozzo = (sf["x"] - 9.0, sf["z"] + 3.0)
    m.points.update({"porta_san_felice": (sf["x"], sf["z"]), "pozzo_san_felice": pozzo,
                     "campo_modena": (-128, 0), "citta": (sf["x"] + 14, sf["z"])})
    for (x, z, r) in [(pozzo[0], pozzo[1], 10), (-128, 0, 14), (sf["x"] + 14, sf["z"], 10)]:
        m.keep_clear.append((x, z, r))
    m.add_places(places, ("village", "town", "hamlet", "suburb"), {"town": 7, "village": 5, "hamlet": 2, "suburb": 4})
    # Inside the walls: the city, close-packed, and its towers (the Asinelli and the Garisenda
    # stood by 1325) as a skyline beyond.
    for k in range(70):
        x = m.rng.uniform(sf["x"] + 6, m.gw / 2 - 2)
        z = m.rng.uniform(-m.gh / 2 + 4, m.gh / 2 - 4)
        if x < sf["x"] + 24 and abs(z - sf["z"]) < 8:
            continue
        if any(seg_dist((x, z), (s[0], s[1]), (s[2], s[3])) < 5 for s in m.segs):
            continue
        hw, hd = m.rng.uniform(1.8, 3.0), m.rng.uniform(1.6, 2.6)
        if m.free(x, z, max(hw, hd)):
            m.houses.append((r2(x), r2(z), 0.0, r2(hw), r2(hd), m.rng.choice([1, 2, 2, 3])))
    towers = [("Torre degli Asinelli", 44.4943, 11.3466, 97), ("Garisenda", 44.4942, 11.3462, 48)]
    m.labels.append({"t": "Casalecchio", "x": r2(P(44.4760, 11.2757)[0]), "z": r2(P(44.4760, 11.2757)[1])})
    m.extra["towers"] = []
    for name, lat, lon, hgt in towers:
        x, z = P(lat, lon)
        m.extra["towers"].append({"name": name, "x": r2(min(x, m.gw / 2 - 4)), "z": r2(z), "h": hgt})
    m.scatter_trees(170, ["oak", "oak", "poplar", "cypress"])
    m.finish_obstacles()
    m.heights(dem, 0.4)
    city_spawn = (sf["x"] + 12, sf["z"])
    m.extra["goals"] = [{"x": r2(pozzo[0]), "z": r2(pozzo[1]), "r": 6.0}, {"x": r2(home[0]), "z": 0.0, "r": 10.0}]
    m.labels.append({"t": "Lavino", "x": r2(lavino[0]), "z": r2(lavino[1] - 6)})
    m.labels.append({"t": "Reno", "x": r2(reno[0]), "z": r2(reno[1] - 6)})
    # The pursuers' camp: under the walls, just past the Reno (they ran palii outside the walls
    # for days, per the chronicles); their goal: back across the Lavino, the road home to Modena.
    m.points["campo_inseguitori"] = chase
    m.extra["spawns"] = [
        m.spawn_ring(city_spawn[0], city_spawn[1], 12, 3, 9),
        m.spawn_ring(chase[0], chase[1], 12, 3, 12),
    ]
    m.labels += [{"t": g["name"], "x": g["x"], "z": g["z"] - 7} for g in gates]
    m.write()
    return m


def preview(m, path):
    from PIL import Image, ImageDraw
    s = 3
    W, H = int(m.gw * s), int(m.gh * s)
    img = Image.new("RGB", (W, H))
    px = img.load()
    hs = m._hs
    lo, hi = min(hs), max(hs)
    for y in range(H):
        for x in range(W):
            gx = x / s - m.gw / 2
            gz = y / s - m.gh / 2
            hgt = m.height(gx, gz)
            shade = m.height(gx - 1, gz - 1) - hgt
            v = (hgt - lo) / ((hi - lo) or 1)
            c = int(90 + 120 * v + shade * 30)
            px[x, y] = (max(0, min(255, c)), max(0, min(255, c + 10)), max(0, min(255, c - 20)))
    d = ImageDraw.Draw(img)
    T = lambda p: ((p[0] + m.gw / 2) * s, (p[1] + m.gh / 2) * s)
    for rv in m.rivers:
        d.line([T(p) for p in rv["pts"]], fill=(60, 110, 220), width=max(1, int(rv["w"] * s * 0.5)))
    for rd in m.roads:
        d.line([T(p) for p in rd["pts"]], fill=(200, 170, 120), width=max(1, int(rd["w"] * s * 0.4)))
    for (x, z, kind, sc) in m.trees:
        d.point(T((x, z)), fill=(40, 90, 30) if kind == "cypress" else (190, 110, 40))
    for v in m.vines:
        d.line([T((v[0], v[1])), T((v[2], v[3]))], fill=(150, 120, 60))
    for (x, z, rot, hw, hd, st) in m.houses:
        d.rectangle([T((x - hw, z - hd)), T((x + hw, z + hd))], fill=(170, 70, 50))
    for sg in m.segs:
        d.line([T((sg[0], sg[1])), T((sg[2], sg[3]))], fill=(40, 30, 20), width=3)
    for c in m.castles:
        d.rectangle([T((c["x"] - 3, c["z"] - 3)), T((c["x"] + 3, c["z"] + 3))], fill=(240, 240, 240))
    for k, p in m.points.items():
        d.ellipse([T((p[0] - 2, p[1] - 2)), T((p[0] + 2, p[1] + 2))], fill=(255, 255, 0))
        d.text(T((p[0] + 3, p[1])), k, fill=(255, 255, 0))
    for pl in m.places:
        if pl["kind"] in ("village", "town", "hamlet"):
            d.text(T((pl["x"], pl["z"])), pl["name"], fill=(255, 255, 255))
    d.rectangle([T((-m.w / 2, -m.h / 2)), T((m.w / 2, m.h / 2))], outline=(255, 0, 0))
    img.save(path)


def main():
    dem = DEM(os.path.join(RAW, "dem.bil"))
    lines, places = load_osm()
    maps = [build_campo(dem, lines, places), build_strada(dem, lines, places)]
    if "--preview" in sys.argv:
        for m in maps:
            preview(m, os.path.join(ROOT, "build", "preview-%s.png" % m.id))


if __name__ == "__main__":
    main()
