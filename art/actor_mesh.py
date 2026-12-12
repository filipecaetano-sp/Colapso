"""Original tapered humanoid surface construction, without imported body geometry."""
import bpy, math
from mathutils import Vector

def shell(name,position,radii,profile,material,parent,segments=96):
    vertices=[]
    for z,xr,yr in profile:
        for i in range(segments):
            a=math.tau*i/segments
            vertices.append((math.cos(a)*xr,math.sin(a)*yr,z))
    faces=[]
    for j in range(len(profile)-1):
        for i in range(segments):
            k=(i+1)%segments
            faces.append((j*segments+i,j*segments+k,(j+1)*segments+k,(j+1)*segments+i))
    faces.append(tuple(reversed(range(segments))))
    faces.append(tuple((len(profile)-1)*segments+i for i in range(segments)))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces);mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent=parent
    obj.location=position
    obj.scale=radii
    mesh.materials.append(material)
    for p in mesh.polygons: p.use_smooth=len(p.vertices)==4
    return obj

LIMB=((-1,.48,.49),(-.90,.66,.69),(-.72,.85,.88),(-.47,.99,.98),(-.17,1,1),(.15,.96,.94),(.43,.86,.85),(.68,.75,.73),(.87,.57,.56),(1,.39,.40))
TORSO=((-1,.70,.64),(-.80,.77,.73),(-.55,.78,.82),(-.28,.86,.90),(0,.98,.98),(.28,1,1),(.52,1,.94),(.76,.88,.83),(.90,.62,.65),(1,.44,.48))
HEAD=((-1,.43,.40),(-.80,.66,.66),(-.50,.83,.88),(-.22,.97,.97),(.1,1,1),(.40,.99,1),(.65,.87,.90),(.85,.60,.66),(1,.15,.17))

def limb(name,a,b,radius,mat,parent,width=1.0,segments=96):
    a,b=Vector(a),Vector(b)
    obj=shell(name,(a+b)*.5,(radius*width,radius,(b-a).length*.5+radius*.45),LIMB,mat,parent,segments)
    obj.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    return obj
