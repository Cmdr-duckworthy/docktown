"""CI: find the town by comparing the bottom of the screen with and without it, and check its size
and that it stands on the left end of the real Dock."""
import struct, subprocess, sys


def rows(png):
    bmp = png + ".bmp"
    subprocess.run(["sips", "-s", "format", "bmp", png, "--out", bmp], check=True, stdout=subprocess.DEVNULL)
    data = open(bmp, "rb").read()
    start, = struct.unpack_from("<I", data, 10)
    width, height, _, bits = struct.unpack_from("<iiHH", data, 18)
    step = bits // 8
    stride = (width * step + 3) // 4 * 4
    lines = [data[start + y * stride:][:width * step] for y in range(abs(height))]
    if height < 0:
        lines.reverse()
    return width, step, lines  # bottom row first


width, step, with_town = rows(sys.argv[1])
_, _, without = rows(sys.argv[2])
xs, ys = [], []
for y in range(len(with_town) // 4):
    if with_town[y] == without[y]:
        continue
    for x in range(width):
        if with_town[y][x * step:][:3] != without[y][x * step:][:3]:
            xs.append(x)
            ys.append(y)
assert xs, "the town is not on the screen"
box = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
print(f"::notice::Screen {width}x{len(with_town)}. Town {box[0]}x{box[1]} from the left {min(xs)}, from the bottom {min(ys)}.")
scale = float(sys.argv[4])
assert box[0] == 300 * scale and 10 * scale <= box[1] <= 36 * scale, "the town is the wrong size"
left, top = (int(n) for n in sys.argv[3].split(","))
print(f"::notice::The Dock starts at {left} and its top is {len(with_town) - top} up.")
assert abs(min(xs) - left - 20) <= 3, "the town does not start at the left end of the Dock"
assert 5 <= len(with_town) - top - min(ys) <= 8, "the town does not stand on the Dock"
