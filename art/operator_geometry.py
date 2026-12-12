"""Deterministic, mirrored combat boot topology in metres, local forward -Y."""
import math

# y, centre offset towards medial side, half width, bottom, top.
# Closed rounded cross sections: toe tapers, ball is wide, arch and heel narrow.
UPPER = (
    (-.194,.009,.008,-.098,-.085),
    (-.183,.011,.038,-.110,-.053),
    (-.160,.010,.061,-.112,-.034),
    (-.125,.006,.070,-.112,-.020),
    (-.079,.002,.065,-.112,.001),
    (-.034,0,.054,-.111,.045),
    (.012,0,.052,-.110,.065),
    (.045,0,.048,-.109,.038),
    (.066,0,.025,-.103,-.016),
    (.071,0,.007,-.091,-.079),
)
SOLE = (
    (-.202,.009,.008,-.119,-.108),
    (-.190,.011,.043,-.125,-.096),
    (-.165,.010,.066,-.125,-.096),
    (-.125,.006,.074,-.125,-.096),
    (-.079,.002,.069,-.125,-.096),
    (-.034,0,.055,-.122,-.096),
    (.012,0,.054,-.125,-.096),
    (.049,0,.051,-.125,-.096),
    (.071,0,.027,-.120,-.097),
    (.076,0,.007,-.114,-.106),
)

def boot_geometry(sign, component, segments=32):
    if sign not in (-1,1) or component not in ("upper","sole") or segments<16 or segments%4:
        raise ValueError("invalid boot profile")
    rings=UPPER if component=="upper" else SOLE
    vertices=[]
    for y,medial,width,bottom,top in rings:
        for i in range(segments):
            angle=math.tau*i/segments
            x=math.cos(angle)*width-sign*medial
            z=(bottom+top)/2+math.sin(angle)*(top-bottom)/2
            vertices.append((x,y,z))
    faces=[]
    for j in range(len(rings)-1):
        for i in range(segments):
            k=(i+1)%segments
            faces.append((j*segments+i,(j+1)*segments+i,(j+1)*segments+k,j*segments+k))
    faces.append(tuple(range(segments)))
    faces.append(tuple(reversed(range((len(rings)-1)*segments,len(rings)*segments))))
    return vertices,faces
