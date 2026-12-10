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
// the strip's first frame stands, the rest run while the stick moves the body (the spear's run)
strides: bool = false,
// the body turns through the facings once while the blade is out (the spear's rake)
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
    .spear_jab = .{ .body = arcs.get(.spear_jab), .arc = .spear_jab, .wound = .before },
    .spear_thrust = .{
        .body = arcs.get(.spear_thrust),
        .arc = .spear_thrust,
        .wound = .before,
    },
    .spear_level = .{
        .body = arcs.get(.spear_level),
        .arc = .spear_level,
        .strides = true,
        .wound = .before,
    },
    .spear_hook = .{
        .body = arcs.get(.spear_hook),
        .frames = five,
        .arc = .spear_hook,
        .wound = .behind,
    },
    .spear_rake = .{
        .body = arcs.get(.spear_rake),
        .frames = hauled,
        .arc = .spear_rake,
        .round = true,
        .wound = .behind,
    },
    .daggers_cross = .{ .body = arcs.get(.daggers_cross), .frames = snips, .arc = .daggers_cross },
    .daggers_back = .{ .body = arcs.get(.daggers_back), .frames = snips, .arc = .daggers_back },
    .daggers_snap = .{ .body = arcs.get(.daggers_snap), .arc = .daggers_snap },
    .daggers_shear = .{ .body = arcs.get(.daggers_shear), .arc = .daggers_shear },
    .daggers_run = .{ .body = arcs.get(.daggers_run), .arc = .daggers_run },
    .maul_swing = .{ .body = arcs.get(.maul_swing), .arc = .maul_swing },
    .maul_back = .{ .body = arcs.get(.maul_back), .arc = .maul_back },
    .maul_slam = .{ .body = arcs.get(.maul_slam), .arc = .maul_slam },
    .maul_spin = .{ .body = arcs.get(.maul_spin), .arc = .maul_spin },
    .maul_drop = .{ .body = arcs.get(.maul_drop), .arc = .maul_drop },
    .maul_brace = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .chain_lash = .{ .body = arcs.get(.chain_lash), .arc = .chain_lash },
    .chain_back = .{ .body = arcs.get(.chain_back), .arc = .chain_back },
    .chain_whirl = .{ .body = arcs.get(.chain_whirl), .arc = .chain_whirl },
    .chain_cast = .{ .body = arcs.get(.chain_cast), .arc = .chain_cast },
    // the reel holds the cast's pull, hand to chest; the leap rides the long lunge, the chain
    // out of its forward hand as on the cast
    .chain_reel = .{ .body = arcs.get(.chain_cast), .frames = pull, .arc = .chain_cast },
    .chain_slam = .{ .body = arcs.get(.chain_slam), .arc = .chain_slam },
    .chain_leap = .{ .body = arcs.get(.long_lunge), .arc = .chain_cast },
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
