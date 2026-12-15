//! the art files the checks walk by name: the sprites the grades score, then the rest

pub const sprites = .{
    .{ "mob", @import("mobs.zig") },
    .{ "crab", @import("mobs/crab.zig") },
    .{ "collie", @import("mobs/collie.zig") },
    .{ "banger", @import("mobs/banger.zig") },
    .{ "pigeonhole", @import("mobs/pigeonhole.zig") },
    .{ "tripod", @import("mobs/tripod.zig") },
    .{ "kite", @import("mobs/kite.zig") },
    .{ "player", @import("player.zig") },
    .{ "wolf", @import("forms/wolf.zig") },
    .{ "cyborg", @import("forms/cyborg.zig") },
    .{ "vampire", @import("forms/vampire.zig") },
    .{ "leopard", @import("forms/leopard.zig") },
};

pub const scenery = .{
    .{ "ground", @import("ground.zig") },
    .{ "props", @import("props.zig") },
    .{ "hud", @import("hud.zig") },
    .{ "fx", @import("fx.zig") },
    .{ "onlooker", @import("onlooker.zig") },
    .{ "dummy", @import("dummy.zig") },
};
