"""Add new emotes from an upstream TwitchEmotes folder. Needs Pillow.

    python tools/import_upstream.py <upstream TwitchEmotes folder>
    lua tools/check_emotes.lua

Only adds: existing emotes, codes and images stay as they are. Animated emotes
get a still picture, plus the frame strip in Emotes/Animated for the chat animator.
Menu groups (DropdownItems.lua) are edited by hand. Images are stored as .blp; the
Lua paths keep .tga, because the client looks for the .blp first.
"""
import os
import re
import sys

from PIL import Image, ImageChops

from convert_blp import blp, read_blp

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "TwitchEmotes")
LUA = os.path.join(ROOT, "Emotes.lua")
ANIMATED = os.path.join(ROOT, "AnimatedEmotes.lua")
PREFIX = "Interface\\\\AddOns\\\\TwitchEmotes\\\\"
SIZES = {"": "28:28", "LARGE": "64:64"}
# everyday words that would turn normal chat into pictures
RENAME = {"big": ":big:", "cmon": ":cmon:", "lookup": ":lookup:", "lookdown": ":lookdown:"}


def table(text, name):
    body = re.search(r"^\s*%s\s*=\s*\{(.*?)^\s*\}" % name, text, re.S | re.M).group(1)
    body = re.sub(r"^\s*--.*$", "", body, flags=re.M)
    return dict(re.findall(r'\["([^"]+)"\]\s*=\s*("[^"]*"|\{[^}]*\})', body))


def add(text, name, lines):
    m = re.search(r"^\s*%s\s*=\s*\{.*?(?=^\s*\})" % name, text, re.S | re.M)
    return text[:m.end()] + "\t-- Upstream import\n" + "".join(lines) + text[m.end():]


def frames(path, meta):
    img = Image.open(path).convert("RGBA")
    if not meta:
        return [img]
    n, w, h = (int(re.search(r'"%s"\]\s*=\s*(\d+)' % k, meta).group(1))
               for k in ("nFrames", "frameWidth", "frameHeight"))
    return [img.crop((0, i * h, w, (i + 1) * h)) for i in range(n)]


def still(images):
    """first frame, unless it is much emptier than the fullest one (fade-ins)"""
    cover = [sum(i.getchannel("A").histogram()[128:]) for i in images]
    return images[0] if cover[0] >= max(cover) / 2 else images[cover.index(max(cover))]


def add_strip(src, meta, still_path):
    """copy the frame strip and register it for the still picture (path as written in Lua)"""
    frames_, height, fps = (int(float(re.search(r'"%s"\]\s*=\s*([\d.]+)' % k, meta).group(1)))
                            for k in ("nFrames", "imageHeight", "framerate"))
    name = still_path.split("\\\\")[-1]
    dst = os.path.join(ROOT, "Emotes", "Animated", name[:-4] + ".blp")
    if os.path.exists(dst):
        raise SystemExit("two animated emotes share the file name " + name)
    if Image.open(src).size != (32, height) or frames_ * 32 > height:
        raise SystemExit("unexpected strip size: " + src)
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "wb") as f:
        f.write(blp(Image.open(src)))
    with open(ANIMATED, encoding="utf-8") as f:
        text = f.read()
    line = '\t["%s"]={frames=%d,height=%d,fps=%d},\n' % (still_path, frames_, height, fps)
    with open(ANIMATED, "w", encoding="utf-8") as f:
        f.write(text[:text.rindex("}")] + line + text[text.rindex("}"):])


def main(up):
    read = lambda p: open(p, encoding="utf-8", newline="").read()
    theirs, ours = read(os.path.join(up, "Emotes.lua")), read(LUA)
    new_pack, new_codes = table(theirs, "TwitchEmotes_defaultpack"), table(theirs, "TwitchEmotes_emoticons")
    meta = table(theirs, "TwitchEmotes_animation_metadata")
    pack, codes = table(ours, "TwitchEmotes_defaultpack"), table(ours, "TwitchEmotes_emoticons")
    # Windows and macOS ignore case in file names, so compare that way
    files = {os.path.relpath(os.path.join(d, f), ROOT).lower(): os.path.join(d, f)
             for d, _, fs in os.walk(os.path.join(ROOT, "Emotes")) for f in fs}

    pack_lines, code_lines, stats = [], [], {"files": 0, "stills": 0}
    for key, value in sorted(new_pack.items()):
        m = re.match(r"(.*\.tga):?([^,]*),?$", value.strip('"').replace("\\\\", "\\"))
        rel = m and m.group(1).split("TwitchEmotes\\", 1)[1].replace("\\", os.sep)
        src = rel and os.path.join(up, rel)
        if key in pack:
            continue
        if not src or not os.path.isfile(src):
            print("skipped, no image:", key)
            continue
        info = meta.get(m.group(1).replace("\\", "\\\\"))
        blp_rel = rel[:-4] + ".blp"
        dst = files.get(blp_rel.lower())
        image = still(frames(src, info))
        if dst:
            old = read_blp(dst)
            # invisible pixels may carry any colour, so compare on black
            flat = [Image.alpha_composite(Image.new("RGBA", i.size, "black"), i).convert("RGB") for i in (old, image)]
            if old.size != image.size or max(e[1] for e in ImageChops.difference(*flat).getextrema()) > 40:
                print("kept our different image:", key, rel)
        else:
            dst = os.path.join(ROOT, blp_rel)
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, "wb") as f:
                f.write(blp(image))
            stats["stills"] += bool(info)
            files[blp_rel.lower()] = dst
            stats["files"] += 1
        path = os.path.relpath(dst, ROOT)[:-4].replace(os.sep, "\\\\") + ".tga"
        pack[key] = '"%s%s:%s"' % (PREFIX, path, SIZES.get(m.group(2), m.group(2)))
        if info and Image.open(src).size != read_blp(dst).size:
            add_strip(src, info, PREFIX + path)
        pack_lines.append('\t["%s"]=%s,\n' % (key, pack[key]))

    for code, target in sorted(new_codes.items()):
        name = RENAME.get(code, code)
        if name in codes or target.strip('"') not in pack:
            continue
        codes[name] = target
        code_lines.append('\t["%s"]=%s,\n' % (name, target))

    if pack_lines:
        ours = add(ours, "TwitchEmotes_defaultpack", pack_lines)
    if code_lines:
        ours = add(ours, "TwitchEmotes_emoticons", code_lines)
    with open(LUA, "w", encoding="utf-8", newline="") as f:
        f.write(ours)
    print(len(pack_lines), "emotes,", len(code_lines), "codes,", stats)


if __name__ == "__main__":
    main(sys.argv[1])
