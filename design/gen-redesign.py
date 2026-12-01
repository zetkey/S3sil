#!/usr/bin/env python3
"""Generate S3Sil UI redesign FigCraft script (one frame per screen).
Run: python3 gen-redesign.py > s3sil-redesign.json
Then: figcraft-cli run s3sil-redesign.json --out s3sil-redesign.figcraft
"""
import json

S = []
def step(cmd, params, alias=None):
    obj = {"command": cmd, "params": params}
    if alias:
        obj["as"] = alias
    S.append(obj)
    return {"$ref": alias} if alias else None

# ---------------------------------------------------------------- palette (light)
WINDOW   = "#F5F5F7"
SIDEBAR  = "#EEEFF1"
BAR      = "#F7F7F9"
BORDER   = "#E4E4E8"
T1       = "#1D1D1F"
T2       = "#6E6E73"
T3       = "#A1A1A6"
SURFACE  = "#FFFFFF"
ACCENT   = "#0A84FF"

ACCENTS = [
    ("system","System","#0A84FF"),("blue","Blue","#0A84FF"),("indigo","Indigo","#5E5CE6"),
    ("purple","Purple","#BF5AF2"),("pink","Pink","#FF375F"),("red","Red","#FF3B30"),
    ("orange","Orange","#FF9500"),("yellow","Yellow","#FFCC00"),("green","Green","#34C759"),
    ("mint","Mint","#00C7BE"),("teal","Teal","#30B0C7"),("cyan","Cyan","#32ADE6"),
    ("gray","Graphite","#8E8E93"),
]
PROVIDERS = [
    ("AWS S3","cloud.fill","#FF9500"),("Cloudflare R2","cloud.bolt.fill","#5E5CE6"),
    ("Hitachi HCP","building.2.fill","#FF3B30"),("MinIO","externaldrive.connected.to.line.below","#FF375F"),
]

def rect(parent, name, x, y, w, h, fill=None, radius=0, stroke=None, sw=1,
         smooth=None, opacity=None):
    props = {}
    if fill is not None: props["fill"] = fill
    if stroke is not None:
        props["stroke"] = stroke; props["strokeWeight"] = sw; props["strokeAlign"] = "inside"
    if radius: props["cornerRadius"] = radius
    if smooth is not None: props["cornerSmoothing"] = smooth
    if opacity is not None: props["opacity"] = opacity
    step("node.create", {"type": "rectangle", "parent": parent, "name": name,
          "x": x, "y": y, "width": w, "height": h, "props": props})

def text(parent, name, x, y, txt, size, color=T1, weight="Regular", w=None,
         align="left", opacity=None, spacing=None):
    props = {"fontSize": size, "fill": color}
    if weight != "Regular": props["fontStyle"] = weight
    if align != "left": props["textAlign"] = align
    if opacity is not None: props["opacity"] = opacity
    if spacing is not None: props["letterSpacing"] = spacing
    p = {"type": "text", "parent": parent, "name": name, "x": x, "y": y,
         "text": txt, "props": props}
    if w is not None: p["width"] = w
    step("node.create", p)

def icon(parent, name, x, y, size, symbol, color):
    """Approximate the SF Symbol with a text glyph placeholder (dot/tag)."""
    rect(parent, name+"_chip", x, y, size, size, fill=color, radius=size*0.26, smooth=0.9)

def sidebar(frame, y0=0, selected=0):
    rect(frame, "sidebar", 0, y0, 260, 820-y0, fill=SIDEBAR)
    rect(frame, "sidebar_edge", 260, y0, 1, 820-y0, fill=BORDER)
    text(frame, "nav_title", 18, 18, "S3Sil", 20, T1, "Bold")
    # CONNECTIONS section
    text(frame, "sec_conn", 18, 60, "CONNECTIONS", 11, T3, "Semibold", spacing=0.8)
    y = 84
    for i,(name,kind,color) in enumerate(PROVIDERS):
        if selected is not None and i == selected:
            rect(frame, f"row_sel_{i}", 8, y-2, 244, 34, fill="#D8D8DC", radius=8, smooth=0.8)
        icon(frame, f"ic_{i}", 20, y+6, 20, "", color)
        text(frame, f"nm_{i}", 50, y+3, name, 14, T1, "Medium")
        text(frame, f"sub_{i}", 50, y+21, kind, 11, T2)
        y += 42
    # BUCKETS section
    text(frame, "sec_bkt", 18, y+2, "BUCKETS", 11, T3, "Semibold", spacing=0.8)
    y += 26
    for i,b in enumerate(["backup-assets","media-archive","website-cdn"]):
        icon(frame, f"bic_{i}", 20, y+5, 16, "", ACCENT)
        text(frame, f"bkt_{i}", 44, y+3, b, 13, T1)
        y += 30
    # Add connection button
    rect(frame, "add_btn", 10, 820-54, 240, 36, fill="#FFFFFF", radius=8, stroke=BORDER)
    text(frame, "add_lbl", 0, 820-44, "+  Add Connection", 13, ACCENT, "Medium", w=240, align="center")

def metadata_pill(frame, name, x, y, label):
    text(frame, name, x+10, y+6, label, 11, T2, w=150)
    # pill border
    rect(frame, name+"_bg", x, y, 150, 28, fill="#FFFFFF", radius=14, stroke=BORDER, opacity=0.7)

def bucket_card(frame, name, x, y, title, created, tint):
    rect(frame, name, x, y, 288, 112, fill=SURFACE, radius=12, smooth=0.9,
         stroke=BORDER, sw=1)
    rect(frame, name+"_bar", x, y, 288, 4, fill=tint, radius=2, smooth=0.9)
    icon(frame, name+"_ic", x+16, y+18, 26, "", tint)
    text(frame, name+"_t", x+16, y+58, title, 17, T1, "Semibold", w=256)
    text(frame, name+"_c", x+16, y+82, created, 12, T2)

def build():
    # ============ FRAME 1: Bucket Overview ============
    step("frame.create", {"preset": None, "width": 1240, "height": 820, "x": 0, "y": 0,
          "name": "01 Bucket Overview", "props": {"fill": WINDOW}}, alias="f1")
    f1 = {"$ref": "f1"}
    sidebar(f1, selected=0)
    # main
    ox = 284  # content origin x
    # header: provider badge + title
    icon(f1, "hdr_ic", ox, 28, 46, "", PROVIDERS[0][2])
    text(f1, "hdr_t", ox+62, 26, "Personal S3", 34, T1, "Bold")
    text(f1, "hdr_s", ox+62, 72, "AWS S3", 13, T2)
    # metadata pills
    pillx = ox
    for i,(label) in enumerate(["s3.us-east-1.amazonaws.com","us-east-1","Virtual-hosted","ACLs editable"]):
        metadata_pill(f1, f"pill{i}", pillx, 120, label); pillx += 158
    # grid of bucket cards
    gx, gy = ox, 170
    buckets = [
        ("website-cdn","Created 12 Mar 2026","#FF9500"),
        ("media-archive","Created 2 Feb 2026","#5E5CE6"),
        ("backup-assets","Created 9 Jan 2026","#34C759"),
        ("analytics-raw","Created 28 Nov 2025","#30B0C7"),
    ]
    for i,(t_,c_) in enumerate([(b[0],b[1]) for b in buckets]):
        col,row = i%3, i//3
        bucket_card(f1, f"card{i}", gx+col*300, gy+row*128, t_, c_, buckets[i][2])

    # ============ FRAME 2: Object Browser ============
    step("frame.create", {"width": 1240, "height": 820, "x": 1300, "y": 0,
          "name": "02 Object Browser", "props": {"fill": WINDOW}}, alias="f2")
    f2 = {"$ref": "f2"}
    sidebar(f2, selected=0)
    ox = 284
    # header with breadcrumbs
    icon(f2, "b_ic", ox, 24, 18, "", PROVIDERS[0][2])
    text(f2, "b_name", ox+26, 20, "website-cdn", 18, T1, "Semibold")
    text(f2, "b_crumb", ox, 50, "website-cdn  /  assets  /  images", 12, T2)
    rect(f2, "b_hdrbar", ox, 74, 1240-ox-16, 1, fill=BORDER)
    # toolbar hint
    text(f2, "b_tool", ox, 84, "Upload   Download   New Folder   Delete   Refresh", 12, T3)
    # table header
    ty = 108
    rect(f2, "colhdr", ox, ty, 1240-ox-16, 26, fill="#EAEAEE")
    text(f2, "ch_name", ox+12, ty+6, "Name", 11, T3, "Semibold", spacing=0.6)
    text(f2, "ch_size", 760, ty+6, "Size", 11, T3, "Semibold", spacing=0.6)
    text(f2, "ch_mod", 880, ty+6, "Modified", 11, T3, "Semibold", spacing=0.6)
    text(f2, "ch_cls", 1040, ty+6, "Storage Class", 11, T3, "Semibold", spacing=0.6)
    rows = [
        ("folder.fill", "images/", "—", "—", "—", "#0A84FF", True),
        ("folder.fill", "assets/", "—", "—", "—", "#0A84FF", False),
        ("doc.text", "logo.svg", "42 KB", "2 Feb 2026", "STANDARD", "#8E8E93", False),
        ("doc.text", "hero.jpg", "1.4 MB", "1 Feb 2026", "STANDARD", "#8E8E93", False),
        ("doc.text", "index.html", "18 KB", "31 Jan 2026", "STANDARD", "#8E8E93", False),
    ]
    yy = ty+26
    for i,(sy,name,size,mod,cls,tint,sel) in enumerate(rows):
        if sel:
            rect(f2, f"r{i}_sel", ox, yy, 1240-ox-16, 28, fill="#DCE9FB")
        icon(f2, f"r{i}_ic", ox+10, yy+6, 16, "", tint)
        text(f2, f"r{i}_n", ox+34, yy+5, name, 13, T1, w=360)
        text(f2, f"r{i}_s", 760, yy+5, size, 13, T2)
        text(f2, f"r{i}_m", 880, yy+5, mod, 13, T2)
        text(f2, f"r{i}_c", 1040, yy+5, cls, 13, T2)
        yy += 28
        rect(f2, f"r{i}_line", ox, yy, 1240-ox-16, 1, fill="#EEEEF0")
    # status bar
    rect(f2, "status", 260, 820-26, 980, 26, fill=BAR)
    rect(f2, "status_top", 260, 820-26, 980, 1, fill=BORDER)
    text(f2, "st_count", 280, 820-20, "5 items  ·  3 folders  ·  2 objects", 11, T2)
    text(f2, "st_path", 620, 820-20, "/assets/images", 11, T3)
    # inspector
    ix = 1240-300
    rect(f2, "insp", ix, 74, 300, 820-74-26, fill="#FBFBFC")
    rect(f2, "insp_edge", ix, 74, 1, 820-74-26, fill=BORDER)
    text(f2, "insp_t", ix+18, 92, "hero.jpg", 14, T1, "Semibold", w=264)
    text(f2, "insp_s", ix+18, 110, "1.4 MB", 12, T2)
    for i,(lbl,val) in enumerate([("Key","images/hero.jpg"),("Size","1.4 MB (1449822 bytes)"),
                                   ("Modified","1 Feb 2026, 09:14"),("ETag","d41d8…7ec76e"),
                                   ("Storage Class","STANDARD"),("Bucket","website-cdn")]):
        text(f2, f"in_l{i}", ix+18, 140+i*30, lbl, 10, T3, "Semibold", spacing=0.5)
        text(f2, f"in_v{i}", ix+18, 140+i*30+13, val, 11, T1, w=264)

    # ============ FRAME 3: Appearance Settings ============
    step("frame.create", {"width": 620, "height": 560, "x": 2600, "y": 0,
          "name": "03 Appearance Settings", "props": {"fill": WINDOW}}, alias="f3")
    f3 = {"$ref": "f3"}
    text(f3, "set_t", 24, 20, "Appearance", 18, T1, "Bold")
    text(f3, "set_s", 24, 44, "Choose the accent color used across S3Sil.", 12, T2)
    # accent grid: 13 swatches
    gx, gy = 24, 72
    for i,(key,label,color) in enumerate(ACCENTS):
        col,row = i%7, i//7
        x, y = gx+col*64, gy+row*72
        rect(f3, f"sw{i}_ring", x, y, 44, 44, fill=SURFACE, radius=22,
             stroke=(ACCENT if color==ACCENT else BORDER), sw=2 if color==ACCENT else 1)
        rect(f3, f"sw{i}", x+7, y+7, 30, 30, fill=color, radius=15)
        text(f3, f"sw{i}_l", x+22, y+48, label, 11, T2, w=44, align="center")
    # colorful toggle
    ty = gy + 152
    rect(f3, "tgl_bg", 24, ty, 560, 1, fill=BORDER)
    text(f3, "tgl_t", 24, ty+16, "Colorful providers", 13, T1, "Semibold")
    text(f3, "tgl_d", 24, ty+34, "Give each provider its own accent color in the sidebar and bucket cards.", 11, T2, w=380)
    rect(f3, "tgl_track", 540, ty+10, 40, 24, fill=ACCENT, radius=12)
    rect(f3, "tgl_knob", 556, ty+12, 20, 20, fill="#FFFFFF", radius=10)

build()
print(json.dumps(S, indent=1))