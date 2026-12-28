"""Builds the DMR part mods (.bin) and the vehicles that carry them. Python 3, nothing to install.

    python parts/source/build.py

Each part ends up in parts/ as NAME.xml plus a NAME folder, which is how Stormworks saves a
vehicle that uses modded parts.
"""
import hashlib, re, shutil, struct
from pathlib import Path

SRC = Path(__file__).resolve().parent
OUT = SRC.parent
GREY, DARK = (0x54, 0x54, 0x54), (0x10, 0x11, 0x13)


class Mesh:
    """Flat-shaded quads and polygons. The front of these parts faces +Y."""
    def __init__(self):
        self.v, self.i = [], []

    def poly(self, pts, normal, color):
        base = len(self.v)
        self.v += [(p, color, normal) for p in pts]
        for k in range(1, len(pts) - 1):
            a, b, c = pts[0], pts[k], pts[k + 1]
            u, w = [b[j] - a[j] for j in range(3)], [c[j] - a[j] for j in range(3)]
            n = (u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0])
            # the game winds triangles so this cross product points away from the normal
            away = sum(n[j] * normal[j] for j in range(3)) < 0
            self.i += [base, base + k, base + k + 1] if away else [base, base + k + 1, base + k]

    def rect(self, x0, z0, x1, z1, y, color):
        self.poly([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], (0, 1, 0), color)

    def frame(self, o, i, y0, y1, color):
        """Sloped ring from rectangle o at height y0 to rectangle i at height y1."""
        c = lambda r, y: [(r[0], y, r[1]), (r[2], y, r[1]), (r[2], y, r[3]), (r[0], y, r[3])]
        a, b = c(o, y0), c(i, y1)
        d = o[0] - i[0], y0 - y1  # how far in, how far down
        run, drop = abs(d[0]), d[1]
        size = (run * run + drop * drop) ** .5 or 1
        for k, (nx, nz) in enumerate(((0, 1), (-1, 0), (0, -1), (1, 0))):
            n = (0, 1, 0) if not drop else (nx * drop / size, run / size, nz * drop / size)
            self.poly([a[k], a[(k + 1) % 4], b[(k + 1) % 4], b[k]], n, color)

    def encode(self):
        lo = [min(v[0][k] for v in self.v) for k in range(3)]
        hi = [max(v[0][k] for v in self.v) for k in range(3)]
        b = b"mesh" + struct.pack("<IHI", 0x00010007, len(self.v), 0x13)
        for p, c, n in self.v:
            b += struct.pack("<3f4B3f", *p, *c, 255, *n)
        b += struct.pack("<I", len(self.i)) + struct.pack(f"<{len(self.i)}H", *self.i)
        b += struct.pack("<HIIHH6f", 1, 0, len(self.i), 0, 0, *lo, *hi)
        return b + struct.pack("<HH", 0, 3) + b"ID0" + struct.pack("<3fH", 1, 1, 1, 0)


def screen_mesh(x0, z0, x1, z1):
    """Bezel around the picture. The picture stops 22 mm short of each edge and sits 12 mm deep."""
    m = Mesh()
    outer = (x0, z0, x1, z1)
    lip = (x0 + .014, z0 + .014, x1 - .014, z1 - .014)
    glass = (x0 + .020, z0 + .020, x1 - .020, z1 - .020)
    m.frame(outer, lip, .125, .125, GREY)
    m.frame(lip, glass, .125, .110, GREY)
    m.frame(glass, glass, .110, .103, DARK)
    m.rect(*glass, .103, DARK)
    return m.encode()


def arrow_mesh(cx, cz):
    """Shown only in the editor: points to the top of the picture."""
    m, blue = Mesh(), (0x2F, 0xA8, 0xE8)
    head = [(cx - .05, .15, cz + .03), (cx + .05, .15, cz + .03), (cx, .15, cz + .10)]
    stem = [(cx - .015, .15, cz - .09), (cx + .015, .15, cz - .09), (cx + .015, .15, cz + .03), (cx - .015, .15, cz + .03)]
    for shape in head, stem:
        m.poly(shape, (0, 1, 0), blue)
        m.poly(shape, (0, -1, 0), blue)
    return m.encode()


def tones_mesh():
    """One-block speaker: a plate with a slotted grille."""
    m = Mesh()
    m.frame((-.125, -.125, .125, .125), (-.090, -.090, .090, .090), .125, .125, GREY)
    m.frame((-.090, -.090, .090, .090), (-.082, -.082, .082, .082), .125, .113, GREY)
    m.rect(-.082, -.082, .082, .082, .113, DARK)
    for k in range(6):
        z = -.0745 + k * .0265
        m.rect(-.076, z, .076, z + .0165, .117, GREY)
    return m.encode()


def pack(part, xml, files):
    """Same layout as the game's component_mod_compiler."""
    b = struct.pack("<I", 1) + part.encode() + b"\0" + xml + b"\0" + struct.pack("<H", len(files))
    for name, data in files:
        b += name.encode() + b"\0" + struct.pack("<I", len(data)) + data
    return struct.pack("<I", len(b)) + b


HEAD = ('<?xml version="1.0" encoding="UTF-8"?><vehicle data_version="3" bodies_id="1"><authors/><bodies>'
        '<body unique_id="1"><components>')
TAIL = '</components></body></bodies><logic_node_links/></vehicle>'
TURN = 'r="1,0,0,0,1,0,0,0,1"'


def build(name, source, mesh, vehicle, sounds=(), arrow=None):
    xml = (SRC / source).read_text("utf-8")
    mesh_name = re.search(r'mesh_data_name="([^"]+)"', xml)[1]
    raw = xml.replace("\n", "\r\n").encode()
    editor = [(re.search(r'mesh_editor_only_name="([^"]+)"', xml)[1], arrow)] if arrow else []
    files = [(mesh_name, mesh)] + editor + [(s, (SRC / s).read_bytes()) for s in sounds]
    # the game finds a part by this id, so it has to change whenever the part does
    part = source[:-4] + "_" + hashlib.md5(raw + b"".join(d for _, d in files)).hexdigest()[:10]
    data = pack("dmr_" + part, raw, files)
    folder = OUT / name
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir(parents=True)
    (folder / (hashlib.md5(data[4:]).hexdigest() + ".bin")).write_bytes(data)
    (OUT / (name + ".xml")).write_text(HEAD + vehicle("dmr_" + part) + TAIL, "utf-8", newline="")
    print(f"{name}: dmr_{part}, {len(data)} bytes")


def screen_vehicle(sides):
    return lambda part: (f'<c d="{part}"><o {TURN} bc="454545" ac="454545" sc="{sides}"><vp y="1"/>'
                         '<logic_slots><slot/><slot/><slot/></logic_slots></o></c>')


# picker names the game offers on a buzzer, in the order the tones are described
TONES = [("warning1", "startup"), ("warning2", "talk_permit_tone"), ("warning3", "menu_1"), ("beep1", "menu_2"),
         ("beep2", "scan_on"), ("seatbelt", "scan_off"), ("airhorn", "busy")]


def tones_vehicle(part):
    """Seven copies, one set to each tone, on a row of blocks."""
    out = ""
    at = lambda x: f' x="{x}"' if x else ""
    for k, (pick, _) in enumerate(TONES):
        out += (f'<c d="{part}"><o {TURN} bc="2D2D2D" ac="2D2D2D" sc="5" decimal_point_pos="3" audio_data="{pick}">'
                f'<vp{at(k * 2)} y="1"/><logic_slots><slot/><slot/><slot/></logic_slots>'
                '<min_value text="-1.0" value="-1"/><max_value text="1.0" value="1"/></o></c>')
    return out + "".join(f'<c><o {TURN} sc="6"><vp{at(x)}/></o></c>' for x in range(13))


def update_example(name, parts):
    """The example radio carries copies of these parts, so point it at the ones just built."""
    path, folder = OUT / (name + ".xml"), OUT / name
    xml = path.read_bytes().decode("utf-8")
    shutil.rmtree(folder, ignore_errors=True)
    folder.mkdir()
    for part in parts:
        new = re.search(r'<c d="(dmr_[^"]+)"', (OUT / (part + ".xml")).read_text("utf-8"))[1]
        xml, n = re.subn(r'd="%s_[0-9a-f]{10}"' % new[:-11], f'd="{new}"', xml)
        assert n, part
        for f in (OUT / part).glob("*.bin"):
            shutil.copy(f, folder)
    path.write_text(xml, "utf-8", newline="")
    print(f"{name}: updated")


if __name__ == "__main__":
    build("DMR Radio Screen", "radio_screen.xml", screen_mesh(-.375, -.125, .125, .125), screen_vehicle(8), arrow=arrow_mesh(-.125, 0))
    build("DMR Console Screen", "console_screen.xml", screen_mesh(-.375, -.125, .375, .375), screen_vehicle(16), arrow=arrow_mesh(0, .125))
    build("DMR Radio Tones", "radio_tones.xml", tones_mesh(), tones_vehicle, [f"dmr_{t}.ogg" for _, t in TONES])
    update_example("DMR Example Radio", ["DMR Radio Screen", "DMR Radio Tones"])
