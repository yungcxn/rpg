# builds a character from a module (parts on an armature, actions as keyed poses) and
# writes every shot's posed triangles in sprite pixels for `px raster` (agent/tool/px/raster/).
# run: blender -b --factory-startup -P agent/workfiles/blender/export.py -- <character.py> <out.tri>
#      [--blend <file.blend>]   also saves the scene, to open and inspect in blender
#
# units: 1 blender unit = 1 art pixel. z up, the character faces -y (the viewer) at rest.
# the view is oblique: screen x = x, screen y = ground - z - y * TILT (bodies stand upright;
# characters are drawn nearly front on, TILT ~0.25, the ground itself squashes to 0.5).
# depth toward the viewer = z * TILT - y.
#
# a character module defines:
#   CELL = (w, h)                 sprite cell in px
#   GROUND = (x, y)               the root's ground point in the cell (px)
#   TILT = 0.25                   how much of the top the view shows (see above)
#   BONES = [(name, parent, head, tail)]   rest pose, model units
#   PARTS = [(name, bone, shape, size, at, rot_deg, material, shade)]   shape: sphere |
#           box | cylinder | cone | halfsphere | halfcone (open in the front: the back and
#           the sides, an open shell like a cape) | a function filling a bmesh (house.py's
#           kit parts, flat unless it smooths them); size: radii / half sizes (x, y, z);
#           at: rest world position; shade: None or a rest world point: normals point away
#           from it, so a whole mass (hair, cape) shades as one smooth shape (proxy normals)
#   ACTIONS = {name: [(tick, {bone: (rx, ry, rz) deg | ("loc", x, y, z) (character axes) |
#                                  ("scale", s) | ("stretch", s[, rx, ry, rz]) (along the bone
#                                  only, its children keep their size: a chibi arm reaching
#                                  far; the euler keyed with it)}), ...]}
#   SHOTS = [(shot, action, facing, [ticks], hidden)]   facing: down up right left;
#           hidden: part names to leave out, one list for all frames or a list per frame
#   WELD = {part: group | (group, ...)}  optional: parts sharing a group grow together, no
#                                 line where they meet (an occlusion keeps its line; px raster
#                                 structure); a two part group welds one pair only
#   WORLD_SCALE = {tick: (x, y, z)}  optional: the whole rig scaled on that tick in character
#                                 axes (a size per frame, squash and stretch); key every tick
#                                 a shot shows
#   REACH = {tick: {bone: (x, y, z)}}  optional: on that tick the bone's tail reaches the rest
#                                 point (ik over the bone and its parent, the keyed pose seeds
#                                 the bend; a hand on a grip without guessed angles)
#   MARKS = {key: bone | (bone, part)}   per frame: the bone's head in cell px and its
#                                 angle (deg, clockwise from the right, head to tail); with
#                                 a part: only in frames that hide it (a drawn stand-in)
import bpy
import bmesh
import importlib.util
import math
import sys
from mathutils import Matrix, Vector

OPEN = 0.0
PROXY = 0.8
FACING_DEG = {"down": 0.0, "up": 180.0, "right": 90.0, "left": -90.0}


def load(path):
    spec = importlib.util.spec_from_file_location("character", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def clear_scene():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)


def build_armature(ch):
    data = bpy.data.armatures.new("rig")
    arm = bpy.data.objects.new("rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, head, tail in ch.BONES:
        b = data.edit_bones.new(name)
        b.head = Vector(head)
        b.tail = Vector(tail)
        if parent:
            b.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
    return arm


def part_mesh(name, shape, size):
    bm = bmesh.new()
    if callable(shape):
        shape(bm)
        mesh = bpy.data.meshes.new(name)
        bm.to_mesh(mesh)
        bm.free()
        return mesh
    if shape == "sphere":
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1.0)
    elif shape == "box":
        bmesh.ops.create_cube(bm, size=2.0)
    elif shape == "cylinder":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=1.0, radius2=1.0, depth=2.0)
    elif shape == "cone":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=1.0, radius2=0.0, depth=2.0)
    elif shape == "halfsphere":
        bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=1.0)
    elif shape == "halfcone":
        bmesh.ops.create_cone(bm, cap_ends=False, segments=16, radius1=1.0, radius2=0.55,
                              depth=2.0)
    else:
        raise ValueError("unknown shape " + shape)
    if shape.startswith("half"):
        front = [v for v in bm.verts if v.co.y < -OPEN]
        bmesh.ops.delete(bm, geom=front, context="VERTS")
    bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
    for f in bm.faces:
        f.smooth = shape != "box"
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    return mesh


def build_parts(ch, arm):
    objs = []
    for name, bone, shape, size, at, rot, material, shade in ch.PARTS:
        o = bpy.data.objects.new(name, part_mesh(name, shape, size))
        bpy.context.scene.collection.objects.link(o)
        o["material"] = material
        o.parent = arm
        o.parent_type = "BONE"
        o.parent_bone = bone
        world = Matrix.Translation(Vector(at)) @ euler_matrix(rot)
        bpy.context.view_layer.update()
        o.matrix_world = world
        if shade is not None:
            o["shade"] = list(world.inverted() @ Vector(shade))
        objs.append(o)
    return objs


def euler_matrix(deg):
    rx, ry, rz = (math.radians(d) for d in deg)
    return (Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @
            Matrix.Rotation(rx, 4, "X"))


def key_actions(ch, arm):
    # every action keys one timeline: two actions keying a bone differently on one tick
    # overwrite each other (the cyborg's side walk lost its arm to the walk, 2026-12-08)
    seen = {}
    for name, keys in ch.ACTIONS.items():
        for tick, pose in keys:
            for bone, value in pose.items():
                was = seen.setdefault((tick, bone), (name, value))
                if was[0] != name and was[1] != value:
                    print(f"export: {name} and {was[0]} key {bone} differently on tick {tick}",
                          file=sys.stderr)
    for name, keys in ch.ACTIONS.items():
        for tick, pose in keys:
            for bone, value in pose.items():
                pb = arm.pose.bones[bone]
                if value[0] == "loc":
                    rest = pb.bone.matrix_local.to_3x3()
                    pb.location = rest.inverted() @ Vector(value[1:])
                    pb.keyframe_insert("location", frame=tick)
                elif value[0] == "scale":
                    pb.scale = Vector((value[1],) * 3)
                    pb.keyframe_insert("scale", frame=tick)
                elif value[0] == "stretch":
                    pb.scale = Vector((1.0, value[1], 1.0))
                    pb.keyframe_insert("scale", frame=tick)
                    if len(value) > 2:
                        pb.rotation_euler = [math.radians(v) for v in value[2:]]
                        pb.keyframe_insert("rotation_euler", frame=tick)
                    for child in pb.bone.children:
                        child.inherit_scale = "NONE"
                else:
                    pb.rotation_euler = [math.radians(v) for v in value]
                    pb.keyframe_insert("rotation_euler", frame=tick)


def key_reaches(ch, arm):
    # constant keys: the reach holds only on its own ticks, off from the next tick on
    reach = getattr(ch, "REACH", {})
    ticks = sorted(reach)
    keys = bpy.context.preferences.edit
    was = keys.keyframe_new_interpolation_type
    keys.keyframe_new_interpolation_type = "CONSTANT"
    for bone in sorted({b for points in reach.values() for b in points}):
        goal = bpy.data.objects.new(f"reach_{bone}", None)
        bpy.context.scene.collection.objects.link(goal)
        goal.parent = arm
        ik = arm.pose.bones[bone].constraints.new("IK")
        ik.target = goal
        ik.chain_count = 2
        ik.influence = 0.0
        ik.keyframe_insert("influence", frame=ticks[0] - 1)
        for tick in ticks:
            point = reach[tick].get(bone)
            if tick - 1 not in reach:
                # the key's interpolation may not hold (a background run keeps bezier): off
                # right before, so no ramp from the last reach reaches a frame between
                ik.influence = 0.0
                ik.keyframe_insert("influence", frame=tick - 1)
            ik.influence = 0.0 if point is None else 1.0
            ik.keyframe_insert("influence", frame=tick)
            if point is not None:
                goal.location = Vector(point)
                goal.keyframe_insert("location", frame=tick)
            if tick + 1 not in reach:
                ik.influence = 0.0
                ik.keyframe_insert("influence", frame=tick + 1)
    keys.keyframe_new_interpolation_type = was


def to_screen(ch, p):
    gx, gy = ch.GROUND
    k = getattr(ch, "TILT", 0.25)
    return (gx + p.x, gy - p.z - p.y * k, p.z * k - p.y)


def bone_tail(arm, bone):
    pb = arm.pose.bones[bone]
    return arm.matrix_world @ pb.tail, arm.matrix_world @ pb.head


def write_frame(ch, arm, objs, out, shot, index, hidden):
    dg = bpy.context.evaluated_depsgraph_get()
    out.write(f"frame {shot} {index}\n")
    for key, mark in getattr(ch, "MARKS", {}).items():
        bone, stand_in = mark if isinstance(mark, tuple) else (mark, None)
        if stand_in is not None and stand_in not in hidden:
            continue
        tail, head = bone_tail(arm, bone)
        tx, ty, _ = to_screen(ch, tail)
        hx, hy, _ = to_screen(ch, head)
        ang = math.degrees(math.atan2(ty - hy, tx - hx))
        out.write(f"mark {key} {hx:.3f} {hy:.3f} {ang:.1f}\n")
    for pi, o in enumerate(objs):
        if o.name in hidden:
            continue
        ev = o.evaluated_get(dg)
        mesh = ev.to_mesh()
        mesh.calc_loop_triangles()
        m = ev.matrix_world
        nm = m.to_3x3().inverted().transposed()
        normals = mesh.corner_normals
        mat = o["material"]
        center = m @ Vector(o["shade"]) if "shade" in o else None
        for t in mesh.loop_triangles:
            fields = [f"tri {pi} {mat}"]
            for li in t.loops:
                v = m @ mesh.vertices[mesh.loops[li].vertex_index].co
                n = (nm @ normals[li].vector).normalized()
                if center is not None:
                    n = ((v - center).normalized() * PROXY + n * (1 - PROXY)).normalized()
                sx, sy, d = to_screen(ch, v)
                fields.append(f"{sx:.2f} {sy:.2f} {d:.2f} {n.x:.2f} {n.y:.2f} {n.z:.2f}")
            out.write(" ".join(fields) + "\n")
        ev.to_mesh_clear()


def main():
    args = sys.argv[sys.argv.index("--") + 1:]
    ch = load(args[0])
    out_path = args[1]
    blend = args[args.index("--blend") + 1] if "--blend" in args else None
    clear_scene()
    scene = bpy.context.scene
    scene.render.fps = 60
    arm = build_armature(ch)
    objs = build_parts(ch, arm)
    key_actions(ch, arm)
    key_reaches(ch, arm)
    for tick, scale in getattr(ch, "WORLD_SCALE", {}).items():
        arm.scale = scale
        arm.keyframe_insert("scale", frame=tick)
    with open(out_path, "w") as out:
        out.write(f"cell {ch.CELL[0]} {ch.CELL[1]}\n")
        out.write(f"ground {ch.GROUND[0]} {ch.GROUND[1]} {getattr(ch, 'TILT', 0.25)}\n")
        weld = getattr(ch, "WELD", {})
        for pi, o in enumerate(objs):
            group = weld.get(o.name)
            group = ",".join(group) if isinstance(group, (tuple, list)) else group
            out.write(f"part {pi} {o.name}" + (f" {group}" if group else "") + "\n")
        for shot, _action, facing, ticks, hidden in ch.SHOTS:
            arm.rotation_euler = (0.0, 0.0, math.radians(FACING_DEG[facing]))
            for i, tick in enumerate(ticks):
                scene.frame_set(tick)
                per_frame = hidden and isinstance(hidden[0], list)
                write_frame(ch, arm, objs, out, shot, i, set(hidden[i] if per_frame else hidden))
    arm.rotation_euler = (0.0, 0.0, 0.0)
    if blend:
        bpy.ops.wm.save_as_mainfile(filepath=blend)


main()
