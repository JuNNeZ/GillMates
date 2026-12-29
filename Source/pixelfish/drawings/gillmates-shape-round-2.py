from pathlib import Path
import runpy

root = Path(__file__).parent
before = runpy.run_path(str(root / "gillmates-shape-review.py"))
renderer = runpy.run_path(str(root / "gillmates-shape-review.py"))
out = before["out"].with_name("formproeve-2")
out.mkdir(exist_ok=True)
ImageDraw = before["ImageDraw"]

def update(item, pose):
    fish = before["modified"](item, pose).copy()
    pen = ImageDraw.Draw(fish)

    if item == 6308:
        # Lower the peak and sweep the tip tailward. Keep the wide fin root.
        pen.rectangle((44, 5, 57, 14), fill=(0, 0, 0, 0))
        pen.polygon([(45,14),(46,12),(46,9),(47,7),(48,7),(50,8),
                     (52,10),(54,11),(56,13),(57,14)],
                    fill="#213345")
        pen.polygon([(46,14),(47,12),(47,9),(48,8),(50,9),(52,11),
                     (54,12),(56,14)], fill="#3f5d62")
        pen.line([(48,9),(50,10),(52,12),(54,13)], fill="#75a0a0")
        pen.line([(48,11),(49,12),(51,14)], fill="#4f7377")
    elif item == 13889:
        # The fork is clearer when the tail shows its broad side.
        cuts = {
            1: {27: 8, 28: 9, 29: 7},
            2: {28: 8},
            4: {27: 11},
        }
        for y, tip in cuts.get(pose, {}).items():
            pen.line((3,y,tip-1,y), fill=(0, 0, 0, 0))
            pen.point((tip,y), fill=(45,70,108,215))
    return fish

if __name__ == "__main__":
    scene = renderer["render"].__globals__
    scene.update({"out": out, "baseline": before["modified"], "modified": update})
    renderer["render"]()

