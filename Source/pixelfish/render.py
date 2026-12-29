"""Draws one state of every fish with the approved drawing scripts. Used by build.py."""
import pickle, runpy, sys
from pathlib import Path

def main(stage, target):
    mud = runpy.run_path(str(Path(stage) / "work/gillmates-mudskippers.py"))
    gallery = mud["gallery"]
    fish = {}
    for item in gallery["entries"]:
        if item in gallery["weights"]:
            continue
        if item in mud["bucket"]:
            fish[item] = [mud["draft"](item, p) for p in (0, 1, 0, 4)]
        else:
            fish[item] = [gallery["preview"](item, p) for p in (1, 2, 3, 4)]
    zoom = {}
    for item in gallery["weights"]:
        parent = gallery["parent_for"](item)
        if item in mud["bucket"]:
            zoom[item] = (parent, {6292: 1.16, 6294: 1.30, 6295: 1.45}[item])
        else:
            box = gallery["adult_window"](parent)
            zoom[item] = (parent, gallery["trophy_size"](item, parent)[0] / (box[2] - box[0]))
    data = {i: [(p.size, p.convert("RGBA").tobytes()) for p in poses] for i, poses in fish.items()}
    before = {i: [(p.size, p.convert("RGBA").tobytes()) for p in (gallery["atlas"](i, n) for n in (1, 2, 3, 4))] for i in fish}
    Path(target).write_bytes(pickle.dumps((data, zoom, before)))

if __name__ == "__main__":
    main(*sys.argv[1:])
