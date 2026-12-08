"""Diagnostic split of operator artwork; not certified production sprites."""
from pathlib import Path
import hashlib,json,sys
from PIL import Image, ImageDraw

PIXEL_SHA256='9ba03c7da402c0807c927265326c3586847ca667d009bed061b9162fa43772a9'
CELL=128
# Manual waist estimates from the eight representative views, relative to
# occupied bounds. These are review anchors, not anatomical segmentation.
WAIST=(0.55,0.55,0.53,0.54,0.52,0.53,0.54,0.56)

def split(sprite,row):
    b=sprite.getchannel('A').getbbox()
    y=round(b[1]+(b[3]-b[1])*WAIST[row])
    section=sprite.getchannel('A').crop((0,max(0,y-2),CELL,min(CELL,y+3))).getbbox()
    if section is None:
        raise ValueError('Missing waist anchor')
    x=(section[0]+section[2])//2
    # Align both halves to the same joint, not their own bounding boxes.
    full=Image.new('RGBA',(CELL,CELL))
    full.paste(sprite,(CELL//2-x,CELL//2-y))
    if full.getchannel('A').histogram()[0]!=sprite.getchannel('A').histogram()[0]:
        raise ValueError('Anchor alignment clipped opaque pixels')
    full=Image.alpha_composite(Image.new("RGBA",full.size),full)
    # Canonicalize invisible RGB; only rendered pixels matter.
    full.paste((0,0,0,0),mask=full.getchannel("A").point(lambda v: 255 if v==0 else 0))
    upper=full.copy(); upper.paste((0,0,0,0),(0,CELL//2,CELL,CELL))
    lower=full.copy(); lower.paste((0,0,0,0),(0,0,CELL,CELL//2))
    assert Image.alpha_composite(lower,upper).tobytes()==full.tobytes()
    return upper,lower,[x,y]

def main(atlas_path,out):
    atlas=Image.open(atlas_path).convert('RGBA')
    if atlas.size!=(2816,1024) or hashlib.sha256(atlas.tobytes()).hexdigest()!=PIXEL_SHA256:
        raise ValueError('Unapproved operator preview')
    out.mkdir(parents=True,exist_ok=True)
    lower_atlas=Image.new('RGBA',(9*CELL,8*CELL)); upper_atlas=Image.new('RGBA',(5*CELL,8*CELL))
    anchors={}; upper=[]; lower=[]
    for row in range(8):
        for col in list(range(9))+[9,10,14,15,16]:
            sprite=atlas.crop((col*CELL,row*CELL,(col+1)*CELL,(row+1)*CELL))
            top,bottom,anchor=split(sprite,row)
            anchors[f'{row},{col}']=anchor
            if col<9:
                lower_atlas.paste(bottom,(col*CELL,row*CELL))
                if col==4: lower.append(bottom)
            else:
                slot=[9,10,14,15,16].index(col)
                upper_atlas.paste(top,(slot*CELL,row*CELL))
                if col==9: upper.append(top)
    lower_atlas.save(out/'lower_review.png');upper_atlas.save(out/'upper_review.png')
    board=Image.new('RGB',(8*CELL+64,8*CELL+42),(36,45,48));draw=ImageDraw.Draw(board)
    dirs=['N','NE','E','SE','S','SW','W','NW']
    draw.text((5,5),'PROTOTIPO - NAO USAR EM GAMEPLAY',fill='white')
    for j in range(8):
        draw.text((64+j*CELL+50,25),'Mira '+dirs[j],fill='white')
        draw.text((4,42+j*CELL+56),'Mov '+dirs[j],fill='white')
    for i in range(8):
        for j in range(8):
            sprite=Image.alpha_composite(lower[i],upper[j])
            x=64+j*CELL;y=42+i*CELL
            board.paste(sprite,(x,y),sprite)
            draw.line((x,y+64,x+8,y+64),fill=(100,140,140))
    board.save(out/'combinacoes_mira_movimento.png')
    report={'status':'experimental; not approved for production','lower_poses':72,'upper_poses':40,'combinations_previewed':64,'anchor_origin':[64,64],'source_pixel_sha256':PIXEL_SHA256,'anchors':anchors,'limitations':['rifle fused to upper body','approximate waist cut; arms and weapon may cross seam','direction discrepancies in original art','no certified independent firing/weapon layers']}
    (out/'layer_report.json').write_text(json.dumps(report,indent=2)+'\n')
    print('PASS diagnostic split: 112 source poses, 64 combinations; same-pose recomposition exact; art not certified')
if __name__=='__main__':
    main(Path(sys.argv[1]),Path(sys.argv[2]))
