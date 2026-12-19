# Generates the Tux Run shared palette: 256x256 PNG, 16x16 grid of 16 px swatches.
import json, sys
from PIL import Image
out_png, out_json = sys.argv[1], sys.argv[2]
core = [
 ("ink","#1E2230"),("snow","#F7F3EA"),("beak","#FFB02E"),("hazard_red","#FF4B4B"),
 ("hazard_magenta","#FF4FA3"),("pickup_cyan","#3EC6FF"),("mint","#4FE3C1"),("terminal_green","#7CFF8A"),
 ("track_neutral","#B9C2D6"),("package_orange","#FF8A3D"),("eye_white","#FFFFFF"),("eye_pupil","#0E1018"),
 ("blush_pink","#FF9FB8"),("gold","#FFD45E"),("wood","#C98B5A"),("steel","#7C879E"),
]
zones = [  # sky top, sky horizon, accent, ground tint
 ("ice_shelf",["#CDEBFF","#F6FBFF","#4FE3C1","#E4F1FA"]),
 ("server_farm",["#1B2340","#2E3A66","#3EC6FF","#3A4466"]),
 ("terminal_city",["#10161F","#24304A","#7CFF8A","#2C3445"]),
 ("package_docks",["#FFD9B0","#FFF1DE","#FF8A3D","#E8CFAE"]),
 ("kernel_core",["#3A1636","#7A2E4E","#FF4FA3","#5A2A48"]),
]
def hx(h): return tuple(int(h[i:i+2],16) for i in (1,3,5))
def mix(a,b,t): return tuple(round(a[i]+(b[i]-a[i])*t) for i in range(3))
grid = [[None]*16 for _ in range(16)]
names = {}
for c,(n,h) in enumerate(core):
    grid[0][c]=hx(h); names[n]=[c,0]
# rows 1-3: shade, mid-light and light tints of each core colour (for baked toon steps / AO)
for c,(n,h) in enumerate(core):
    base=hx(h)
    grid[1][c]=mix(base,(0,0,0),0.35)
    grid[2][c]=mix(base,(255,255,255),0.35)
    grid[3][c]=mix(base,(255,255,255),0.65)
# rows 4-8: one row per zone, 4 key colours then a ramp from accent to ground tint
for r,(z,cols) in enumerate(zones, start=4):
    for c,h in enumerate(cols): grid[r][c]=hx(h)
    a,g=hx(cols[2]),hx(cols[3])
    for c in range(4,16): grid[r][c]=mix(g,a,(c-4)/11)
    names[z]={"sky_top":[0,r],"sky_horizon":[1,r],"accent":[2,r],"ground":[3,r]}
# row 9: neutral grey ramp from ink to snow
for c in range(16): grid[9][c]=mix(hx("#1E2230"),hx("#F7F3EA"),c/15)
# row 10: Ice Shelf scenery colours (water, ice, pines, huts, lanterns)
ice_extras = [
 ("sky_deep","#6FBDF2"),("water","#3FB0DE"),("water_deep","#2A7FC0"),("ice","#A9E4F7"),
 ("ice_shade","#76C2E6"),("pine","#3A9E78"),("pine_dark","#24735A"),("snow_shadow","#CADDF0"),
 ("lantern","#FFC86B"),("hut_red","#E85D5F"),("rock","#8B94B3"),("ice_glow","#A6F3FF"),
 ("cloud","#FFFFFF"),("deck","#DDEBF8"),("plank","#E3A878"),("scarf","#FF6F91"),
]
for c,(n,h) in enumerate(ice_extras):
    grid[10][c]=hx(h); names[n]=[c,10]
img=Image.new("RGB",(256,256),hx("#FF00FF"))  # magenta = unused, easy to spot
for r in range(16):
    for c in range(16):
        if grid[r][c]:
            for y in range(16):
                for x in range(16): img.putpixel((c*16+x,r*16+y),grid[r][c])
img.save(out_png)
json.dump({"swatch_px":16,"grid":16,"uv_of":"(col+0.5)/16,(row+0.5)/16","swatches":names},open(out_json,"w"),indent=2)
