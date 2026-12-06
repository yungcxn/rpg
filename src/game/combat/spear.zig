//! Shepherd's Reach, the spear: placeholder moves on the sword's timing until its lane

const Class = @import("../combat.zig").Class;

// long and narrow: it reaches past the sword along a thin line, its sweep pushes apart
pub const class: Class = .{};
pub const moves = .{
    .light1 = .{ .motion = .spear_jab, .reach = 26, .sweep = 16 },
    .light2 = .{ .motion = .spear_thrust, .reach = 26, .sweep = 16 },
    .light3 = .{ .motion = .spear_sweep, .reach = 26, .sweep = 30 },
    .heavy = .{ .motion = .spear_thrust, .reach = 30, .sweep = 18 },
    .heavy2 = .{ .motion = .spear_sweep, .reach = 28, .sweep = 36 },
    .charge = .{ .motion = .spear_vault },
    .charged = .{ .motion = .spear_vault, .reach = 32, .sweep = 20 },
    .roll_attack = .{ .motion = .spear_jab, .reach = 26, .sweep = 14 },
    .sprint_attack = .{ .motion = .spear_thrust, .reach = 30, .sweep = 16 },
    .riposte = .{ .motion = .spear_thrust },
};
