//! the cyborg's hot iron core: its keys, its moves by level, its bodies

const fixed = @import("engine:fixed.zig");
const combat = @import("../../combat.zig");
const BranchRow = @import("../../BranchRow.zig");
const Sounds = @import("../../Sounds.zig");
const Spray = @import("../../../fx/Spray.zig");
const Shown = @import("Shown.zig");
const art_form_cyborg_iron = @import("../../../art/form/cyborg/iron.zig");

/// the light aims, its shot kicks him back; then his front stays on the foe till the core is home;
/// the heavy sets the core in the ground, the held key holds the spark, let go he looks after it
/// which: system/weapon/Iron.zig
pub const aims: combat.Move = .light1;
pub const kicked: combat.Move = .arm_light1;
pub const thrown: combat.Move = .arm_light2;
pub const backs: combat.Move = .arm_light3;
pub const waits: combat.Move = .arm_light4;
pub const sets: combat.Move = .arm_heavy1;
pub const holds: combat.Move = .arm_heavy2;
pub const looks: combat.Move = .arm_heavy3;
pub const clicks: combat.Move = .arm_heavy4;
pub const snaps: combat.Move = .heavy2;

pub const class: combat.Class = .{
    .kind = .cyborg_arm,
    .lights = 1,
    .keys = .{
        .light = .{ .tap = aims },
        .heavy = .{ .tap = sets, .hold = holds, .let_go = looks },
    },
};

/// ticks: the shot after the press; the core into the ground, the flight back from it
pub const shot_tick = 10;
pub const set_tick = 14;
pub const flight_ticks = 30;
/// the light's kick by heat, ticks
pub const kick_ticks = [4]u16{ 14, 20, 26, 32 };

const Swing = struct {
    windup: u16,
    active: u16 = 4,
    recover: u16,
    motion: combat.Motion = .shoot,
    cast: combat.Cast = .own,
    step: i32 = 0,
    damage: u16 = 0,
    poise: u8 = 0,
    chain: ?combat.Move = null,
    chain_heavy: combat.Move = sets,
    chain_from: u16 = combat.never,
    cancel_from: u16,
    niche: combat.Niche = .{},
};
// its keys never pick these: only their link must lie in the class
const Linked = struct { chain: combat.Move };
const Moves = struct {
    roll_attack: Linked,
    sprint_attack: Linked,
    light1: Swing,
    arm_light1: Swing,
    arm_light2: Swing,
    arm_light3: Swing,
    arm_light4: Swing,
    arm_heavy1: Swing,
    arm_heavy2: Swing,
    arm_heavy3: Swing,
    arm_heavy4: Swing,
    heavy2: Swing,
};

// its system ends these: by the core coming home, by the spark's end
const long = 240;
const waiting: Swing = .{
    .windup = 0,
    .recover = long,
    .cancel_from = 4,
    .niche = .{ .walk = fixed.sub(1.2) },
};

/// per move what differs from the hedgecutter's (fight/class.zig); its harm goes by the core's
/// heat, not by the level (Iron.zig)
pub const moves: Moves = .{
    .roll_attack = .{ .chain = aims },
    .sprint_attack = .{ .chain = aims },
    // its shot goes on into the kick before any of its links open
    .light1 = .{
        .windup = shot_tick,
        .recover = 10,
        .chain = aims,
        .chain_from = shot_tick + 8,
        .cancel_from = shot_tick + 4,
    },
    .arm_light1 = .{ .windup = 0, .recover = 28, .cancel_from = 14 },
    .arm_light2 = .{ .windup = 0, .recover = 42, .cancel_from = 26 },
    .arm_light3 = waiting,
    .arm_light4 = waiting,
    .arm_heavy1 = .{
        .windup = set_tick + flight_ticks,
        .recover = 10,
        .cancel_from = set_tick + flight_ticks + 4,
    },
    .arm_heavy2 = .{ .windup = 0, .active = 8, .recover = 8, .cancel_from = 8 },
    .arm_heavy3 = .{ .windup = 0, .recover = long, .cancel_from = 4 },
    .arm_heavy4 = .{ .windup = 0, .recover = 24, .cancel_from = 14 },
    .heavy2 = .{ .windup = 0, .recover = 6, .chain = aims, .chain_from = 4, .cancel_from = 4 },
};
/// all levels alike: the level is how hot the core can get
pub const raised = null;
pub const finish = combat.Class.keeps_holds;
pub const branches: []const BranchRow = &.{};
/// its system plays them all, off what the core does
pub const sounds: Sounds = .{ .swing = .cyborg_iron_shot_1, .hit = .cyborg_iron_hit1_1 };
pub const hit_sprays = Spray.none;
/// the body each move shows (art/form/cyborg/iron.zig)
pub const bodies: []const Shown = &.{
    .{ .move = aims, .body = &art_form_cyborg_iron.aim },
    .{ .move = kicked, .body = &art_form_cyborg_iron.kicked },
    .{ .move = thrown, .body = &art_form_cyborg_iron.thrown },
    .{ .move = backs, .body = &art_form_cyborg_iron.backs },
    .{ .move = waits, .body = &art_form_cyborg_iron.waits },
    .{ .move = sets, .body = &art_form_cyborg_iron.sets },
    .{ .move = holds, .body = &art_form_cyborg_iron.holds },
    .{ .move = looks, .body = &art_form_cyborg_iron.looks },
    .{ .move = clicks, .body = &art_form_cyborg_iron.clicks },
    .{ .move = snaps, .body = &art_form_cyborg_iron.snaps },
};
