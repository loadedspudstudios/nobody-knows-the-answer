"""CHAR_Anims (P6-05): first-pass animation clips keyed on CHAR_Rig, exported inside CHAR_Base.glb.

Run inside Blender (Blender MCP) or headless:  python3 tools/build_character.py
It rebuilds CHAR_Base (same mesh and cosmetics) and adds these actions, all looping, 24 fps:

  Idle        2.0 s  breathing chest, small arm sway, a glance left and right
  Walk        1.0 s  leg swing with knee bend, opposite arm swing, hip bob
  Run         0.6 s  bigger swing, chest leaning forward, arms bent
  Sit         1.0 s  seated (thighs forward, shins down), breathing
  Carry       1.0 s  ARMS ONLY: both arms forward holding something (layered over walk/idle in Godot)
  Pose_Thumbs 1.0 s  reveal pose 0: arms folded across the chest, little bounce
  Pose_Point  1.0 s  reveal pose 1: points at the camera
  Pose_Cheer  1.0 s  reveal pose 2: both arms up, wiggling
  Intro_Tip   1.5 s  comic intro (P31-07): strolls in, tips the hat, nods. Plays once, then a pose follows
  Intro_Trip  1.5 s  comic intro: runs in, trips, lies there, pops up as if nothing happened. Once
  Intro_Wind  1.5 s  comic intro: turns slowly into the wind, chin up, fists on hips. Once

Angles are rotations about each bone's local X axis (positive = forward for legs and arms on this rig),
which is the same convention the Godot fallback in player.gd uses, so either can stand in for the other.
Josh: these are deliberately simple. Polish them in Blender (they are ordinary actions on CHAR_Rig)
and re-export; Godot picks clips up by name.
"""
import math
import bpy
from mathutils import Quaternion, Vector

FPS = 24


def _q(angle):
    """A number turns about the bone's X; a tuple is (x, y, z), turned x first (for the root: pitch, yaw, roll)."""
    if isinstance(angle, (int, float)):
        return Quaternion((1, 0, 0), angle)
    x, y, z = angle
    return Quaternion((0, 1, 0), y) @ Quaternion((0, 0, 1), z) @ Quaternion((1, 0, 0), x)


def _clip(rig, name, seconds, keys, loc_keys=None):
    """keys: {bone: [(t_fraction, angle), ...]}; loc_keys: {bone: [(t_fraction, (x, y, z)), ...]}.
    The last key should equal the first for a seamless loop."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data_create()
    rig.animation_data.action = act
    frames = max(2, int(round(seconds * FPS)))
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    for bone, ks in keys.items():
        pb = rig.pose.bones[bone]
        for t, a in ks:
            pb.rotation_quaternion = _q(a)
            pb.keyframe_insert("rotation_quaternion", frame=1 + t * frames)
    for bone, ks in (loc_keys or {}).items():
        pb = rig.pose.bones[bone]
        for t, v in ks:
            pb.location = Vector(v)
            pb.keyframe_insert("location", frame=1 + t * frames)
    act.frame_range = (1, 1 + frames)
    act.use_frame_range = True
    act.use_cyclic = True
    return act


def _wave(amp, offset=0.0, phase=0.0, steps=8):
    """Sine keys over one loop: amp * sin(2pi t + phase) + offset, first == last."""
    return [(i / steps, offset + amp * math.sin(2 * math.pi * i / steps + phase)) for i in range(steps + 1)]


def _hold(angle):
    return [(0.0, angle), (1.0, angle)]


def build_actions(rig):
    acts = []
    acts.append(_clip(rig, "Idle", 2.0, {
        "chest": _wave(0.03, 0.0),
        "upper_arm.L": _wave(0.04, 0.0, math.pi / 2),
        "upper_arm.R": _wave(0.04, 0.0, math.pi / 2),
        "head": [(0.0, 0.0), (0.25, 0.04), (0.5, 0.0), (0.75, -0.03), (1.0, 0.0)],
    }))
    # Walk: legs swing +-0.6 rad, knees bend on the back-swing, arms counter-swing.
    acts.append(_clip(rig, "Walk", 1.0, {
        "thigh.L": _wave(-0.6), "thigh.R": _wave(0.6),
        "shin.L": [(i / 8, 0.7 * max(0.0, math.sin(2 * math.pi * i / 8))) for i in range(9)],
        "shin.R": [(i / 8, 0.7 * max(0.0, -math.sin(2 * math.pi * i / 8))) for i in range(9)],
        "upper_arm.L": _wave(0.5), "upper_arm.R": _wave(-0.5),
        "forearm.L": _hold(0.15), "forearm.R": _hold(0.15),
        "chest": _wave(0.03, 0.04, 0.0, 8),
    }, {"hips": [(i / 8, (0, 0.035 * abs(math.sin(2 * math.pi * i / 8)), 0)) for i in range(9)]}))
    acts.append(_clip(rig, "Run", 0.6, {
        "thigh.L": _wave(-0.95), "thigh.R": _wave(0.95),
        "shin.L": [(i / 8, 1.2 * max(0.0, math.sin(2 * math.pi * i / 8))) for i in range(9)],
        "shin.R": [(i / 8, 1.2 * max(0.0, -math.sin(2 * math.pi * i / 8))) for i in range(9)],
        "upper_arm.L": _wave(0.8), "upper_arm.R": _wave(-0.8),
        "forearm.L": _hold(0.9), "forearm.R": _hold(0.9),
        "chest": _hold(0.18),
    }, {"hips": [(i / 8, (0, 0.06 * abs(math.sin(2 * math.pi * i / 8)), 0)) for i in range(9)]}))
    acts.append(_clip(rig, "Sit", 1.0, {
        "thigh.L": _hold(-1.5), "thigh.R": _hold(-1.5),
        "shin.L": _hold(1.5), "shin.R": _hold(1.5),
        "chest": _wave(0.02),
    }))
    acts.append(_clip(rig, "Carry", 1.0, {
        "upper_arm.L": _hold(-1.1), "upper_arm.R": _hold(-1.1),
        "forearm.L": _hold(-0.3), "forearm.R": _hold(-0.3),
    }))
    acts.append(_clip(rig, "Pose_Thumbs", 1.0, {
        "upper_arm.L": _hold(-1.2), "upper_arm.R": _hold(-1.2),
        "forearm.L": _hold(-1.3), "forearm.R": _hold(-1.3),
        "head": _wave(0.05),
        "chest": _wave(0.03),
    }))
    acts.append(_clip(rig, "Pose_Point", 1.0, {
        "upper_arm.R": _wave(0.06, -1.55), "forearm.R": _hold(-0.1),
        "upper_arm.L": _hold(0.15), "head": _hold(0.15),
    }))
    acts.append(_clip(rig, "Pose_Cheer", 1.0, {
        "upper_arm.L": _wave(0.15, -2.7), "upper_arm.R": _wave(0.15, -2.7, math.pi),
        "forearm.L": _hold(-0.4), "forearm.R": _hold(-0.4),
        "head": _wave(0.08, -0.1),
    }))
    # P31-07 comic intros. The reveal's camera looks at x = 0; -1.6 is out of the picture on the left.
    steps = lambda n, amp, t1, sign: [(t1 * i / n, sign * amp * (1 if i % 2 else -1)) for i in range(n)] + [(t1 + 0.06, 0.0), (1.0, 0.0)]
    knees = lambda n, amp, t1, odd: [(t1 * i / n, amp if i % 2 == odd else 0.0) for i in range(n)] + [(t1 + 0.06, 0.0), (1.0, 0.0)]
    acts.append(_clip(rig, "Intro_Tip", 1.5, {
        "root": [(0.0, (0, 1.35, 0)), (0.34, (0, 1.35, 0)), (0.46, (0, 0, 0)), (1.0, (0, 0, 0))],
        "thigh.L": steps(4, 0.55, 0.36, 1), "thigh.R": steps(4, 0.55, 0.36, -1), "shin.L": knees(4, 0.5, 0.36, 0), "shin.R": knees(4, 0.5, 0.36, 1),
        "upper_arm.L": steps(4, 0.4, 0.36, -1),
        "upper_arm.R": [(0.0, 0.3), (0.12, -0.3), (0.24, 0.3), (0.40, 0.0), (0.56, (-2.15, 0, 0.22)), (0.80, (-2.15, 0, 0.22)), (0.94, 0.0), (1.0, 0.0)],
        "forearm.R": [(0.0, 0.0), (0.40, 0.0), (0.56, -1.05), (0.66, -0.85), (0.80, -1.05), (0.94, 0.0), (1.0, 0.0)],
        "head": [(0.0, 0.0), (0.54, 0.0), (0.66, 0.32), (0.78, 0.32), (0.90, -0.05), (1.0, 0.0)],
        "chest": [(0.0, 0.05), (0.54, 0.0), (0.68, 0.14), (0.80, 0.14), (0.92, 0.0), (1.0, 0.0)],
    }, {"root": [(0.0, (-1.2, 0, 0)), (0.38, (0, 0, 0)), (1.0, (0, 0, 0))]}))
    acts.append(_clip(rig, "Intro_Trip", 1.5, {
        "root": [(0.0, (0.15, 1.45, 0)), (0.26, (0.25, 1.45, 0)), (0.40, (1.50, 1.45, 0)), (0.44, (1.42, 1.45, 0)), (0.48, (1.50, 1.45, 0)), (0.70, (1.50, 1.45, 0)), (0.80, (0.4, 0.6, 0)), (0.88, (-0.12, 0, 0)), (0.95, (0, 0, 0)), (1.0, (0, 0, 0))],
        "thigh.L": [(0.0, -0.9), (0.08, 0.7), (0.16, -0.9), (0.24, 0.6), (0.40, 0.1), (0.56, 0.0), (0.70, 0.0), (0.80, -0.8), (0.90, 0.0), (1.0, 0.0)],
        "thigh.R": [(0.0, 0.9), (0.08, -0.8), (0.16, 0.8), (0.24, 0.9), (0.40, 0.5), (0.52, 0.0), (0.70, 0.0), (0.80, -0.8), (0.90, 0.0), (1.0, 0.0)],
        "shin.L": [(0.0, 0.2), (0.08, 1.0), (0.16, 0.2), (0.24, 1.0), (0.42, 1.3), (0.56, 0.2), (0.64, 0.9), (0.70, 0.2), (0.80, 1.2), (0.90, 0.0), (1.0, 0.0)],
        "shin.R": [(0.0, 1.0), (0.08, 0.2), (0.16, 1.0), (0.24, 0.6), (0.42, 0.9), (0.54, 0.0), (0.80, 1.2), (0.90, 0.0), (1.0, 0.0)],
        "upper_arm.L": [(0.0, 0.8), (0.08, -0.8), (0.16, 0.8), (0.26, -1.6), (0.36, -2.9), (0.70, -2.9), (0.84, -1.0), (0.95, 0.0), (1.0, 0.0)],
        "upper_arm.R": [(0.0, -0.8), (0.08, 0.8), (0.16, -0.8), (0.26, -2.0), (0.36, -2.7), (0.70, -2.7), (0.84, -1.0), (0.95, 0.0), (1.0, 0.0)],
        "head": [(0.0, 0.0), (0.24, 0.0), (0.38, -0.5), (0.50, 0.1), (0.62, -0.35), (0.72, -0.1), (0.90, 0.0), (1.0, 0.0)],
    }, {"root": [(0.0, (-1.25, 0, 0)), (0.24, (-0.70, 0, 0)), (0.32, (-0.78, 0.16, 0)), (0.40, (-1.05, 0.17, 0)), (0.44, (-1.03, 0.21, 0)), (0.48, (-1.02, 0.17, 0)), (0.70, (-1.02, 0.17, 0)), (0.80, (-0.25, 0.22, 0)), (0.90, (0, 0, 0)), (1.0, (0, 0, 0))]}))
    hands = lambda x: [(0.0, 0.0), (0.42, 0.0), (0.62, (0.15, 0, -0.75 * x)), (1.0, (0.15, 0, -0.75 * x))]
    acts.append(_clip(rig, "Intro_Wind", 1.5, {
        "root": [(0.0, (0, 2.7, 0)), (0.20, (0, 2.6, 0)), (0.60, (0.02, 0.15, 0)), (1.0, (0.02, 0.0, 0))],
        "chest": [(0.0, 0.10), (0.4, 0.05), (0.66, -0.10), (0.76, -0.07), (0.86, -0.11), (1.0, -0.08)],
        "head": [(0.0, 0.30), (0.35, 0.25), (0.66, -0.22), (1.0, -0.18)],
        "upper_arm.L": hands(1), "upper_arm.R": hands(-1),
        "forearm.L": [(0.0, 0.0), (0.42, 0.0), (0.62, (0, 0, 1.5)), (1.0, (0, 0, 1.5))], "forearm.R": [(0.0, 0.0), (0.42, 0.0), (0.62, (0, 0, -1.5)), (1.0, (0, 0, -1.5))],
        "thigh.L": [(0.0, 0.0), (0.45, 0.0), (0.62, (0, 0, -0.14)), (1.0, (0, 0, -0.14))], "thigh.R": [(0.0, 0.0), (0.45, 0.0), (0.62, (0, 0, 0.14)), (1.0, (0, 0, 0.14))],
    }))
    # Leave the rig in rest pose with no active action so the exported bind pose is clean.
    rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    return acts


def export(rig, path):
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    for c in rig.children:
        c.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB", export_yup=True,
                              export_apply=False, export_animations=True, export_animation_mode="ACTIONS",
                              export_anim_single_armature=True, export_force_sampling=True,
                              export_frame_range=False, export_def_bones=False)
    return path
