//! the art files the checks walk by name: the sprites the grades score, then the rest

// the vampire's strips lie in his own pngs (form/vampire.zig tests them where the build put them)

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
