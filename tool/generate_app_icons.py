from pathlib import Path
import json, struct, zlib

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
W = H = 64
T = (20, 43, 36, 255)
P = [T] * (W * H)

def put(x,y,c):
    if 0 <= x < W and 0 <= y < H: P[y*W+x] = c

def rect(x1,y1,x2,y2,c):
    for y in range(y1,y2+1):
        for x in range(x1,x2+1): put(x,y,c)

def roundrect(x1,y1,x2,y2,r,c):
    for y in range(y1,y2+1):
        for x in range(x1,x2+1):
            cx = x1+r if x < x1+r else x2-r if x > x2-r else x
            cy = y1+r if y < y1+r else y2-r if y > y2-r else y
            if (x-cx)**2+(y-cy)**2 <= r*r: put(x,y,c)

def ellipse(x1,y1,x2,y2,c):
    rx=(x2-x1)/2; ry=(y2-y1)/2; cx=(x1+x2)/2; cy=(y1+y2)/2
    for y in range(y1,y2+1):
        for x in range(x1,x2+1):
            if ((x-cx)/rx)**2+((y-cy)/ry)**2 <= 1: put(x,y,c)

def poly(points,c):
    x0=min(x for x,y in points); x1=max(x for x,y in points)
    y0=min(y for x,y in points); y1=max(y for x,y in points)
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            inside=False
            for i,(ax,ay) in enumerate(points):
                bx,by=points[(i+1)%len(points)]
                if (ay>y)!=(by>y) and x < (bx-ax)*(y-ay)/(by-ay+1e-9)+ax: inside=not inside
            if inside: put(x,y,c)

def line(x1,y1,x2,y2,c):
    dx=abs(x2-x1); sx=1 if x1<x2 else -1; dy=-abs(y2-y1); sy=1 if y1<y2 else -1; err=dx+dy
    while True:
        put(x1,y1,c)
        if x1==x2 and y1==y2: break
        e=2*err
        if e>=dy: err+=dy; x1+=sx
        if e<=dx: err+=dx; y1+=sy

# Deep forest tile, inset gilded frame, and small pine silhouettes.
roundrect(1,1,62,62,11,(10,25,24,255))
roundrect(3,3,60,60,9,(41,79,62,255))
roundrect(5,5,58,58,7,(207,174,104,255))
roundrect(7,7,56,56,5,(24,48,41,255))
# Distant trees peek around the Sudoku tablet.
for x,y,s in [(9,14,7),(53,13,8),(9,48,9),(54,47,9)]:
    poly([(x,y-s),(x-s//2,y+1),(x-s//4,y+1),(x-s//2,y+s//2),(x+s//2,y+s//2),(x+s//4,y+1),(x+s//2,y+1)],(46,111,75,255))
    rect(x-1,y+s//2,x+1,y+s//2+4,(111,78,49,255))
# Floating parchment board with chunky pixel border.
roundrect(11,10,53,54,4,(16,30,27,255))
roundrect(12,9,52,52,3,(226,202,146,255))
roundrect(14,11,50,50,2,(247,233,194,255))
# 3 x 3 Sudoku squares, warm alternating parchment cells.
for row in range(3):
  for col in range(3):
    x=16+col*10; y=13+row*10
    rect(x,y,x+8,y+8,(239,221,174,255) if (row+col)%2 else (250,239,208,255))
# Grid strokes and emphasis at 3x3 boundaries.
for k in range(4):
    xx=15+k*10; yy=12+k*10
    rect(xx,12,xx+(2 if k in (0,3) else 1),48,(92,78,53,255))
    rect(15,yy,49,yy+(2 if k in (0,3) else 1),(92,78,53,255))
# Hand-set pixel digits in the cells.
ink=(65,79,58,255)
# 1 in top left, 5 top right, 3 bottom left, 9 bottom right; 3x5 pixel glyphs.
def digit(x,y,n):
  shapes={1:['010','110','010','010','111'],3:['110','001','011','001','110'],5:['111','100','110','001','110'],9:['110','101','111','001','110']}
  for dy,row in enumerate(shapes[n]):
    for dx,b in enumerate(row):
      if b=='1': rect(x+dx*2,y+dy*2,x+dx*2+1,y+dy*2+1,ink)
digit(17,14,1); digit(37,14,5); digit(17,34,3); digit(37,34,9)
# A tiny forest hero sits in the highlighted center cell.
rect(25,22,32,31,(35,95,67,255))
rect(27,23,30,24,(226,176,121,255))
rect(26,24,31,28,(226,176,121,255))
rect(27,25,28,25,(50,54,43,255)); rect(30,25,31,25,(50,54,43,255))
poly([(26,23),(28,21),(31,22),(32,25),(30,25),(29,24),(27,25)],(66,145,89,255))
rect(27,29,30,30,(224,225,206,255))
rect(27,31,30,31,(121,76,47,255))
# Wizard's violet pointed hat floating above the board, as a magical accent.
poly([(26,10),(31,4),(35,10),(40,12),(23,12)],(78,72,143,255))
rect(23,12,40,14,(119,111,183,255))
poly([(29,8),(31,6),(33,8),(31,10)],(255,225,137,255))
# Sparkles.
for x,y in [(8,23),(55,24),(8,39),(55,37),(31,56)]:
    rect(x,y-2,x,y+2,(231,201,121,255)); rect(x-2,y,x+2,y,(231,201,121,255))

# PNG helpers: preserve hard pixel edges by using nearest-neighbor scaling.
def png_rgba(w,h,pixels):
  raw=bytearray()
  for y in range(h):
    raw.append(0)
    for x in range(w): raw.extend(pixels[y*w+x])
  def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
  return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(bytes(raw),9))+chunk(b'IEND',b'')

def scaled(size):
  if size >= W and size % W == 0:
    factor=size//W
    rows=[]
    for y in range(H):
      row=b''.join(bytes(P[y*W+x])*factor for x in range(W))
      rows.extend([row]*factor)
    raw=b''.join(b'\0'+row for row in rows)
    def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
  if size >= W:
    raw=bytearray()
    for y in range(size):
      raw.append(0)
      sy=y*H//size
      for x in range(size): raw.extend(P[sy*W+x*W//size])
    def chunk(t,d): return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
    return b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',size,size,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(bytes(raw),9))+chunk(b'IEND',b'')
  return [P[(y*H//size)*W+(x*W//size)] for y in range(size) for x in range(size)]
def save(path,size):
  Path(path).parent.mkdir(parents=True,exist_ok=True)
  image=scaled(size)
  Path(path).write_bytes(image if isinstance(image,bytes) else png_rgba(size,size,image))

with Image.open(ROOT / 'assets/images/app_icon.png') as source:
  mobile_icon = source.convert('RGB')

def save_mobile_icon(path, size):
  mobile_icon.resize((size, size), Image.Resampling.LANCZOS).save(path, optimize=True)

# Android launcher densities.
for density,size in [('mipmap-mdpi',48),('mipmap-hdpi',72),('mipmap-xhdpi',96),('mipmap-xxhdpi',144),('mipmap-xxxhdpi',192)]:
  save_mobile_icon(ROOT/f'android/app/src/main/res/{density}/ic_launcher.png',size)
# Web and browser icons.
for name,size in [('Icon-192.png',192),('Icon-512.png',512),('Icon-maskable-192.png',192),('Icon-maskable-512.png',512)]: save(ROOT/f'web/icons/{name}',size)
save(ROOT/'web/favicon.png',64)
# iOS icon catalog uses all entries declared in Contents.json.
ios=ROOT/'ios/Runner/Assets.xcassets/AppIcon.appiconset'
content=json.loads((ios/'Contents.json').read_text())
for entry in content['images']:
  name=entry.get('filename')
  if not name: continue
  # iOS marketing asset and scale-qualified dimensions.
  points=float(entry['size'].split('x')[0])
  scale=int(entry.get('scale','1x').removesuffix('x'))
  save_mobile_icon(ios/name,round(points*scale))
# macOS icon set.
mac=ROOT/'macos/Runner/Assets.xcassets/AppIcon.appiconset'
for size in [16,32,64,128,256,512,1024]: save(mac/f'app_icon_{size}.png',size)
# Windows ICO with embedded PNG frames for modern Windows shells.
frames=[]
for size in [16,24,32,48,64,128,256]:
  image=scaled(size)
  frames.append(image if isinstance(image,bytes) else png_rgba(size,size,image))
header=struct.pack('<HHH',0,1,len(frames)); entries=bytearray(); offset=6+16*len(frames)
for size,data in zip([16,24,32,48,64,128,256],frames):
  entries.extend(struct.pack('<BBBBHHII',0 if size==256 else size,0 if size==256 else size,0,0,1,32,len(data),offset)); offset+=len(data)
(ROOT/'windows/runner/resources/app_icon.ico').write_bytes(header+entries+b''.join(frames))
print('Generated Sudoku Hero icon assets for Android, iOS, macOS, Windows and Web.')
