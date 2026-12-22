"""Puts the current geometry from the .scad sources into the Bambu Studio projects in prints/.

The projects hold print settings and a plate layout saved by hand, so they are not re-exported: only the meshes that
differ are swapped, each about its own centre, and the part is kept on the bed. Run it from anywhere:

    python tools/update_3mf.py            update prints/*.3mf
    python tools/update_3mf.py --check    change nothing; exit 1 if any project is out of date

It also removes the Bambu account ID that Bambu Studio writes into a saved project.
After an update, open the changed project and re-save it to refresh its thumbnails. Painted supports or colours on a
swapped part are lost.
"""
import argparse
import pathlib
import re
import struct
import subprocess
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OPENSCAD = r"C:\Program Files\OpenSCAD (Nightly)\openscad.com"

# project -> {mesh file inside it: (source, -D definition)}
PROJECTS = {
    "magpie-pen.3mf": {
        f"3D/Objects/object_{n}.model": ("magpie.scad", f'part="{part}"')
        for n, part in [(2, "body"), (3, "ring18"), (4, "cap"), (5, "ring22"), (6, "ring20"), (7, "button"),
                        (8, "head"), (9, "stem")]
    },
    "magpie-bin-upright.3mf": {"3D/Objects/object_1.model": ("magpie-bins.scad", 'bin="upright"')},
    "magpie-bin-lying.3mf": {"3D/Objects/object_1.model": ("magpie-bins.scad", 'bin="lying"')},
}


def centred(triangles):
    """Triangles moved so their bounding box is centred on the origin, and the box's height."""
    points = [p for t in triangles for p in t]
    low = [min(p[i] for p in points) for i in range(3)]
    high = [max(p[i] for p in points) for i in range(3)]
    mid = [(low[i] + high[i]) / 2 for i in range(3)]
    return [tuple(tuple(p[i] - mid[i] for i in range(3)) for p in t) for t in triangles], high[2] - low[2]


def render(source, define, extra):
    with tempfile.TemporaryDirectory() as tmp:
        out = pathlib.Path(tmp) / "part.stl"
        command = [OPENSCAD, "--export-format=binstl", "-D", define]
        for d in extra:
            command += ["-D", d]
        subprocess.run(command + ["-o", str(out), str(ROOT / source)], check=True, capture_output=True)
        data = out.read_bytes()
    count = struct.unpack_from("<I", data, 80)[0]
    return [tuple(struct.unpack_from("<3f", data, 84 + 50 * i + 12 + 12 * k) for k in range(3)) for i in range(count)]


def read_mesh(xml):
    vertices = [tuple(map(float, v)) for v in re.findall(r'<vertex x="([^"]+)" y="([^"]+)" z="([^"]+)"', xml)]
    faces = re.findall(r'<triangle v1="(\d+)" v2="(\d+)" v3="(\d+)"', xml)
    return [tuple(vertices[int(i)] for i in f) for f in faces]


def volume(triangles):
    return sum(a[0] * (b[1] * c[2] - b[2] * c[1]) - a[1] * (b[0] * c[2] - b[2] * c[0])
               + a[2] * (b[0] * c[1] - b[1] * c[0]) for a, b, c in triangles) / 6


def same(a, b, near=0.002):
    """The same surface: as many triangles, the same volume, and each one's vertices within `near` of the other's."""
    if len(a) != len(b) or abs(volume(a) - volume(b)) > 0.05:
        return False

    def covered(points, by):
        cells = {}
        for p in by:
            cells.setdefault(tuple(int(c // near) for c in p), []).append(p)
        steps = [(i, j, k) for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)]
        return all(any(max(abs(p[n] - q[n]) for n in range(3)) <= near
                       for s in steps
                       for q in cells.get(tuple(int(p[n] // near) + s[n] for n in range(3)), ()))
                   for p in points)

    pa, pb = {p for t in a for p in t}, {p for t in b for p in t}
    return covered(pa, pb) and covered(pb, pa)


def write_mesh(xml, triangles):
    index, faces = {}, []
    for t in triangles:
        faces.append([index.setdefault(tuple(round(c, 6) for c in p), len(index)) for p in t])
    properties = set(re.findall(r'<triangle [^>]*?face_property="([^"]*)"', xml))
    tail = f' face_property="{properties.pop()}"' if len(properties) == 1 else ""
    vertex_xml = "".join(f'<vertex x="{x:.9g}" y="{y:.9g}" z="{z:.9g}"/>\n' for x, y, z in index)
    face_xml = "".join(f'<triangle v1="{a}" v2="{b}" v3="{c}"{tail}/>\n' for a, b, c in faces)
    xml = re.sub(r"<vertices>.*</vertices>", lambda _: f"<vertices>\n{vertex_xml}</vertices>", xml, flags=re.S)
    return re.sub(r"<triangles>.*</triangles>", lambda _: f"<triangles>\n{face_xml}</triangles>", xml, flags=re.S)


def raise_by(model_xml, mesh_path, dz):
    """Moves the build item holding mesh_path up by dz, so a part that changed height still sits on the bed."""
    for object_id, body in re.findall(r'<object id="(\d+)"[^>]*>(.*?)</object>', model_xml, re.S):
        if f'p:path="/{mesh_path}"' in body:
            def shift(match):
                values = match.group(2).split()
                values[11] = f"{float(values[11]) + dz:.9g}"
                return match.group(1) + " ".join(values) + '"'
            return re.sub(rf'(<item objectid="{object_id}"[^>]*?transform=")([^"]+)"', shift, model_xml)
    raise SystemExit(f"no object holds {mesh_path}")


def update(project, parts, check, extra, out_dir):
    path = ROOT / "prints" / project
    with zipfile.ZipFile(path) as z:
        files = {name: z.read(name) for name in z.namelist()}
        infos = z.infolist()
    main = files["3D/3dmodel.model"].decode("utf-8")
    changed = []
    for mesh_path, (source, define) in parts.items():
        if mesh_path not in files:
            raise SystemExit(f"{project}: {mesh_path} is missing: was the project rebuilt? Fix PROJECTS.")
        xml = files[mesh_path].decode("utf-8")
        old, old_height = centred(read_mesh(xml))
        new, new_height = centred(render(source, define, extra))
        if same(old, new):
            continue
        changed.append(f"{define} (height {old_height:.2f} -> {new_height:.2f})")
        files[mesh_path] = write_mesh(xml, new).encode("utf-8")
        main = raise_by(main, mesh_path, (new_height - old_height) / 2)
    cleaned = re.sub(r'(<metadata name="DesignerUserId">)[^<]+(</metadata>)', r"\1\2", main)
    had_id = cleaned != main
    files["3D/3dmodel.model"] = cleaned.encode("utf-8")
    print(f"{project}: {'; '.join(changed) or 'geometry current'}{'; account ID present' if had_id else ''}")
    if (changed or had_id) and not check:
        target = pathlib.Path(out_dir) / project if out_dir else path
        with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as z:
            for info in infos:
                z.writestr(info.filename, files[info.filename])
    return bool(changed or had_id)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="change nothing; exit 1 if anything is out of date")
    parser.add_argument("--define", action="append", default=[], help="extra OpenSCAD -D, for testing this script")
    parser.add_argument("--out", help="write updated projects to this folder instead of prints/")
    args = parser.parse_args()
    stale = [update(p, parts, args.check, args.define, args.out) for p, parts in PROJECTS.items()]
    sys.exit(1 if args.check and any(stale) else 0)


if __name__ == "__main__":
    main()
