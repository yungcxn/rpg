//! Well Chain, the chain: placeholder moves on the sword's timing until its lane

const Class = @import("../combat.zig").Class;

// long sweeping arcs of the chain and its bucket hook
pub const class: Class = .{};
pub const moves = .{
    .light1 = .{ .motion = .chain_lash, .reach = 30, .sweep = 36 },
    .light2 = .{ .motion = .chain_back, .reach = 30, .sweep = 36 },
    .light3 = .{ .motion = .chain_whirl, .reach = 30, .sweep = 44 },
    .heavy = .{ .motion = .chain_cast, .reach = 34, .sweep = 20 },
    .heavy2 = .{ .motion = .chain_whirl, .reach = 30, .sweep = 44 },
    .charge = .{ .motion = .chain_reel },
    .charged = .{ .motion = .chain_reel, .reach = 36, .sweep = 24 },
    .roll_attack = .{ .motion = .chain_lash, .reach = 26, .sweep = 30 },
    .sprint_attack = .{ .motion = .chain_cast, .reach = 34, .sweep = 20 },
    .riposte = .{ .motion = .chain_lash },
};
