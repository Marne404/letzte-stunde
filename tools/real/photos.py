# Fotos im Spiel aus den realistischen Figuren: John (Vermisstenzettel), Familie, Schaukel
import bpy, os, sys, math
from mathutils import Vector
R = os.path.dirname(os.path.abspath(__file__)) + "/../../"; P = R + "assets/real/people/"; W = R + "dl/real/work/"
def tex(nt, f, cs="sRGB"):
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(P + f, check_existing=True); t.image.colorspace_settings.name = cs; return t
def person(name, x, y, rot, s=1.0, anim="Idle_Loop", fr=10):
    old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=P + name + ".glb"); new = [o for o in bpy.data.objects if o not in old]; arm = next(o for o in new if o.type == "ARMATURE"); root = bpy.data.objects.new("r", None); bpy.context.collection.objects.link(root)
    for o in new:
        if o.parent is None: o.parent = root
    root.location = (x, y, 0); root.rotation_euler[2] = rot; root.scale = (s, s, s)
    acts = [a for a in bpy.data.actions if a.name.startswith(anim)]
    if acts: arm.animation_data_create(); arm.animation_data.action = acts[-1]; arm.animation_data.action_slot = acts[-1].slots[0]
    for t in (arm.animation_data.nla_tracks if arm.animation_data else []): t.mute = True
    for o in new:
        if o.type != "MESH": continue
        for sl in o.material_slots:
            m = sl.material; k = m.name.split(".")[0]; m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); out = nt.nodes.new("ShaderNodeOutputMaterial"); b = nt.nodes.new("ShaderNodeBsdfPrincipled"); nt.links.new(b.outputs[0], out.inputs[0]); b.inputs["Roughness"].default_value = .55; b.inputs["Subsurface Weight"].default_value = .06 if "head" in k else 0
            if os.path.exists(P + k + "_d.jpg"):
                nt.links.new(tex(nt, k + "_d.jpg").outputs[0], b.inputs["Base Color"]); n = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tex(nt, k + "_n.jpg", "Non-Color").outputs[0], n.inputs[1]); nt.links.new(n.outputs[0], b.inputs["Normal"])
            elif os.path.exists(P + k + "_d.png"): t = tex(nt, k + "_d.png"); nt.links.new(t.outputs[0], b.inputs["Base Color"]); nt.links.new(t.outputs[1], b.inputs["Alpha"])
            else: print("ohne Textur", k)
    print(name, "Material", sorted({sl.material.name for o in new if o.type == "MESH" for sl in o.material_slots}), "Aktionen", len(acts)); return root
def scene(bg, w, h):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 48; sc.cycles.use_denoising = True; sc.render.resolution_x = w; sc.render.resolution_y = h; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"; wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (*bg, 1); wd.node_tree.nodes["Background"].inputs[1].default_value = .5; return sc
def cam(sc, p, t, lens):
    c = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(c); sc.camera = c; c.location = p; c.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); c.data.lens = lens
def lamp(p, e, size, t, col=(1, .95, .88)):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); bpy.context.collection.objects.link(l); l.data.energy = e; l.data.size = size; l.data.color = col; l.location = p; l.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
def wall(y, col, floor=None):
    for loc, rot, c in (((0, y, 0), (math.pi / 2, 0, 0), col), ((0, 0, 0), (0, 0, 0), floor or col)):
        bpy.ops.mesh.primitive_plane_add(size=30, location=loc, rotation=rot); m = bpy.data.materials.new("w"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (*c, 1); m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .9; bpy.context.object.data.materials.append(m)
def shot(sc, f, fr=10): sc.frame_set(fr); sc.render.filepath = W + f; bpy.ops.render.render(write_still=True)
which = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if not which or "john" in which:
    sc = scene((.5, .55, .6), 560, 700); wall(1.1, (.18, .24, .3)); person("Male_Child_01", 0, 0, 0); lamp((-1.2, -2.2, 2.2), 70, .8, (0, 0, 1.4)); lamp((1.6, -1.4, 1.5), 16, .6, (0, 0, 1.4)); cam(sc, (0.02, -1.15, 1.38), (0, 0, 1.36), 62); shot(sc, "face_john.png")
if not which or "family" in which:
    sc = scene((.6, .6, .6), 1024, 1280); wall(1.2, (.2, .17, .13), (.2, .15, .1)); person("Male_Adult_03", -.42, .1, .18, 1.02); person("Male_Child_01", .05, -.18, 0, .98, fr=30); person("Female_Adult_14", .5, .12, -.2); lamp((-1.8, -3.2, 2.6), 190, 1.2, (0, 0, 1.2)); lamp((2.4, -2.2, 1.8), 40, 1, (0, 0, 1.2)); cam(sc, (0, -3.1, 1.42), (0.03, 0, 1.12), 50); shot(sc, "photo_family_raw.png")
if not which or "swing" in which:
    sc = scene((.75, .82, .9), 1024, 1280); wd = sc.world.node_tree.nodes["Background"]; wd.inputs[1].default_value = 1.0; wall(30, (.16, .2, .08), (.12, .16, .05)); person("Male_Child_01", -.32, 0, .1, .98); person("Male_Adult_06", .34, .06, -.12); lamp((-4, -5, 6), 900, 1, (0, 0, 1), (1, .82, .6))
    for a, b in (((-1.5, .9, 2.35), (1.5, .9, 2.35)), ((-1.45, .2, 0), (-1.35, .9, 2.35)), ((-1.45, 1.6, 0), (-1.35, .9, 2.35)), ((1.45, .2, 0), (1.35, .9, 2.35)), ((1.45, 1.6, 0), (1.35, .9, 2.35)), ((-.9, .9, .5), (-.9, .9, 2.35)), ((-.5, .9, .5), (-.5, .9, 2.35)), ((.55, .9, .5), (.55, .9, 2.35)), ((.95, .9, .5), (.95, .9, 2.35))):
        a, b = Vector(a), Vector(b); bpy.ops.mesh.primitive_cylinder_add(radius=.03 if (a - b).length > 2 else .008, depth=(a - b).length, location=(a + b) / 2, rotation=(b - a).to_track_quat("Z", "Y").to_euler()); m = bpy.data.materials.new("m"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.12, .2, .14, 1); bpy.context.object.data.materials.append(m)
    cam(sc, (0, -3.3, 1.35), (0, 0, 1.12), 46); shot(sc, "photo_swing_raw.png")
