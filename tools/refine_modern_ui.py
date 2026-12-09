"""Deterministic cleanup of reviewed 0.96.3 UI crops, no RGB resampling.
Only the mask is edited; original pack remains immutable. The two small
RGB strips recover clipped right-hand pixels from approved source 103917.png.
"""
from pathlib import Path
from hashlib import sha256
from collections import deque
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import json, base64, zlib

ROOT = Path("assets/art/ui_modern")
# Original native RGB strip, x=1309:1315 y=201:238, 6x37.
GEAR = "eNo9UktqXEEM9Ez/pf7/3swsbMhBszDkDJlNvIkNwbcKGHwNSz1vDIWQSqVqvYegDN8mVo6E0DbIjUooHdvwdYQ2IdVFduKxdF8n5ErJylnDDiQojcm7FXdvDmNDYvoGqez6PpFAmphZ05jZkarnh1aX9hlbyCW0gfWuGdvD4WB84H2IX84/n3/l1pVxPNtnmKf/H5+PTz+EVLQVjfhx+vv2nnKX2kCppPHzdL3+wRCJcbnYXKHP13/vIWehtE2ZGMLvlxfng1BGh6hjVtTu/SCEBK98VCEqnx5oIaUFgEQvMSiMylhh7dFaASgRWayNtOZoiHTCgXSojJFLJpxbJAqphTZCW3GTWdxzjmsK/EEqKnfGMnNUijRUSgfi5qM0P2SWreVIJY0fLVCXIjP2u0QeYbAbJ+AlI0hA2oFzDHIn8f6NQXkGiW9gkn7IgkQG/RlOfKT7ofOA1Ohs1uU0H0tIlRBzjaWmUsvY2jz37dJPl7ZRcv4CHooqGw=="
# Original native RGB strip, x=1452:1461 y=192:242, 9x50.
GEM = "eNpFlEmLHVUUx+88D1V169b0+r1Ox6UKLlyIE4J2fMYOr6O+KOlEeuGw0Z17wW/gwkXAhS5dCLoOZBNxYb6CX0IEFRH13KpuLX5cqs7/nhmq6cbUT2lYFcZ1PjjsNkd5fdQeXKnboblU22lTWB0CzWpT5wFoQJoO8grsmwTGaQ3E1MW2r7uxhoDTGmLW40HspzisYgtSB1IF9KuZKc6EJoXUhrbzhd63Q+wmn4eQB1se76rGNTkU6YLQDYJxwaXx0cRUjKlzTefa3qaOCSmUtrGy4DjbIbJLGeDaCmN1qGzTwk3bAHmmlVxJkOrG5t5C6uJY7HB6QrQ0pqlBcnkoiUCqW+DR4boh2Lvo61RaSKUSW2dTpX9ee+WHYagoDboKKftUEoEd+OPpp/463d5PcaTEaetiY+qkq0bH+pftM79/uP/7sw9+emJyBGsTlI8qRDj/vP/1b+8c//r4wc+rLmOkpJXWKcC575L/EuPvMfkcM42QkFrqCz6m5AtCfqTyI0wowlKqBRjR+5R8RekDyp9FmGFSzDA6UaT3MHpA2D3KO3BhYFBSKVG8zKcIPcL8LsIWYS1mSRuhDVf6G4y/JexJhCyhppgNTBtmzpR+SPAnGHUYW86thvVYYT3TlirzkJPnMYqEOmjJWmW9dAFUbtw9hkeCHRfOGOO8ckH6KGzgxp9g5AgpSbzTsZK+UCTrW4QUpVAPd477KEPNXRQucuclRoJzpjUxlvnAAcg1QzGmjFGtqbHUOgoFuBINJJgcAS9jmHW84BcX4QMCjXOYHfRSJLOocQnIIaCURGlQywXjuZ0dEeKYEC6wkEQoKg1VcKH4SoRBoowTIanUFygI7vm8piLxC4kpcJxBhFJGhQAvKAYsS0ZmYBWMzNEgEVQCzLkKEKdkKRao8NIFchkHwUnJWwrjixFWvHRRTkPn4MI6YeauF2YVXkov2onLVcJe4Fr5tEH+v9/5c7kA78YrG7WL2kcbaxsqEypfJSA0LVDDDyR1qe0L8BdqxzqPTT+fXaHtpgT0q+de3gIvHF9/8drJS9d3127eOr19fvPs/PTsfLt7a7vbb3e3jm+8ebzbv/rG7Rtvv3uyv/P6/mw6vLowrI+GzdV+czReeWx5afPwH7kfu2HMA6QbgH8B9VVtgg=="

def polygon(size,points):
    mask=Image.new("L",(size[0]*4,size[1]*4))
    ImageDraw.Draw(mask).polygon([(x*4,y*4) for x,y in points],fill=255)
    return mask.resize(size,Image.Resampling.LANCZOS)

def ellipse(size,bounds):
    mask=Image.new("L",(size[0]*4,size[1]*4))
    ImageDraw.Draw(mask).ellipse(tuple(round(x*4) for x in bounds),fill=255)
    return mask.resize(size,Image.Resampling.LANCZOS)

def keep_main(im):
    # Connected foreground, then dilate only the mask 2 px to retain AA.
    a=im.getchannel("A")
    w,h=a.size
    pixels=bytearray(a.point(lambda v: 1 if v>48 else 0).tobytes())
    best=[]
    for start in range(len(pixels)):
        if not pixels[start]:
            continue
        pixels[start]=0
        q=deque([start]); component=[start]
        while q:
            v=q.popleft(); x=v%w; y=v//w
            for n in (v-1 if x>0 else -1,v+1 if x<w-1 else -1,v-w if y>0 else -1,v+w if y<h-1 else -1):
                if n>=0 and pixels[n]:
                    pixels[n]=0; q.append(n); component.append(n)
        if len(component)>len(best):
            best=component
    mask=bytearray(w*h)
    for i in best:
        mask[i]=255
    mask=Image.frombytes("L",a.size,bytes(mask)).filter(ImageFilter.MaxFilter(5))
    return ImageChops.multiply(a,mask)

def extend(im,w,encoded):
    raw=zlib.decompress(base64.b64decode(encoded))
    assert len(raw)==w*im.height*3
    edge=Image.frombytes("RGB",(w,im.height),raw).convert("RGBA")
    out=Image.new("RGBA",(im.width+w,im.height))
    out.paste(im,(0,0));out.paste(edge,(im.width,0))
    return out

def refine(root=ROOT):
    path=root/"manifest.json"
    manifest=json.loads(path.read_text())
    ids=["logo","icon_dossier","icon_book","icon_settings","hud_fire","weapon_shotgun","tab_inactive","concept_minimap","hud_stick","effect_impact","effect_glass","currency_credit","currency_parts","currency_token","hud_health","hud_shield","hud_energy"]
    for key in ids:
        entry=manifest["assets"][key]; p=root/(key+".png")
        assert sha256(p.read_bytes()).hexdigest()==entry["sha256"],key
        im=Image.open(p).convert("RGBA")
        original=im.copy()
        mask=im.getchannel("A")
        if key in ["logo","hud_fire","weapon_shotgun","concept_minimap"]:
            mask=keep_main(im)
        elif key in ["icon_dossier","icon_book","icon_settings","tab_inactive"]:
            # These icons contain intentionally disconnected strokes.
            # Remove only the known adjacent divider, not glyph components.
            m=Image.new("L",im.size,255)
            draw=ImageDraw.Draw(m)
            if key=="icon_dossier":
                draw.rectangle((0,43,im.width-1,im.height-1),fill=0)
            elif key=="icon_book":
                draw.rectangle((0,56,im.width-1,im.height-1),fill=0)
            elif key=="icon_settings":
                draw.rectangle((0,47,im.width-1,im.height-1),fill=0)
            else:
                draw.rectangle((0,0,3,im.height-1),fill=0)
            mask=ImageChops.multiply(mask,m)
        elif key=="hud_stick":
            mask=ImageChops.multiply(mask,ellipse(im.size,(26,12,253,242)))
        elif key=="effect_glass":
            # Remove only the neighboring red splatter, not glass cracks.
            pxa=mask.load(); rgb=im.load()
            for y in range(im.height):
                for x in range(im.width):
                    r,g,b,_=rgb[x,y]
                    if x>=98 and y>=65 and r>g*1.7 and r>b*1.5:
                        pxa[x,y]=0
        elif key=="effect_impact":
            m=Image.new("L",im.size,255);ImageDraw.Draw(m).rectangle((90,65,106,82),fill=0)
            mask=ImageChops.multiply(mask,m)
        elif key=="currency_credit":
            # Entire ticket inside the original crop, excluding panel and labels.
            mask=ImageChops.multiply(mask,polygon(im.size,[(9,25),(27,3),(33,0),(40,4),(44,10),(44,14),(29,33),(22,36),(14,32)]))
        elif key=="currency_parts":
            im=extend(im,6,GEAR)
            # Silver gear is distinct from the dark frame, including the center hole.
            rgb=im.convert("RGB")
            mask=Image.new("L",im.size)
            mask.putdata([max(0,min(255,round((min(r,g,b)-42)*255/55))) for r,g,b in rgb.getdata()])
        elif key=="currency_token":
            im=extend(im,9,GEM)
            mask=polygon(im.size,[(22,24),(27,12),(45,5),(50,5),(57,15),(51,34),(44,41),(28,40),(20,31)])
        elif key in ["hud_health","hud_shield","hud_energy"]:
            # Remove adjoining progress-bar pixels while retaining the icon.
            mask=ImageChops.multiply(mask,ellipse(im.size,(0,0,46,47)))
        im.putalpha(mask)
        if key in ["currency_credit","currency_parts","currency_token"]:
            bb=mask.getbbox()
            assert bb is not None
            im=im.crop(bb)
            padded=Image.new("RGBA",(im.width+4,im.height+4))
            padded.paste(im,(2,2)); im=padded
        assert im.getchannel("A").getbbox() and im.getchannel("A").getextrema()[0]==0,key
        im.save(p,optimize=True)
        entry["original_sha256"]=entry["sha256"]
        entry["original_size"]=entry["size"]
        entry["sha256"]=sha256(p.read_bytes()).hexdigest()
        entry["size"]=list(im.size)
        entry["refinement"]="native RGB; reviewed mask/edge recovery"
    manifest["refinement"]="0.96.4 alpha and crop cleanup, 17 targeted assets"
    path.write_text(json.dumps(manifest,ensure_ascii=False,indent=2))
    print("PASS 0.96.4 cleaned 17 reviewed UI crops without RGB resampling")

if __name__=="__main__":
    refine()
