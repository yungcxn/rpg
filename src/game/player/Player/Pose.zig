//! one body pose per combat motion: strips, frames and the blade's arc

const std = @import("std");
const art = @import("../../art/art.zig");
const combat = @import("../../fight/combat.zig");

const Pose = @This();

body: art.Strips,
// the strip frame per swing phase: a 4 frame strip holds its slash through the contact, a 5
// frame strip draws each phase
frames: [combat.phases]u8 = four,
arc: art.Arc = .swing,
held: bool = false,
// the strip's first frame stands, the rest run while the stick moves the body (Reach's run)
strides: bool = false,
// the body turns through the facings once while the blade is out (Reach's rake)
round: bool = false,
// which side of the body the wound up blade lies on: behind it seen from the side, or always
// before it (a levelled haft) or behind it (a haft over the shoulder)
wound: enum { side, before, behind } = .side,

pub const four = [combat.phases]u8{ 0, 1, 1, 2, 3 };
pub const five = [combat.phases]u8{ 0, 1, 2, 3, 4 };
pub const still: [combat.phases]u8 = @splat(0);
// a scroll's cast: the wind up reads the open paper, it flares as the spell leaves (the active
// part), flares out and settles; a held charge reads on throughout
pub const read = [combat.phases]u8{ 1, 2, 2, 3, 4 };
pub const reading: [combat.phases]u8 = @splat(1);
// the rake: wound back, held out all the way round, the hop, the landing
pub const hauled = [combat.phases]u8{ 0, 1, 1, 2, 3 };
pub const pull = [combat.phases]u8{ 2, 3, 3, 3, 3 };
// Shears' snip: the first blade's cut, then the off hand's on its own frame (the second cut
// half way through the active part, combat.phase)
pub const snips = [combat.phases]u8{ 0, 1, 2, 3, 3 };

const arcs = art.player.arcs;
// FIXME: 36 of the 56 rows are { .body = arcs.get(.m), .arc = .m } for the motion m
// itself: build those by name at comptime and list only the rows that differ, so a new motion
// with its own arc needs no line here
pub const poses = std.enums.EnumArray(combat.Motion, Pose).init(.{
    .swing = .{ .body = arcs.get(.swing) },
    .back = .{ .body = arcs.get(.back), .arc = .back },
    .chop = .{ .body = arcs.get(.chop), .arc = .chop },
    .thrust = .{ .body = arcs.get(.thrust), .arc = .thrust },
    .sweep = .{ .body = arcs.get(.sweep), .arc = .sweep },
    .stab = .{ .body = arcs.get(.stab), .arc = .stab },
    .guard = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .read_fire = .{ .body = art.player.read_fire, .frames = read },
    .read_thunder = .{ .body = art.player.read_thunder, .frames = read },
    .read_fire_hold = .{ .body = art.player.read_fire, .frames = reading, .held = true },
    .read_thunder_hold = .{ .body = art.player.read_thunder, .frames = reading, .held = true },
    .claw = .{ .body = art.wolf.level_1.look.swing },
    .pounce = .{ .body = art.wolf.level_1.pounce, .frames = .{ 0, 1, 1, 2, 2 } },
    .howl = .{ .body = art.wolf.level_1.howl, .frames = .{ 0, 1, 1, 1, 1 }, .held = true },
    .back_cut = .{ .body = arcs.get(.back_cut), .arc = .back_cut },
    .turn = .{ .body = arcs.get(.turn), .frames = five, .arc = .turn },
    .long_lunge = .{ .body = arcs.get(.long_lunge), .arc = .long_lunge },
    .held = .{ .body = art.player.held, .arc = .chop },
    .brace = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .reach_jab = .{ .body = arcs.get(.reach_jab), .arc = .reach_jab, .wound = .before },
    .reach_thrust = .{
        .body = arcs.get(.reach_thrust),
        .arc = .reach_thrust,
        .wound = .before,
    },
    .reach_level = .{
        .body = arcs.get(.reach_level),
        .arc = .reach_level,
        .strides = true,
        .wound = .before,
    },
    .reach_hook = .{
        .body = arcs.get(.reach_hook),
        .frames = five,
        .arc = .reach_hook,
        .wound = .behind,
    },
    .reach_rake = .{
        .body = arcs.get(.reach_rake),
        .frames = hauled,
        .arc = .reach_rake,
        .round = true,
        .wound = .behind,
    },
    .shears_cross = .{ .body = arcs.get(.shears_cross), .frames = snips, .arc = .shears_cross },
    .shears_back = .{ .body = arcs.get(.shears_back), .frames = snips, .arc = .shears_back },
    .shears_snap = .{ .body = arcs.get(.shears_snap), .arc = .shears_snap },
    .shears_shear = .{ .body = arcs.get(.shears_shear), .arc = .shears_shear },
    .shears_run = .{ .body = arcs.get(.shears_run), .arc = .shears_run },
    .boulderhead_swing = .{ .body = arcs.get(.boulderhead_swing), .arc = .boulderhead_swing },
    .boulderhead_back = .{ .body = arcs.get(.boulderhead_back), .arc = .boulderhead_back },
    .boulderhead_slam = .{ .body = arcs.get(.boulderhead_slam), .arc = .boulderhead_slam },
    .boulderhead_spin = .{ .body = arcs.get(.boulderhead_spin), .arc = .boulderhead_spin },
    .boulderhead_drop = .{ .body = arcs.get(.boulderhead_drop), .arc = .boulderhead_drop },
    .boulderhead_brace = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .wellchain_lash = .{ .body = arcs.get(.wellchain_lash), .arc = .wellchain_lash },
    .wellchain_back = .{ .body = arcs.get(.wellchain_back), .arc = .wellchain_back },
    .wellchain_whirl = .{ .body = arcs.get(.wellchain_whirl), .arc = .wellchain_whirl },
    .wellchain_cast = .{ .body = arcs.get(.wellchain_cast), .arc = .wellchain_cast },
    // the reel holds the cast's pull, hand to chest; the leap rides the long lunge, the chain
    // out of its forward hand as on the cast
    .wellchain_reel = .{
        .body = arcs.get(.wellchain_cast),
        .frames = pull,
        .arc = .wellchain_cast,
    },
    .wellchain_slam = .{ .body = arcs.get(.wellchain_slam), .arc = .wellchain_slam },
    .wellchain_leap = .{ .body = arcs.get(.long_lunge), .arc = .wellchain_cast },
    .cleave = .{ .body = arcs.get(.cleave), .arc = .cleave },
    .broad_sweep = .{ .body = arcs.get(.broad_sweep), .arc = .broad_sweep },
    .reap = .{ .body = arcs.get(.reap), .arc = .reap },
    .back_reap = .{ .body = arcs.get(.back_reap), .arc = .back_reap },
    .hook = .{ .body = arcs.get(.hook), .arc = .hook },
    .dash = .{ .body = arcs.get(.dash), .arc = .dash },
    .spin = .{ .body = arcs.get(.spin), .arc = .spin },
    .shiv = .{ .body = arcs.get(.shiv), .arc = .shiv },
    .shiv_low = .{ .body = arcs.get(.shiv_low), .arc = .shiv_low },
    .rip_back = .{ .body = arcs.get(.rip_back), .arc = .rip_back },
    .twist = .{ .body = arcs.get(.twist), .arc = .twist },
    .drag = .{ .body = arcs.get(.drag), .arc = .drag },
    // the cyborg draws its own (Form.Cells.bodies); no human body reaches them
    .shoot = .{ .body = arcs.get(.thrust), .frames = still, .arc = .thrust, .held = true },
    .punch = .{ .body = arcs.get(.thrust), .arc = .thrust },
});

// every phase shows a frame its strip has, in order, so a strip of 4 or 5 needs no code
comptime {
    for (std.enums.values(combat.Motion)) |m| {
        const p = poses.get(m);
        for (p.frames[1..], 0..) |f, k| {
            if (f < p.frames[k]) @compileError(@tagName(m) ++ ": its frames step back");
        }
        for (p.body.values) |strip| if (p.frames[combat.phases - 1] >= strip.frames)
            @compileError(@tagName(m) ++ ": a phase past its strip's frames");
    }
}
