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
// the strip's frames by the move's ticks (the vampire's sets, as their mockups time them): the last
// `loops` beats go round, or the last one stands; a hold's ticks count from its press
beats: []const SheetStrip.Beat = &.{},
loops: u8 = 0,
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

fn held_for(frame: u8, ticks: u8) SheetStrip.Beat {
    return .{ .frame = frame, .ticks = ticks };
}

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
    pub const talon_right: Pose = .{ .body = art_form_vampire.body(.rake1) };
    pub const talon_left: Pose = .{ .body = art_form_vampire.body(.rake2) };
    pub const talon_both: Pose = .{ .body = art_form_vampire.body(.rake3) };
    // the bite: coil, leap, the bites chewed in turn, the kick off the shell, the crouch
    pub const bite: Pose = .{
        .body = art_form_vampire.body(.bite),
        .frames = .{ 0, 1, 2, 4, 5 },
        .chews = true,
    };
    // the drain: the rise, the palm pulsing while held, the settle; level 2 lifted, both arms
    pub const drain: Pose = .{
        .body = art_form_vampire.body(.drain),
        .frames = .{ 0, 1, 2, 3, 3 },
        .pulses = true,
        .levels = &.{ art_form_vampire.body(.drain), art_form_vampire.body(.drain2) },
        .taut = &art_form_vampire.body(.grip),
    };
    // the grip: fists shut, wrung, the settle (frame 0, the arms wide, is the taut drain's)
    pub const grip: Pose = .{ .body = art_form_vampire.body(.grip), .frames = .{ 0, 1, 2, 3, 3 } };
    // the vampire's other sets
    pub const flick: Pose = .{ .body = art_form_vampire.body(.flick), .beats = &.{
        .{ .frame = 0, .ticks = 10 },
        .{ .frame = 1, .ticks = 4 },
        .{ .frame = 2, .ticks = 6 },
        .{ .frame = 3, .ticks = 1 },
    } };
    pub const gather: Pose = .{ .body = art_form_vampire.body(.cloud), .beats = &.{
        .{ .frame = 0, .ticks = 26 },
        .{ .frame = 1, .ticks = 1 },
    } };
    pub const cloud: Pose = .{ .body = art_form_vampire.body(.cloud), .beats = &.{
        .{ .frame = 2, .ticks = 4 },
        .{ .frame = 3, .ticks = 16 },
        .{ .frame = 4, .ticks = 8 },
        .{ .frame = 5, .ticks = 1 },
    } };
    pub const ward: Pose = .{ .body = art_form_vampire.body(.ward), .beats = &.{
        .{ .frame = 0, .ticks = 12 },
        .{ .frame = 1, .ticks = 8 },
        .{ .frame = 2, .ticks = 8 },
        .{ .frame = 6, .ticks = 1 },
    } };
    pub const ward_hold: Pose = .{ .body = art_form_vampire.body(.ward), .beats = &.{
        .{ .frame = 0, .ticks = 12 },
        .{ .frame = 1, .ticks = 8 },
        .{ .frame = 2, .ticks = 8 },
    }, .loops = 2 };
    pub const rush: Pose = .{ .body = art_form_vampire.body(.ward), .beats = &.{
        .{ .frame = 3, .ticks = 6 },
        .{ .frame = 4, .ticks = 20 },
        .{ .frame = 5, .ticks = 10 },
        .{ .frame = 6, .ticks = 1 },
    } };
    pub const lash: Pose = .{ .body = art_form_vampire.body(.lash), .beats = &.{
        .{ .frame = 0, .ticks = 8 }, .{ .frame = 1, .ticks = 8 },
        .{ .frame = 2, .ticks = 8 }, .{ .frame = 3, .ticks = 1 },
    } };
    pub const lash_across: Pose = .{ .body = art_form_vampire.body(.lash), .beats = &.{
        .{ .frame = 2, .ticks = 8 }, .{ .frame = 1, .ticks = 10 },
        .{ .frame = 0, .ticks = 6 }, .{ .frame = 3, .ticks = 1 },
    } };
    pub const haul: Pose = .{ .body = art_form_vampire.body(.haul), .beats = &.{
        .{ .frame = 1, .ticks = 8 },  .{ .frame = 2, .ticks = 12 }, .{ .frame = 3, .ticks = 8 },
        .{ .frame = 4, .ticks = 14 }, .{ .frame = 5, .ticks = 8 },  .{ .frame = 0, .ticks = 1 },
    } };
    pub const tear: Pose = .{ .body = art_form_vampire.body(.tear), .beats = &.{
        .{ .frame = 0, .ticks = 6 },  .{ .frame = 1, .ticks = 6 },  .{ .frame = 2, .ticks = 8 },
        .{ .frame = 3, .ticks = 6 },  .{ .frame = 4, .ticks = 14 }, .{ .frame = 5, .ticks = 8 },
        .{ .frame = 6, .ticks = 12 }, .{ .frame = 7, .ticks = 1 },
    } };
    // held past the press the loop turns; let go too early it stands ready
    pub const reel_hold: Pose = .{
        .body = art_form_vampire.body(.reel),
        .beats = &.{
            .{ .frame = 0, .ticks = 14 }, .{ .frame = 1, .ticks = 6 }, .{ .frame = 2, .ticks = 6 },
        },
        .loops = 2,
    };
    pub const reel: Pose = .{ .body = art_form_vampire.body(.reel), .beats = &.{
        .{ .frame = 0, .ticks = 4 }, .{ .frame = 1, .ticks = 5 },  .{ .frame = 2, .ticks = 5 },
        .{ .frame = 3, .ticks = 6 }, .{ .frame = 4, .ticks = 22 }, .{ .frame = 0, .ticks = 1 },
    } };
    // Shadow (its strips' frames): the beckon, the point, ready; the hold hunched, then knelt
    pub const jaws: Pose = .{
        .body = art_form_vampire.body(.jaws),
        .frames = still,
        .beats = &.{ held_for(0, 8), held_for(1, 20), held_for(2, 1) },
    };
    pub const jaws_hold: Pose = .{
        .body = art_form_vampire.body(.jaws_hold),
        .frames = still,
        .beats = &.{ held_for(0, 14), held_for(1, 1) },
    };
    pub const jaws_end: Pose = .{
        .body = art_form_vampire.body(.jaws_hold),
        .frames = still,
        .beats = &.{ held_for(1, 4), held_for(2, 1) },
    };
    // the coat unfurled (the same in both), then held through the gather, or struck, the coat
    // tossed, worn again and set straight
    const unfurl = [_]SheetStrip.Beat{
        held_for(0, 4), held_for(1, 2), held_for(2, 4), held_for(3, 2), held_for(4, 8),
    };
    pub const wings: Pose = .{
        .body = art_form_vampire.body(.wings),
        .beats = &(unfurl ++ .{ held_for(5, 2), held_for(6, 6), held_for(7, 1) }),
    };
    pub const stroke: Pose = .{
        .body = art_form_vampire.body(.wings),
        .beats = &(unfurl ++ .{
            held_for(8, 2),  held_for(9, 4),  held_for(10, 4), held_for(1, 6),
            held_for(11, 6), held_for(12, 4), held_for(13, 4), held_for(14, 6),
            held_for(15, 4), held_for(16, 1),
        }),
    };
    // the stroke that springs him off, gone (view/form/vampire/shadow.zig), risen out of the hole
    pub const abyss: Pose = .{
        .body = art_form_vampire.body(.wings),
        .beats = &.{ held_for(8, 2), held_for(9, 4), held_for(17, 52), held_for(18, 1) },
    };
    // Bloodslash (its strips' frames): the hand raised and cut down, drawn back, cut and hurled
    pub const blood_sword: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(0, 8), held_for(1, 10), held_for(4, 1) },
    };
    pub const blood_sword_back: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(2, 7), held_for(1, 6), held_for(3, 9), held_for(4, 1) },
    };
    pub const blood_cleave: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(2, 3), held_for(0, 8), held_for(3, 16), held_for(4, 1) },
    };
    // his hands never rest while the storm goes on
    pub const blood_storm: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{
            held_for(1, 5), held_for(2, 4), held_for(3, 5), held_for(0, 4),
        },
        .loops = 4,
    };
    pub const blood_last: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(0, 6), held_for(1, 14), held_for(4, 1) },
    };
    pub const forge: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(0, 12), held_for(4, 1) },
    };
    pub const forge_throw: Pose = .{
        .body = art_form_vampire.body(.sword),
        .beats = &.{ held_for(3, 20), held_for(4, 1) },
    };
    pub const whirl_blades: Pose = .{
        .body = art_form_vampire.body(.whirl),
        .beats = &.{ held_for(0, 20), held_for(1, 32), held_for(4, 1) },
    };
    pub const whirl_hold: Pose = .{
        .body = art_form_vampire.body(.whirl),
        .beats = &.{ held_for(0, 16), held_for(2, 16) },
        .loops = 2,
    };
    pub const whirl_shot: Pose = .{
        .body = art_form_vampire.body(.whirl),
        .beats = &.{ held_for(3, 14), held_for(4, 1) },
    };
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
    @setEvalBranchQuota(4000);
    for (std.enums.values(combat.Motion)) |m| {
        const p = poses.get(m);
        for (p.frames[1..], 0..) |f, k| {
            if (f < p.frames[k]) @compileError(@tagName(m) ++ ": its frames step back");
        }
        for (p.body.values) |strip| if (p.frames[combat.phases - 1] >= strip.frames)
            @compileError(@tagName(m) ++ ": a phase past its strip's frames");
        for (p.beats) |beat| for (p.body.values) |strip| if (beat.frame >= strip.frames)
            @compileError(@tagName(m) ++ ": a beat past its strip's frames");
    }
}
