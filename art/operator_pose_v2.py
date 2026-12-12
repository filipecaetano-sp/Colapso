"""Pure deterministic tactical stance/foot trajectory for the new operator preview.
Coordinates: metres, forward is local -Y. No Blender dependency.
"""
import math

def clamp(v,lo=0.0,hi=1.0):
    return max(lo,min(hi,v))

def smooth(t):
    t=clamp(t)
    return t*t*(3-2*t)

# Foot stance fraction, fore-aft excursion, maximum clearance, torso bob.
GAITS={
    "walk":(.70,.34,.085,.010),
    "run":(.58,.55,.155,.022),
    "strafe":(.72,.25,.070,.008),
    "backpedal":(.73,.24,.070,.009),
}

def foot(clip,phase,leg):
    support,stride,lift,_=GAITS[clip]
    t=(phase+leg*.5)%1
    if t<support:
        u=t/support
        forward=-stride*.5+stride*u
        height=0.
    else:
        u=(t-support)/(1-support)
        forward=stride*.5-stride*smooth(u)
        height=lift*math.sin(math.pi*u)**2
    return (-forward if clip=="backpedal" else forward),height

def joint_angles(forward,height,hip_height=.79,thigh=.345,shin=.335,sole=.125):
    # Keep reachable targets; stance is planted while swing has explicit clearance.
    dy=forward
    dz=-(hip_height-sole-height)
    d=math.hypot(dy,dz)
    reach=clamp(d,.04,thigh+shin-.002)
    if d>reach:
        dy*=reach/d
        dz*=reach/d
    knee=math.acos(clamp((reach*reach-thigh*thigh-shin*shin)/(2*thigh*shin),-1,1))
    hip=math.atan2(dy,-dz)-math.atan2(shin*math.sin(knee),thigh+shin*math.cos(knee))
    return hip,knee,-hip-knee

def body(clip,phase):
    if clip=="idle":
        return .86,.075,0.,.007*math.sin(phase*math.tau)
    _,_,_,bob=GAITS[clip]
    # Lower rifle-ready stance, controlled fore-aft lean and restrained roll.
    lean={"walk":.12,"run":.23,"strafe":.09,"backpedal":.055}[clip]
    z=.846-bob*(1+math.cos(phase*math.tau*2))*.5
    roll=.018*math.sin(phase*math.tau)
    return z,lean,roll,bob


def smoke_frames(layer, clip, count):
    """Two reproducible samples; avoid the mirrored half-cycle in lower locomotion."""
    if count < 2:
        raise ValueError("animation must have at least two frames")
    return (0, max(1, count//4) if layer=="lower" and clip!="idle" else count//2)
