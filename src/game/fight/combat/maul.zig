//! Boulderhead, the maul: placeholder moves on the sword's timing until its lane

const Class = @import("../combat.zig").Class;

// a chain of two, armored while the stone comes down
pub const class: Class = .{ .lights = 2, .armor = true };
pub const moves = .{
    .light1 = .{ .motion = .maul_swing, .reach = 22, .sweep = 32 },
    .light2 = .{
        .windup = 9,
        .active = 7,
        .recover = 18,
        .motion = .maul_back,
        .damage = 2,
        .reach = 22,
        .sweep = 34,
        .chain_from = 16,
        .cancel_from = 22,
    },
    .heavy = .{ .motion = .maul_slam, .reach = 24, .sweep = 34 },
    .heavy2 = .{ .motion = .maul_spin, .reach = 24, .sweep = 40 },
    .charge = .{ .motion = .maul_slam },
    .charged = .{ .motion = .maul_slam, .reach = 28, .sweep = 40 },
    .roll_attack = .{ .motion = .maul_swing },
    .sprint_attack = .{ .motion = .maul_slam },
    .riposte = .{ .motion = .maul_slam },
};
