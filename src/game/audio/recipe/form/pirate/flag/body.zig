//! what the flag's things ring like when struck: hz, seconds to silence, loudness

const Modes = @import("Take.zig").Modes;

// by level, from 0: a cane, a banded shaft, a mast
pub const pole = [3]Modes{
    &.{ .{ 410, 0.08, 1 }, .{ 1090, 0.05, 0.6 }, .{ 2060, 0.03, 0.3 } },
    &.{ .{ 262, 0.1, 1 }, .{ 705, 0.07, 0.7 }, .{ 1640, 0.045, 0.4 } },
    &.{ .{ 148, 0.18, 1 }, .{ 397, 0.12, 0.8 }, .{ 905, 0.06, 0.5 } },
};
pub const skull = [3]Modes{
    &.{ .{ 690, 0.045, 1 }, .{ 1480, 0.03, 0.7 }, .{ 2600, 0.015, 0.3 } },
    &.{ .{ 470, 0.06, 1 }, .{ 1120, 0.04, 0.7 }, .{ 2240, 0.02, 0.3 } },
    &.{ .{ 265, 0.1, 1 }, .{ 640, 0.07, 0.8 }, .{ 1390, 0.04, 0.4 } },
};
// what it mows: dry straw, a reed, a stalk frozen hard
pub const stalk = [3]Modes{
    &.{ .{ 1180, 0.014, 1 }, .{ 2300, 0.01, 0.8 }, .{ 560, 0.012, 0.6 } },
    &.{ .{ 620, 0.03, 1 }, .{ 1490, 0.02, 0.9 }, .{ 2700, 0.01, 0.5 } },
    &.{ .{ 430, 0.035, 1 }, .{ 1240, 0.03, 0.9 }, .{ 2050, 0.022, 0.7 } },
};
// a foe's back as teeth break it: thin, thicker, deep
pub const back = [3]Modes{
    shell,
    &.{ .{ 390, 0.06, 1 }, .{ 860, 0.04, 0.9 }, .{ 1740, 0.022, 0.6 } },
    &.{ .{ 215, 0.09, 1 }, .{ 540, 0.06, 0.9 }, .{ 1290, 0.03, 0.6 } },
};
// the hollow under that back
pub const belly = [3]Modes{
    &.{ .{ 296, 0.07, 1 }, .{ 515, 0.05, 0.7 } },
    &.{ .{ 207, 0.1, 1 }, .{ 388, 0.07, 0.8 }, .{ 730, 0.04, 0.4 } },
    &.{ .{ 137, 0.16, 1 }, .{ 251, 0.11, 0.9 }, .{ 468, 0.07, 0.6 } },
};

pub const shell: Modes = &.{
    .{ 540, 0.05, 1 },
    .{ 1170, 0.035, 0.8 },
    .{ 1980, 0.02, 0.6 },
    .{ 3050, 0.012, 0.3 },
};
pub const tooth: Modes = &.{ .{ 1250, 0.014, 1 }, .{ 2750, 0.009, 0.6 } };
pub const bone: Modes = &.{ .{ 830, 0.03, 1 }, .{ 1890, 0.02, 0.6 } };
pub const frost: Modes = &.{ .{ 980, 0.018, 1 }, .{ 1870, 0.014, 0.9 } };

// the crew's iron: old, nicked, never bright
pub const sabre: Modes = &.{
    .{ 610, 0.07, 0.7 },
    .{ 1330, 0.09, 0.8 },
    .{ 2140, 0.07, 0.5 },
    .{ 3270, 0.04, 0.25 },
};
pub const pike: Modes = &.{ .{ 330, 0.06, 1 }, .{ 880, 0.04, 0.6 }, .{ 1710, 0.02, 0.4 } };
pub const axe: Modes = &.{
    .{ 212, 0.22, 1 },
    .{ 505, 0.2, 0.8 },
    .{ 938, 0.14, 0.6 },
    .{ 1610, 0.08, 0.35 },
};
// the axe's whole head: an old casting with a crack in it, pairs that lie close and beat
pub const axe_head: Modes = &.{
    .{ 163, 1.1, 1 },
    .{ 171, 0.9, 0.8 },
    .{ 389, 0.8, 0.8 },
    .{ 407, 0.7, 0.6 },
    .{ 702, 0.5, 0.55 },
    .{ 1164, 0.3, 0.4 },
    .{ 1810, 0.16, 0.35 },
};
