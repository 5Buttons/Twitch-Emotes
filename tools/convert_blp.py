"""Convert images to BLP2 for the 3.3.5 client. Needs Pillow.

    python tools/convert_blp.py <source folder> <target folder>

Writes lossless 32-bit colour; DXT compression visibly damages 32 px emotes. The
client looks for X.blp before X.tga, so Lua paths can keep their .tga ending.
"""
import os
import struct
import sys

from PIL import Image

HEADER = 20 + 16 * 4 * 2 + 256 * 4


def mipmaps(image):
    """full size down to 1x1; the client requires the whole chain"""
    image = image.convert("RGBA")
    levels = [image]
    soft = image.convert("RGBa")  # premultiplied, so transparent pixels do not bleed
    while image.size != (1, 1):
        image = soft.resize([max(1, n // 2) for n in image.size], Image.Resampling.BOX, reducing_gap=None)
        soft = image
        levels.append(image.convert("RGBA"))
    return levels


def blp(image):
    if any(n & (n - 1) or n < 8 for n in image.size):
        raise ValueError("size must be a power of two, at least 8: %dx%d" % image.size)
    data = [i.tobytes("raw", "BGRA") for i in mipmaps(image)]
    offsets, pos = [], HEADER
    for d in data:
        offsets.append(pos)
        pos += len(d)
    pad = [0] * (16 - len(data))
    # version 1, encoding 3 = raw, 8 bit alpha, format 2 = ARGB8888, has mipmaps
    head = struct.pack("<4sI4B2I", b"BLP2", 1, 3, 8, 2, 1, *image.size)
    head += struct.pack("<32I", *offsets, *pad, *map(len, data), *pad)
    return head.ljust(HEADER, b"\0") + b"".join(data)


def read_blp(path):
    """full-size picture of a file written by blp(); Pillow cannot read this kind"""
    with open(path, "rb") as f:
        data = f.read()
    width, height, start = struct.unpack_from("<3I", data, 12)
    return Image.frombytes("RGBA", (width, height), data[start:start + width * height * 4], "raw", "BGRA")


if __name__ == "__main__":
    source, target = sys.argv[1:3]
    count = 0
    for folder, _, names in os.walk(source):
        for name in names:
            if name.lower().endswith((".tga", ".png")):
                path = os.path.join(folder, name)
                out = os.path.join(target, os.path.relpath(path, source))[:-4] + ".blp"
                os.makedirs(os.path.dirname(out), exist_ok=True)
                with open(out, "wb") as f:
                    f.write(blp(Image.open(path)))
                count += 1
    print(count, "files")
