"""Render the six licensed, animated GLBs into the existing 2.5D atlas contract.
Only a candidate artifact is produced. Do not silently overwrite production.
Each matrix worker renders one family; exact upstream source hashes are checked.
"""
import bpy,math,json,struct,sys,tempfile,hashlib
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
ROOT=Path.cwd()
OUT=ROOT/"art/infected_generated"
SOURCE=ROOT/"art/external_zombie_sources"
SIZE=320
SCALE=3.45
ANGLE=Vector((0,-8,22)).normalized()
FAMILY_CLIPS={
    "common":{"idle":4,"walk":10,"attack":6,"hit":3,"death":6},
    "runner":{"runner_idle":4,"run":10,"runner_attack":6,"runner_hit":3,"runner_death":6},
    "brute":{"brute_idle":4,"brute_walk":10,"brute_attack":6,"brute_hit":3,"brute_death":6},
    "limper":{"limper_idle":4,"limp":10,"limper_attack":6,"limper_hit":3,"limper_death":6},
    "dragger":{"dragger_idle":4,"drag":10,"dragger_attack":6,"dragger_hit":3,"dragger_death":6},
    "crawler":{"crawl_idle":4,"crawl":10,"crawl_attack":6,"crawl_hit":3,"crawl_death":6},
}
LOCOMOTION={"walk":"Walk","run":"Run","limp":"Walk","drag":"Walk","crawl":"Crawl","brute_walk":"Walk"}

def source_clip(clip):
    if clip in LOCOMOTION:return LOCOMOTION[clip]
    return clip.split("_")[-1].capitalize()

def single_animation(data,clip):
    length,typ=struct.unpack_from("<I4s",data,12)
    assert typ==b"JSON"
    gltf=json.loads(data[20:20+length])
    matches=[a for a in gltf["animations"] if a["name"].lower()==clip.lower()]
    assert len(matches)==1,(clip,[a["name"] for a in gltf["animations"]])
    gltf["animations"]=matches
    payload=json.dumps(gltf,separators=(",",":")).encode()
    payload+=b" "*((-len(payload))%4)
    tail=data[20+length:]
    return struct.pack("<4sII",b"glTF",2,20+len(payload)+len(tail))+struct.pack("<I4s",len(payload),b"JSON")+payload+tail

def light(name,loc,power,size,color):
    data=bpy.data.lights.new(name,"AREA");data.energy=power;data.shape="DISK";data.size=size;data.color=color
    obj=bpy.data.objects.new(name,data);bpy.context.scene.collection.objects.link(obj)
    obj.location=loc;obj.rotation_euler=(Vector((0,0,1))-obj.location).to_track_quat("-Z","Y").to_euler()

def setup(data,clip):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    scene.render.fps=30
    with tempfile.TemporaryDirectory() as tmp:
        path=Path(tmp)/"animation.glb";path.write_bytes(single_animation(data,source_clip(clip)))
        bpy.ops.import_scene.gltf(filepath=str(path),import_pack_images=True)
    imported=list(scene.objects)
    assert any(o.type=="ARMATURE" for o in imported) and any(o.type=="MESH" for o in imported)
    actions=[]
    for o in imported:
        ad=o.animation_data
        if ad is None:continue
        if ad.action is not None:
            actions.append(ad.action)
            for track in ad.nla_tracks:track.mute=True
        else:
            for track in ad.nla_tracks:
                track.mute=False
                for strip in track.strips:
                    strip.mute=False
                    if strip.action is not None:actions.append(strip.action)
    assert actions,"Imported animation did not bind to objects"
    first=min(a.frame_range[0] for a in actions);last=max(a.frame_range[1] for a in actions)
    assert last-first>1,(clip,first,last)
    yaw=bpy.data.objects.new("Ground direction",None);scene.collection.objects.link(yaw)
    for o in imported:
        if o.parent is None:
            matrix=o.matrix_world.copy();o.parent=yaw;o.matrix_world=matrix
    # Imported glTF models stand on their authored origin in metres, facing
    # +Z glTF / -Y Blender. Preserve the common ground anchor, no per-frame crop.
    scene.render.engine="CYCLES";scene.cycles.device="CPU";scene.cycles.samples=10
    scene.cycles.use_denoising=True;scene.cycles.denoiser="OPENIMAGEDENOISE"
    scene.render.resolution_x=SIZE;scene.render.resolution_y=SIZE;scene.render.resolution_percentage=100
    scene.render.film_transparent=True;scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
    if scene.world is None:scene.world=bpy.data.worlds.new("World")
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get("Background");bg.inputs[0].default_value=(.28,.32,.40,1);bg.inputs[1].default_value=.35
    light("Key",(-4,-3,8),1450,7,(.82,.90,1));light("Fill",(3,3,5),580,4,(1,.83,.64))
    target=Vector((0,0,.73));camdata=bpy.data.cameras.new("Projection");camdata.type="ORTHO";camdata.ortho_scale=SCALE
    cam=bpy.data.objects.new("Projection",camdata);scene.collection.objects.link(cam)
    cam.location=target+ANGLE*22;cam.rotation_euler=(target-cam.location).to_track_quat("-Z","Y").to_euler();scene.camera=cam
    bpy.context.view_layer.update()
    return scene,cam,yaw,first,last

def screen(scene,cam,xyz):
    q=world_to_camera_view(scene,cam,Vector(xyz));return [round(q.x*SIZE,3),round((1-q.y)*SIZE,3)]

def smoke_frame(index,clip,count,frame):
    loop=clip in LOCOMOTION or clip.endswith("idle")
    return index%12==0 and frame in (0,max(1,count//4) if loop else count//2)

def sampled_frame(first,last,clip,count,frame):
    loop=clip in LOCOMOTION or clip.endswith("idle")
    end_ratio=.62 if clip.endswith("attack") else 1.
    return first+(last-first)*(frame/count if loop else frame/(count-1))*end_ratio

def sample_bounds(scene,cam,first,last,clip,count):
    """Conservative envelope for ALL sampled animation poses and headings."""
    radius=0.;zmin=0.;zmax=0.
    meshes=[o for o in scene.objects if o.type=="MESH" and not o.hide_render]
    assert meshes
    for frame in range(count):
        f=sampled_frame(first,last,clip,count,frame)
        scene.frame_set(math.floor(f),subframe=f-math.floor(f))
        deps=bpy.context.evaluated_depsgraph_get()
        for obj in meshes:
            evaluated=obj.evaluated_get(deps)
            mesh=evaluated.to_mesh()
            try:
                for v in mesh.vertices:
                    q=evaluated.matrix_world @ v.co
                    radius=max(radius,math.hypot(q.x,q.y))
                    zmin=min(zmin,q.z);zmax=max(zmax,q.z)
            finally:
                evaluated.to_mesh_clear()
    origin=screen(scene,cam,(0,0,0))
    gain=1.
    for x,y in ((-radius,0),(radius,0),(0,-radius),(0,radius)):
        for z in (zmin,zmax):
            p=screen(scene,cam,(x,y,z))
            for v,o in zip(p,origin):
                d=v-o
                if d>0:gain=min(gain,(SIZE-10-o)/d)
                elif d<0:gain=min(gain,(o-10)/(-d))
    assert math.isfinite(gain) and gain>.35,(clip,radius,zmin,zmax,gain)
    return gain

def main():
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    family=args[0];smoke="--smoke" in args;resume="--resume-smoke" in args
    OUT.mkdir(parents=True,exist_ok=True)
    provenance=json.loads((SOURCE/"provenance.json").read_text())
    data=(SOURCE/(family+".glb")).read_bytes()
    assert hashlib.sha256(data).hexdigest()==provenance["models"][family]["sha256"]
    clips=FAMILY_CLIPS[family]
    rows=[{"angle":0,"clips":{}} for _ in range(48)]
    origin=None
    # One uniform family scale across idle, locomotion, impact and death.
    family_gain=1.
    for clip,count in clips.items():
        scene,cam,yaw,first,last=setup(data,clip)
        family_gain=min(family_gain,sample_bounds(scene,cam,first,last,clip,count))
    print("PASS complete pose envelope",family,"uniform scale",family_gain,flush=True)
    for clip,count in clips.items():
        scene,cam,yaw,first,last=setup(data,clip)
        origin=screen(scene,cam,(0,0,0))
        yaw.scale=(family_gain,)*3
        loop=clip in LOCOMOTION or clip.endswith("idle")
        # Attack animations are sampled to the strike rather than their full
        # recovery; runtime already has a tested reverse-recovery state.
        end_ratio=.62 if clip.endswith("attack") else 1.
        for index in range(48):
            if smoke and index%12!=0:continue
            angle=math.atan2(math.sin(index*math.tau/48),math.cos(index*math.tau/48)/ANGLE.z)
            yaw.rotation_euler.z=angle
            tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0))
            rows[index]["angle"]=round(math.atan2(tip[1]-origin[1],tip[0]-origin[0]),7)
            names=[]
            for frame in range(count):
                name=f"infected_{index:02d}_{clip}_{frame:02d}.png"
                selected=smoke_frame(index,clip,count,frame)
                if smoke and not selected:continue
                names.append(name)
                if resume and selected and (OUT/name).is_file():continue
                f=sampled_frame(first,last,clip,count,frame)
                scene.frame_set(math.floor(f),subframe=f-math.floor(f))
                scene.render.filepath=str(OUT/name);bpy.ops.render.render(write_still=True)
            rows[index]["clips"][clip]=names
    if not smoke:
        manifest={"family":family,"anchor":origin,"clips":clips,"directions":rows,"source":provenance["models"][family],"family_gain":family_gain}
        (OUT/("raw_"+family+".json")).write_text(json.dumps(manifest,indent=2))
    print("PASS external zombie render",family,"smoke" if smoke else "full",flush=True)
if __name__=="__main__":main()
