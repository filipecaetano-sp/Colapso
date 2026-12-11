"""Deterministic, Blender-independent kinematics and shared ground contact contract."""
import math

# cycle distance in world metres; stance duty and swing lift by leg.
GAITS = {
    "walk": (.60, (.60,.60), (.09,.09), .75),
    "run": (1.00, (.52,.52), (.16,.16), .74),
    "limp": (.45, (.60,.76), (.10,.018), .75),
    "drag": (.32, (.62,.88), (.075,.006), .75),
    "brute_walk": (.44, (.72,.72), (.055,.055), .73),
}
ANKLE_GROUND = .1165  # shoe sole geometry relative to ankle pivot

def foot_target(clip, phase, leg):
    stride,duties,lifts,pelvis = GAITS[clip]
    duty=duties[leg]
    t=(phase+leg*.5)%1.0
    span=stride*duty*.5
    if t<duty:
        return -span+stride*t, ANKLE_GROUND, True
    u=(t-duty)/(1-duty)
    blend=u*u*(3-2*u)
    return span-2*span*blend, ANKLE_GROUND+lifts[leg]*math.sin(math.pi*u), False

def leg_angles(y,z,a=.345,b=.335):
    reach=math.hypot(y,z)
    if not .04<reach<a+b:
        raise ValueError(("unreachable ankle",y,z,reach))
    bend=math.acos(max(-1,min(1,(reach*reach-a*a-b*b)/(2*a*b))))
    hip=math.atan2(y,-z)-math.atan2(b*math.sin(bend),a+b*math.cos(bend))
    return hip,bend,-(hip+bend)

def reconstruct(hip,knee,a=.345,b=.335):
    return a*math.sin(hip)+b*math.sin(hip+knee), -a*math.cos(hip)-b*math.cos(hip+knee)

def hand_target(phase,side,walking):
    if not walking:
        return -.10,.08
    t=(phase+(0 if side<0 else .5))%1.0
    duty=.65
    stride=.39
    span=stride*duty*.5
    if t<duty:
        return -.10-span+stride*t,.08
    u=(t-duty)/(1-duty)
    return -.10+span-2*span*u*u*(3-2*u),.08+.09*math.sin(math.pi*u)
