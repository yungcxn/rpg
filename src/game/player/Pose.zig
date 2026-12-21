//! one body pose per combat motion: strips, frames and the blade's arc

const std = @import("std");
const combat = @import("../fight/combat.zig");
const fight_weapon_reach = @import("../fight/weapon/reach.zig");
const art_player = @import("../art/player.zig");
const art_form_wolf = @import("../art/form/wolf.zig");
const art_form_vampire = @import("../art/form/vampire.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const swing_frame = @import("../art/base/swing_frame.zig");

const Pose = @This();

body: SheetStrip.Strips,
// the strip frame per swing phase: a 4 frame strip holds its slash through the contact, a 5
// frame strip draws each phase
frames: [combat.phases]u8 = swing_frame.four,
arc: SheetStrip.Arc = .swing,
held: bool = false,
// the strip's first frame stands, the rest run while the stick moves the body (Reach's run)
strides: bool = false,
// a bite: clinging (Player.niche.clings) its out part chews frames[2] and the next in turn; a
// miss lands in frames[4] instead
chews: bool = false,
// times the body turns through the facings while the blade is out (Reach's rake)
rounds: u8 = 0,
// the wind up runs through this many frames from frames[0] by time (Ebur's draw)
windup_frames: u8 = 1,
// a held channel (the vampire's drain): frames[0] a while, then frames[1] and frames[2] in turn
// while held, frames[3] once let go
pulses: bool = false,
// a body per level of the class (the drain's): the held weapon's gain picks one, the first named
// in `body`
levels: []const SheetStrip.Strips = &.{},
// the body whose frame 0 shows while a held channel is taut (Player.niche.taut)
taut: ?*const SheetStrip.Strips = null,
// a body per weapon level (art/player.zig ebur.leveled), the first level's named here
leveled: bool = false,
// which side of the body the wound up blade lies on: behind it seen from the side, or always
// before it (a levelled haft) or behind it (a haft over the shoulder)
blade_side: enum { side, before, behind } = .side,

const five = [combat.phases]u8{ 0, 1, 2, 3, 4 };
pub const still: [combat.phases]u8 = @splat(0);
// a scroll's cast: the wind up reads the open paper, it flares as the spell leaves (the active
// part), flares out and settles; a held charge reads on throughout
pub const read = [combat.phases]u8{ 1, 2, 2, 3, 4 };
const reading: [combat.phases]u8 = @splat(1);
// the rake: wound back, held out all the way round, the hop, the landing
pub const hauled = [combat.phases]u8{ 0, 1, 1, 2, 3 };
pub const pull = [combat.phases]u8{ 2, 3, 3, 3, 3 };

// a motion with an arc of its own name draws that arc's body and smear (built here by name);
// only the motions that draw otherwise are listed
const others = struct {
    pub const guard: Pose = .{ .body = art_player.arcs.get(.swing), .frames = still, .held = true };
    pub const read_fire: Pose = .{ .body = art_player.read_fire, .frames = read };
    pub const read_thunder: Pose = .{ .body = art_player.read_thunder, .frames = read };
    pub const read_fire_hold: Pose = .{
        .body = art_player.read_fire,
        .frames = reading,
        .held = true,
    };
    pub const read_thunder_hold: Pose = .{
        .body = art_player.read_thunder,
        .frames = reading,
        .held = true,
    };
    pub const read_glove: Pose = .{ .body = art_player.read_glove, .frames = read };
    pub const read_glove_hold: Pose = .{
        .body = art_player.read_glove,
        .frames = reading,
        .held = true,
    };
    pub const claw: Pose = .{ .body = art_form_wolf.levels[0].look.swing };
    pub const pounce: Pose = .{
        .body = art_form_wolf.levels[0].pounce,
        .frames = .{ 0, 1, 1, 2, 2 },
    };
    pub const howl: Pose = .{
        .body = art_form_wolf.levels[0].howl,
        .frames = .{ 0, 1, 1, 1, 1 },
        .held = true,
    };
    // the vampire's rakes: wind, the cut held through the contact, the follow, the ready stance
    pub const talon_right: Pose = .{ .body = art_form_vampire.rakes[0] };
    pub const talon_left: Pose = .{ .body = art_form_vampire.rakes[1] };
    pub const talon_both: Pose = .{ .body = art_form_vampire.rakes[2] };
    // the bite: coil, leap, the bites chewed in turn, the kick off the shell, the crouch
    pub const bite: Pose = .{
        .body = art_form_vampire.bite,
        .frames = .{ 0, 1, 2, 4, 5 },
        .chews = true,
    };
    // the drain: the rise, the palm pulsing while held, the settle; level 2 lifted, both arms
    pub const drain: Pose = .{
        .body = art_form_vampire.drains[0],
        .frames = .{ 0, 1, 2, 3, 3 },
        .pulses = true,
        .levels = &art_form_vampire.drains,
        .taut = &art_form_vampire.grip,
    };
    // the grip: fists shut, wrung, the settle (frame 0, the arms wide, is the taut drain's)
    pub const grip: Pose = .{ .body = art_form_vampire.grip, .frames = .{ 0, 1, 2, 3, 3 } };
    pub const turn: Pose = .{ .body = art_player.arcs.get(.turn), .frames = five, .arc = .turn };
    pub const held: Pose = .{ .body = art_player.held, .arc = .chop };
    pub const brace: Pose = .{ .body = art_player.arcs.get(.swing), .frames = still, .held = true };
    pub const reach_jab: Pose = .{
        .body = art_player.arcs.get(.reach_jab),
        .arc = .reach_jab,
        .blade_side = .before,
    };
    pub const reach_thrust: Pose = .{
        .body = art_player.arcs.get(.reach_thrust),
        .arc = .reach_thrust,
        .blade_side = .before,
    };
    pub const reach_level: Pose = .{
        .body = art_player.arcs.get(.reach_level),
        .arc = .reach_level,
        .strides = true,
        .blade_side = .before,
    };
    pub const reach_hook: Pose = .{
        .body = art_player.arcs.get(.reach_hook),
        .frames = five,
        .arc = .reach_hook,
        .blade_side = .behind,
    };
    pub const reach_rake: Pose = .{
        .body = art_player.arcs.get(.reach_rake),
        .frames = hauled,
        .arc = .reach_rake,
        .rounds = fight_weapon_reach.rake_rounds,
        .blade_side = .behind,
    };
    pub const shears_cross: Pose = .{
        .body = art_player.arcs.get(.shears_cross),
        .frames = swing_frame.snips,
        .arc = .shears_cross,
    };
    pub const shears_back: Pose = .{
        .body = art_player.arcs.get(.shears_back),
        .frames = swing_frame.snips,
        .arc = .shears_back,
    };
    pub const plunge: Pose = .{
        .body = art_player.arcs.get(.plunge),
        .frames = swing_frame.snips,
        .arc = .plunge,
    };
    pub const boulderhead_guard: Pose = .{
        .body = art_player.arcs.get(.boulderhead_back),
        .frames = still,
        .arc = .boulderhead_back,
        .held = true,
    };
    pub const fallow_guard: Pose = .{
        .body = art_player.arcs.get(.hook),
        .frames = still,
        .arc = .hook,
        .held = true,
    };
    pub const boulderhead_brace: Pose = .{
        .body = art_player.arcs.get(.swing),
        .frames = still,
        .held = true,
    };
    // the reel holds the cast's pull, hand to chest; the leap rides the long lunge, the chain
    // out of its forward hand as on the cast
    pub const wellchain_reel: Pose = .{
        .body = art_player.arcs.get(.wellchain_cast),
        .frames = pull,
        .arc = .wellchain_cast,
    };
    pub const wellchain_leap: Pose = .{
        .body = art_player.arcs.get(.long_lunge),
        .arc = .wellchain_cast,
    };
    // the catch has no wind up or slash (phases 3 and 4): the jolt, then the guard
    pub const glowy_catch: Pose = .{
        .body = art_player.arcs.get(.glowy_catch),
        .frames = .{ 0, 0, 0, 0, 1 },
        .arc = .glowy_catch,
    };
    // Kittygun's aim body (art/player.zig kitty.aim_body: aim, fire, kick, release, aim): the burst
    // fires through its rounds and settles, the blast kicks back, the release lets the cat go
    pub const kitty_burst: Pose = kitty(.{ 0, 1, 1, 4, 4 });
    pub const kitty_blast: Pose = kitty(.{ 0, 1, 1, 2, 4 });
    pub const kitty_release: Pose = kitty(.{ 0, 3, 3, 3, 3 });
    // Ebur's loose (art/player.zig ebur: nock, half, full, loose, follow, rest): the wind up
    // draws, the arrow leaves; out of a held draw the release starts drawn
    pub const ebur_loose: Pose = .{
        .body = art_player.ebur.loose,
        .frames = .{ 0, 3, 3, 4, 5 },
        .windup_frames = 3,
        .leveled = true,
    };
    pub const ebur_release: Pose = .{
        .body = art_player.ebur.loose,
        .frames = .{ 2, 3, 3, 4, 5 },
        .leveled = true,
    };
    // the drawn walk strides on unheard, its draw sound once (Game.zig striding); the arrow's
    // star before the body but from the back
    pub const ebur_draw: Pose = .{
        .body = art_player.ebur.walk,
        .frames = still,
        .held = true,
        .strides = true,
        .leveled = true,
        .blade_side = .before,
    };
    // the cyborg draws its own (Form.Cells.bodies); no human body reaches them
    pub const shoot: Pose = .{
        .body = art_player.arcs.get(.thrust),
        .frames = still,
        .arc = .thrust,
        .held = true,
    };
    pub const punch: Pose = .{ .body = art_player.arcs.get(.thrust), .arc = .thrust };
};

// the cat held before the body, behind it only from the back (view/fight/kittygun.zig)
fn kitty(frames: [combat.phases]u8) Pose {
    return .{ .body = art_player.kitty.aim_body, .frames = frames, .blade_side = .before };
}

pub const poses = blk: {
    var t: std.EnumArray(combat.Motion, Pose) = .initUndefined();
    for (std.enums.values(combat.Motion)) |m| {
        const name = @tagName(m);
        if (@hasDecl(others, name)) {
            t.set(m, @field(others, name));
        } else if (@hasField(SheetStrip.Arc, name)) {
            const a = @field(SheetStrip.Arc, name);
            t.set(m, .{ .body = art_player.arcs.get(a), .arc = a });
        } else @compileError(name ++ ": no arc of its name and no row in others");
    }
    break :blk t;
};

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
