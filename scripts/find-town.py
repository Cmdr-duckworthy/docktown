"""CI: find the town by comparing the bottom of the screen with and without it, and check its size."""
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
assert 200 <= box[0] <= 720 and 10 <= box[1] <= 72, "the town is the wrong size"
