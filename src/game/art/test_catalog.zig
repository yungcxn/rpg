//! every strip an art file names shows art on every frame

const std = @import("std");
const engine = @import("engine");
const art_sheet = @import("base/sheet.zig");

const Strip = engine.Strip;
const sheet_rows: u8 = @intCast(art_sheet.colors.h / engine.frame.tile_px);

const files = .{
    .{ "player", @import("player.zig") },
    .{ "ground", @import("ground.zig") },
    .{ "props", @import("props.zig") },
    .{ "hud", @import("hud.zig") },
    .{ "fx", @import("fx.zig") },
    .{ "onlooker", @import("onlooker.zig") },
    .{ "dummy", @import("dummy.zig") },
    .{ "mobs", @import("mobs.zig") },
    .{ "crab", @import("mobs/crab.zig") },
    .{ "collie", @import("mobs/collie.zig") },
    .{ "banger", @import("mobs/banger.zig") },
    .{ "pigeonhole", @import("mobs/pigeonhole.zig") },
    .{ "tripod", @import("mobs/tripod.zig") },
    .{ "kite", @import("mobs/kite.zig") },
    .{ "wolf", @import("forms/wolf.zig") },
    .{ "cyborg", @import("forms/cyborg.zig") },
    .{ "vampire", @import("forms/vampire.zig") },
    .{ "leopard", @import("forms/leopard.zig") },
};

fn check_strip(path: []const u8, s: Strip) !void {
    for (0..s.frames) |f| {
        const tx = s.tx + f * s.w;
        const ty: usize = s.ty;
        if (art_sheet.block_drawn(tx, ty, s.w, @min(s.h, sheet_rows - ty))) continue;
        std.debug.print("{s}: frame {d} at {d},{d} is empty\n", .{ path, f, tx, ty });
        return error.EmptyFrame;
    }
}

fn check_catalog(comptime T: type, comptime path: []const u8) !void {
    inline for (comptime std.meta.declarations(T)) |name| {
        const v = @field(T, name);
        const V = @TypeOf(v);
        const at = path ++ "." ++ name;
        if (V == Strip) {
            try check_strip(at, v);
        } else if (V == Strip.Strips) {
            for (std.enums.values(Strip.Dir)) |d| try check_strip(at, v.get(d));
        } else if (V == std.enums.EnumArray(Strip.Arc, Strip.Strips)) {
            for (std.enums.values(Strip.Arc)) |a| for (std.enums.values(Strip.Dir)) |d| {
                try check_strip(at, v.get(a).get(d));
            };
        } else if (V == type and @typeInfo(v) == .@"struct" and v != Strip and
            v != engine.frame.Cell)
        {
            try check_catalog(v, at);
        }
    }
}

test "every strip the art files name shows art on every frame" {
    inline for (files) |file| try check_catalog(file[1], "art." ++ file[0]);
}
