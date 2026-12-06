//! Shears, the twin daggers: placeholder moves on the sword's timing until its lane

const Class = @import("../combat.zig").Class;

// short and close: a chain of four, two small blades crossing
pub const class: Class = .{ .lights = 4 };
pub const moves = .{
    .light1 = .{ .motion = .daggers_cross, .reach = 14, .sweep = 20 },
    .light2 = .{ .motion = .daggers_slash, .reach = 14, .sweep = 20 },
    .light3 = .{ .motion = .daggers_cross, .reach = 14, .sweep = 22 },
    .light4 = .{ .motion = .daggers_stab, .reach = 18, .sweep = 16 },
    .heavy = .{ .motion = .daggers_flurry, .reach = 16, .sweep = 22 },
    .heavy2 = .{ .motion = .daggers_flurry, .reach = 16, .sweep = 24 },
    .charge = .{ .motion = .daggers_dash },
    .charged = .{ .motion = .daggers_dash, .reach = 26, .sweep = 18 },
    .roll_attack = .{ .motion = .daggers_stab, .reach = 16, .sweep = 14 },
    .sprint_attack = .{ .motion = .daggers_dash, .reach = 18, .sweep = 16 },
    .riposte = .{ .motion = .daggers_stab },
};
