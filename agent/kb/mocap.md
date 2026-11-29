# mocap for pose guides

Source and license (2026-11-29):
- CMU Graphics Lab Motion Capture Database, https://mocap.cs.cmu.edu/resources.php: free
  for research and commercial use, the data may not be resold. The user picked it.
- BVH conversions (cgspeed / Bruce Hahne) mirrored on github: sfd158/cmu-mocap and
  una-dinosauria/cmu-mocap (`data/`, index in `cmu-mocap-index-text.txt`). Sword moves
  are few; runs, jumps, punches, kicks, swings with sticks are there.
- Rejected: Bandai Namco research motion dataset (sword attacks, but CC BY-NC-ND 4.0).
- Downloads go to their own empty dir (untrusted data), never into the repo.

BVH (what `agent/tools/bvh.zig` relies on):
- HIERARCHY of ROOT / JOINT / End Site blocks with OFFSET and CHANNELS, then MOTION
  `Frames:` `Frame Time:` and one line of channel values per frame (cmu: 120 fps, y up,
  root has 6 channels, joints `Zrotation Xrotation Yrotation`).
- Rotations apply in channel order: world = parent * (R1 * R2 * R3), position = parent
  position + parent rotation * (offset + translation).
- cmu joint names: Hips, LHipJoint, LeftUpLeg, LeftLeg, LeftFoot, LeftToeBase, LowerBack,
  Spine, Spine1, Neck, Neck1, Head, LeftShoulder, LeftArm, LeftForeArm, LeftHand,
  LeftFingerBase, LeftHandIndex1, LThumb (and Right...).

Projection (`px pose`):
- facing from the hips (forward = up x right hip line) at the first frame, turned to the
  asked facing; root ground point at overlay px 24,40 (the player's feet in the 48 px
  sword canvas); height feet to top = 29 px; screen = ground x, ground y * 0.5 - height
  (depth squashed: the 3/4 view draws bodies upright).
- blade lines: right hand position, angle elbow -> hand. A sword is not along the forearm
  in every grip: a starting point, tune by eye.
