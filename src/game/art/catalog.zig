//! the art files the checks walk by name: the sprites the grades score, then the rest

pub const sprites = .{
    .{ "mob", @import("mob.zig") },
    .{ "crab", @import("mob/crab.zig") },
    .{ "collie", @import("mob/collie.zig") },
    .{ "banger", @import("mob/banger.zig") },
    .{ "pigeonhole", @import("mob/pigeonhole.zig") },
    .{ "tripod", @import("mob/tripod.zig") },
    .{ "kite", @import("mob/kite.zig") },
    .{ "player", @import("player.zig") },
    .{ "wolf", @import("form/wolf.zig") },
    .{ "cyborg", @import("form/cyborg.zig") },
    .{ "vampire", @import("form/vampire.zig") },
    .{ "vampire.strips", @import("form/vampire/strips.zig") },
    .{ "leopard", @import("form/leopard.zig") },
    .{ "glove", @import("glove.zig") },
};

pub const scenery = .{
    .{ "ground", @import("ground.zig") },
    .{ "props", @import("prop.zig") },
    .{ "hud", @import("hud.zig") },
    .{ "fx", @import("fx.zig") },
    .{ "onlooker", @import("onlooker.zig") },
    .{ "dummy", @import("dummy.zig") },
};
