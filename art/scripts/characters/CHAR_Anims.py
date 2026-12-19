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
    return Quaternion((1, 0, 0), angle)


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
