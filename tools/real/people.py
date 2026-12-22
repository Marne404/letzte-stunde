# Figuren: Rocketbox-Koerper mit den Bewegungen der PSX-Figuren (Uebertragung ueber Weltdrehungen, gleiche Namen und Laengen)
import bpy, sys, os, math
from mathutils import Matrix, Quaternion, Vector
R = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + "/../..") + "/"; AVA = R + "dl/real/ava/"; OUT = R + "assets/real/people/"; os.makedirs(OUT, exist_ok=True)
NAMES = ["Male_Adult_03", "Male_Adult_05", "Male_Child_01", "Male_Adult_06", "Female_Adult_14", "Female_Adult_09", "Female_Adult_12", "Male_Adult_04", "Female_Adult_08", "Male_Adult_17", "Male_Adult_18", "Business_Male_01"]
ANIMS = ["Idle_Loop", "Walk_Loop", "Sitting_Idle_Loop", "Idle_Talking_Loop", "Interact", "Push_Loop", "Sprint_Loop", "Walk_Formal_Loop", "Punch_Cross", "Hit_Chest"]
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []; B = "Bip01 "
MAP = {B + "Pelvis": "DEF-hips", B + "Spine": "DEF-spine.001", B + "Spine1": "DEF-spine.002", B + "Spine2": "DEF-spine.003", B + "Neck": "DEF-neck", B + "Head": "DEF-head"}
for s in "LR":
    MAP.update({B + s + " Clavicle": "DEF-shoulder." + s, B + s + " UpperArm": "DEF-upper_arm." + s, B + s + " Forearm": "DEF-forearm." + s, B + s + " Hand": "DEF-hand." + s, B + s + " Thigh": "DEF-thigh." + s, B + s + " Calf": "DEF-shin." + s, B + s + " Foot": "DEF-foot." + s, B + s + " Toe0": "DEF-toe." + s})
    for i, f in enumerate(("thumb", "f_index", "f_middle", "f_ring", "f_pinky")):
        for k in range(3): MAP["%s%s Finger%d%s" % (B, s, i, "" if k == 0 else str(k))] = "DEF-%s.0%d.%s" % (f, k + 1, s)
KEEP = {B + "MJaw", B + "LEyeBlinkTop", B + "REyeBlinkTop"}; JAW = {B + x for x in ("MBottomLip", "MTongue", "LMouthBottom", "RMouthBottom")}
def wipe():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def source():
    wipe(); bpy.ops.import_scene.gltf(filepath=R + "assets/models/chars/sy_boss.glb"); a = next(o for o in bpy.data.objects if o.type == "ARMATURE"); W = a.matrix_world
    rest = {b.name: (W @ b.matrix_local).to_quaternion() for b in a.data.bones}; head = {b.name: W @ b.head_local for b in a.data.bones}; an = {}
    if not a.animation_data: a.animation_data_create()
    for t in list(a.animation_data.nla_tracks): a.animation_data.nla_tracks.remove(t)
    use = set(MAP.values())
    for n in ANIMS:
        ac = next(x for x in bpy.data.actions if x.name.split(".")[0] == n); a.animation_data.action = ac
        if ac.slots: a.animation_data.action_slot = ac.slots[0]
        fr = []
        for f in range(int(ac.frame_range[0]), int(ac.frame_range[1]) + 1):
            bpy.context.scene.frame_set(f); fr.append(({b: (W @ a.pose.bones[b].matrix).to_quaternion() for b in use}, (W @ a.pose.bones["DEF-hips"].matrix).translation.copy()))
        an[n] = fr
    return rest, head, an
def frame(d, s):
    d = d.normalized(); s = (s - d * s.dot(d)).normalized(); return Matrix((d, s, d.cross(s))).transposed()
def convert(name, src):
    rest, shead, an = src; wipe(); bpy.ops.import_scene.fbx(filepath=AVA + "%s/%s.fbx" % (name, name)); arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); me = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in list(bpy.data.objects):
        if o.type == "EMPTY": bpy.data.objects.remove(o)
    arm.animation_data_clear(); [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]; [setattr(p, "matrix_basis", Matrix()) for p in arm.pose.bones]
    bpy.ops.object.select_all(action="DESELECT"); arm.select_set(True); [o.select_set(True) for o in me]; bpy.context.view_layer.objects.active = arm; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    import re
    for b in arm.data.bones: b.name = re.sub(r"^Bip\d+", "Bip01", b.name)
    drop = [b.name for b in arm.data.bones if b.name not in MAP and b.name not in KEEP]
    for o in me:
        vg = o.vertex_groups
        for d in drop:
            if d not in vg: continue
            to = B + "MJaw" if d in JAW and (B + "MJaw") in arm.data.bones else None
            if to is None:
                p = arm.data.bones[d].parent
                while p and p.name not in MAP: p = p.parent
                to = p.name if p else B + "Pelvis"
            t = vg.get(to) or vg.new(name=to); gi = vg[d].index
            for v in o.data.vertices:
                for g in v.groups:
                    if g.group == gi: t.add([v.index], g.weight, "ADD"); break
            vg.remove(vg[d])
    bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT"); [arm.data.edit_bones.remove(arm.data.edit_bones[d]) for d in drop]; bpy.ops.object.mode_set(mode="OBJECT")
    bones = arm.data.bones; TR = {b.name: b.matrix_local.to_quaternion() for b in bones}; TH = {b.name: b.head_local.copy() for b in bones}; al = {}
    nxt = {}
    for s in "LR":
        c = [B + s + x for x in (" UpperArm", " Forearm", " Hand")]; nxt[c[0]] = c[1]; nxt[c[1]] = c[2]; nxt[c[2]] = B + s + " Finger2"; nxt[B + s + " Thigh"] = B + s + " Calf"; nxt[B + s + " Calf"] = B + s + " Foot"
        for i in range(5): f = "%s%s Finger%d" % (B, s, i); nxt[f] = f + "1"; nxt[f + "1"] = f + "2"
    for t, sb in MAP.items():
        if t not in bones: continue
        al[t] = Quaternion()
        s = t[6:7] if t[6:8] in ("L ", "R ") else ""; side = lambda H, a, b: H[b] - H[a]
        if s and ("Finger" in t or "Hand" in t):
            kn = lambda H, m: H[m(4)] - H[m(1)]; tk = kn(TH, lambda i: "%s%s Finger%d" % (B, s, i)); sk = shead["DEF-f_pinky.01." + s] - shead["DEF-f_index.01." + s]
            if t in nxt: td = TH[nxt[t]] - TH[t]; sd = shead[MAP[nxt[t]]] - shead[sb]
            else: q = t[:-1] + ("1" if t.endswith("2") else ""); td = TH[t] - TH[q]; sd = shead[sb] - shead[MAP[q]]
            al[t] = td.rotation_difference(sd) if "Finger0" in t and False else (frame(sd, sk) @ frame(td, tk).transposed()).to_quaternion()
        elif t in nxt and nxt[t] in TH: al[t] = (TH[nxt[t]] - TH[t]).rotation_difference(shead[MAP[nxt[t]]] - shead[sb])
    if name == "Male_Adult_18":        # der Mann ohne Gesicht: Gesicht glattziehen
        import bmesh, numpy as np
        o = me[0]; bm = bmesh.new(); bm.from_mesh(o.data); hd = TH[B + "Head"]; hi = [i for i, m in enumerate(o.data.materials) if "head" in m.name]
        fv = {v for f in bm.faces if f.material_index in hi for v in f.verts if v.co.z > hd.z - .02 and v.co.y < hd.y - .045 and abs(v.co.x) < .075}; print("Gesicht", len(fv), "Ecken")
        for it in range(90):
            nw = {}
            for v in fv:
                nb = [e.other_vert(v).co for e in v.link_edges]
                if nb: nw[v] = v.co.lerp(sum(nb, Vector()) / len(nb), .6)
            for v, c in nw.items(): v.co = c
        # auf eine glatte Eiform zurueckholen
        for v in fv:
            t = (v.co.z - (hd.z + .075)) / .13; v.co.y = v.co.y * .35 + .65 * (hd.y - .118 * math.sqrt(max(.05, 1 - min(1, (v.co.x / .098) ** 2) * .9)) * math.sqrt(max(.2, 1 - min(1, t * t) * .55)))
        for it in range(6):
            nw = {v: v.co.lerp(sum((e.other_vert(v).co for e in v.link_edges), Vector()) / max(1, len(v.link_edges)), .5) for v in fv if v.link_edges}
            for v, c in nw.items(): v.co = c
        bm.to_mesh(o.data); bm.free()
        if o.data.has_custom_normals: bpy.context.view_layer.objects.active = o; bpy.ops.mesh.customdata_custom_splitnormals_clear()
        for p in o.data.polygons: p.use_smooth = True
    leg = TH[B + "Pelvis"].z / shead["DEF-hips"].z; order = [b for b in bones if b.name in al]; order.sort(key=lambda b: len(b.parent_recursive)); sc = bpy.context.scene; sc.render.fps = 24
    ad = arm.animation_data_create(); [setattr(p, "rotation_mode", "QUATERNION") for p in arm.pose.bones]
    for n, fr in an.items():
        ac = bpy.data.actions.new(n); ad.action = ac; last = {}
        for f, (rot, hip) in enumerate(fr):
            W = {}
            for b in bones:
                pass
            for b in sorted(bones, key=lambda q: len(q.parent_recursive)):
                pr = W[b.parent.name] @ (TR[b.parent.name].inverted() @ TR[b.name]) if b.parent else TR[b.name]
                if b.name not in al: W[b.name] = pr; continue
                sb = MAP[b.name]; W[b.name] = (rot[sb] @ rest[sb].inverted()) @ al[b.name] @ TR[b.name]; q = pr.inverted() @ W[b.name]
                if b.name in last and last[b.name].dot(q) < 0: q.negate()
                last[b.name] = q; pb = arm.pose.bones[b.name]; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=f)
                if b.name == B + "Pelvis": pb.location = TR[b.name].inverted() @ ((hip - shead["DEF-hips"]) * leg); pb.keyframe_insert("location", frame=f)
        tr = ad.nla_tracks.new(); tr.name = n; tr.strips.new(n, 0, ac).name = n; ad.action = None
    [setattr(p, "matrix_basis", Matrix()) for p in arm.pose.bones]
    for o in me:
        for m in o.data.materials: m.name = m.name.split(".")[0]; m.use_nodes = True; m.node_tree.nodes.clear()
        o.name = "body"; zs = [(o.matrix_world @ v.co).z for v in o.data.vertices]; print("FIG", name, "hoehe %.2f..%.2f" % (min(zs), max(zs)), len(o.data.polygons), [m.name for m in o.data.materials])
    arm.name = "rig"; bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", export_format="GLB", export_yup=True, export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True, export_morph=False, export_tangents=False, export_image_format="NONE"); print("GLB", name, os.path.getsize(OUT + name + ".glb") // 1024, "KB")
if __name__ == "__main__":
    S = source(); print("QUELLE", {k: len(v) for k, v in S[2].items()})
    for n in (argv or NAMES): convert(n, S)
