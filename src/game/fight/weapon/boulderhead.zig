//! Boulderhead, the maul: pendulum swings, crush, spin, drop
const engine_fixed = @import("engine:fixed.zig");
const combat = @import("../combat.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");
const BranchRow = @import("../BranchRow.zig");
// kb/design/weapons.txt Boulderhead moves

// lengths and speeds in subpixels (a tick), shares in hundredths
// subpixels a tick the stone's weight drags the player along a pendulum swing's active part
pub const drag = engine_fixed.sub(0.75);
// how far the pendulum's knock leans ahead against its sideways run (100: as much ahead)
pub const knock_ahead = 50;
// from the crush's impact every mob is shoved outward
pub const crush_radius = engine_fixed.sub(26);
// a tick the crush throws what stands around its impact
pub const crush_knock = engine_fixed.sub(5);
// the earthquake drop's crack: how far it starts back toward the player from the stone, how far
// it runs, how fast
pub const crack_back = engine_fixed.sub(6);
pub const crack_run = engine_fixed.sub(48);
pub const crack_speed = engine_fixed.sub(4);
// its rock spikes: the first along it, then one every so far, a pair either side of it every
// third spot; px wide at the foot and px tall by size (small, mid, tall: up to a third and two
// thirds of the run, then tall)
pub const spike_first = engine_fixed.sub(4);
pub const spike_every = engine_fixed.sub(5);
pub const spike_side = engine_fixed.sub(3);
pub const spike_widths = [3]i32{ 7, 9, 11 };
pub const spike_heights = [3]f32{ 12, 18, 26 };
// Millstone roll: a tick the stone rolls out (with the crack's front) and is reeled back, a tick
// it throws aside what it meets, how far it reaches round its middle on the ground
pub const roll_speed = crack_speed;
pub const reel_speed = engine_fixed.sub(6);
pub const roll_knock = engine_fixed.sub(6);
pub const roll_reach = engine_fixed.sub(7);
// how far its throw leans along the roll against the sideways throw (100: as much)
pub const roll_lean = 30;

// the swings the stone's weight carries the player along with, knocking sideways
pub fn pendulum(move: combat.Move) bool {
    return switch (move) {
        .light1, .light2, .roll_attack => true,
        else => false,
    };
}

// the heavy crushes just ahead, shoving all around the impact outward, the second heavy hauls
// the stone round in a full spin; the charged heavy drops it from high, cracking the ground ahead
pub const class: combat.Class = .{
    .lights = 2,
    .armor = true,
    .bag = true,
    .roll = combat.heavy_roll,
};
pub const finish = combat.Class.heavy_charges;
pub const branches: []const BranchRow = &.{};
pub const sounds: Sounds = .{
    .swing = .boulderhead_swing,
    .hit = .boulderhead_hit,
    .clink = .boulderhead_clink,
    .motions = .{
        .boulderhead_back = .boulderhead_back,
        .boulderhead_slam = .boulderhead_crush,
        .boulderhead_spin = .boulderhead_spin,
        .boulderhead_drop = .boulderhead_drop,
    },
    .levels = .{
        .{},
        .{ .swing = .boulder_hoop_rattle, .hit = .boulder_hoop_clang },
        .{ .swing = .boulder_mill_grind, .hit = .boulder_mill_crunch },
    },
};
// the field stone throws earth, the hoops spark and chip stone, the millstone blows flour
pub const hit_sprays: [3][]const FxSpray = .{
    &.{FxSpray.of(.clod, 5, 1.2, 1.0, 1.6)},
    &.{ FxSpray.of(.spark, 3, 1.0, 1.6, 1.2), FxSpray.of(.shard, 3, 1.2, 1.0, 1.4) },
    &.{ FxSpray.of(.tuft, 5, 1.6, 0.8, 1.0), FxSpray.of(.dust, 4, 1.4, 0.6, 0.4) },
};
pub const moves = .{
    .light1 = .{
        .windup = 11,
        .active = 8,
        .recover = 22,
        .motion = .boulderhead_swing,
        .damage = 30,
        .poise = 3,
        .reach = 30,
        .sweep = 44,
        .step = engine_fixed.sub(0.3),
        .stamina = 14,
        .knock = engine_fixed.sub(6),
        .chain_from = 26,
        .cancel_from = 32,
    },
    .light2 = .{
        .windup = 12,
        .active = 8,
        .recover = 30,
        .motion = .boulderhead_back,
        .damage = 30,
        .poise = 3,
        .reach = 30,
        .sweep = 46,
        .step = engine_fixed.sub(0.3),
        .stamina = 15,
        .knock = engine_fixed.sub(6),
        .chain_from = 30,
        .cancel_from = 36,
    },
    .heavy = .{
        .windup = 22,
        .active = 6,
        .recover = 28,
        .motion = .boulderhead_slam,
        .damage = 40,
        .poise = 8,
        .reach = 22,
        .step = engine_fixed.sub(0.6),
        .stamina = 15,
        .chain_from = 32,
        .cancel_from = 40,
        .niche = .{ .area = 14 },
    },
    .heavy2 = .{
        .windup = 16,
        .active = 12,
        .recover = 26,
        .motion = .boulderhead_spin,
        .damage = 40,
        .poise = 8,
        .reach = 0,
        .step = 0,
        .stamina = 15,
        .knock = engine_fixed.sub(6),
        .chain_from = 34,
        .cancel_from = 40,
        .niche = .{ .area = 36 },
    },
    .charge = .{ .motion = .boulderhead_drop },
    .charged = .{
        .windup = 12,
        .active = 6,
        .recover = 34,
        .motion = .boulderhead_drop,
        .damage = 50,
        .poise = 12,
        .reach = 22,
        .step = 0,
        .stamina = 18,
        .cancel_from = 44,
        .niche = .{ .area = 14 },
    },
    .roll_attack = .{
        .windup = 6,
        .active = 8,
        .recover = 22,
        .motion = .boulderhead_swing,
        .damage = 20,
        .poise = 2,
        .reach = 26,
        .sweep = 40,
        .step = engine_fixed.sub(1.2),
        .stamina = 9,
        .knock = engine_fixed.sub(4.5),
        .chain_from = 16,
        .cancel_from = 24,
    },
    .sprint_attack = .{
        .windup = 10,
        .active = 6,
        .recover = 26,
        .motion = .boulderhead_slam,
        .damage = 30,
        .poise = 6,
        .reach = 24,
        .step = engine_fixed.sub(1.6),
        .stamina = 11,
        .chain_from = 22,
        .cancel_from = 30,
        .niche = .{ .area = 14 },
    },
    .riposte = .{ .motion = .boulderhead_slam },
    .parry = .{ .motion = .boulderhead_guard },
};
