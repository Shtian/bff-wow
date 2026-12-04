import base64, struct, sys, zlib
from pathlib import Path

repo = Path(sys.argv[1])
template = Path(sys.argv[2])
out = Path(sys.argv[3])


def tga_png(path):
    d = path.read_bytes()
    idlen, w, h, desc = d[0], *struct.unpack("<HH", d[12:16]), d[17]
    px = d[18 + idlen:]
    rows = []
    for y in range(h):
        src = y if desc & 0x20 else h - 1 - y
        line = bytearray([0])
        for x in range(w):
            b, g, r, a = px[(src * w + x) * 4:(src * w + x) * 4 + 4]
            line += bytes([r, g, b, a])
        rows.append(bytes(line))
    def chunk(t, data):
        c = struct.pack(">I", len(data)) + t + data
        return c + struct.pack(">I", zlib.crc32(t + data) & 0xffffffff)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b"")
    return "data:image/png;base64," + base64.b64encode(png).decode()


art = (repo / "scripts/camp-art.mjs").read_text().splitlines()
def lines(a, b):
    return "\n".join(art[a - 1:b])

grids = "\n".join([
    lines(23, 28), lines(33, 33), lines(40, 43), lines(59, 65), lines(150, 166), lines(174, 297),
])
backdrops = {
    "night": "CampBackdrop.tga", "day": "CampBackdropDay.tga",
    "winterNight": "CampBackdropWinter.tga", "winterDay": "CampBackdropDayWinter.tga",
}
data = ",\n".join(f'  {k}: "{tga_png(repo / "Media" / v)}"' for k, v in backdrops.items())
html = template.read_text().replace("/*GRIDS*/", grids).replace("/*BACKDROPS*/", data)
out.write_text(html)
print(out, len(html))
