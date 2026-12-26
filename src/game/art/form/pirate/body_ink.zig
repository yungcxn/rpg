//! a body of the store drawn px by px through a pen: turned, in other colours, sunk, coming apart

const std = @import("std");
const stored = @import("../../base/stored.zig");
const body_runs = @import("engine:sheet/body_runs.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const base_sheet = @import("../../base/sheet.zig");

const Color = palette.Color;
const tile = layout.tile_px;

/// a colour for each of the 16: itself
pub const as_is: [16]Color = blk: {
    var out: [16]Color = undefined;
    for (&out, 0..) |*to, from| to.* = @fromBackingInt(@intCast(from));
    break :blk out;
};

/// a mask that keeps every px
pub const Whole = struct {
    pub fn keeps(_: Whole, _: f64, _: f64) bool {
        return true;
    }
};

/// a pen of whole px round a figure's feet, laid onto the world's `pen`
pub fn Stood(Pen: type, Mask: type) type {
    return struct {
        pen: Pen,
        /// the world's px right of and under his feet
        feet: [2]f64,
        /// turned over as the renderer turns a body: its feet stay between the same two px
        mirrored: bool = false,
        /// px he stands in the ground: what lies under its line is not seen; 0: nothing is cut, a
        /// blade may hang below his feet
        sunk: f64 = 0,
        mask: Mask,

        const Self = @This();

        pub fn put(self: Self, x: f64, y: f64, color: Color) void {
            const down = y + self.sunk;
            if (self.sunk > 0 and down > 0) return;
            if (!self.mask.keeps(x, down)) return;
            const across = if (self.mirrored) -1 - x else x;
            self.pen.put(self.feet[0] + across, self.feet[1] + down, color);
        }
    };
}

test "a body's px lie where its sprite shows them, turned too" {
    const t = std.testing;
    const pirate_crew_pack = @import("crew_pack.zig");
    const Page = struct {
        px: [96][96]Color = @splat(@splat(.clear)),

        pub fn put(page: *@This(), x: f64, y: f64, color: Color) void {
            page.px[@intFromFloat(y)][@intFromFloat(x)] = color;
        }
    };
    const table = &pirate_crew_pack.table;
    var buffer: body_runs.Rows = undefined;
    for (0..table.body.len) |frame| for ([_]bool{ false, true }) |mirrored| {
        const body = table.body[frame];
        var shown: Page = .{};
        const sprite = stored.standing(.{ 48, 70 }, body, table.foot[frame], mirrored);
        const box = base_sheet.bodies.bodies[body];
        const across = @as(usize, box.w) * tile;
        for (base_sheet.bodies.rows(body, &buffer), 0..) |run, i| for (0..tile) |x| {
            const own: Color = @fromBackingInt(@as(u4, @truncate(run >> @intCast(x * 4))));
            if (own == .clear) continue;
            const column = i % box.w * tile + x;
            const seen = if (mirrored) across - 1 - column else column;
            const y: f32 = @floatFromInt(i / box.w);
            shown.put(sprite.x + @as(f32, @floatFromInt(seen)), sprite.y + y, own);
        };
        var drawn: Page = .{};
        var px: stored.Px = undefined;
        px.read(body, table.foot[frame]);
        const pen: Stood(*Page, Whole) = .{
            .pen = &drawn,
            .feet = .{ 48, 70 },
            .mirrored = mirrored,
            .mask = .{},
        };
        px.draw(pen, &as_is, -64, 64);
        try t.expectEqual(shown.px, drawn.px);
        if (!mirrored) for (0..96) |y| for (0..96) |x| {
            const own = px.at(@as(i32, @intCast(x)) - 48, @as(i32, @intCast(y)) - 70);
            try t.expectEqual(shown.px[y][x], own);
        };
    };
}

test "sunk he ends at the ground's line, at 0 what hangs under his feet stays" {
    const t = std.testing;
    const Low = struct {
        low: f64 = -1,
        puts: usize = 0,

        pub fn put(tally: *@This(), _: f64, y: f64, _: Color) void {
            tally.low = @max(tally.low, y);
            tally.puts += 1;
        }
    };
    var tally: Low = .{};
    var pen: Stood(*Low, Whole) = .{ .pen = &tally, .feet = .{ 10, 50 }, .mask = .{} };
    pen.put(0, 3, .snow);
    try t.expectEqual(Low{ .low = 53, .puts = 1 }, tally);
    pen.sunk = 2;
    tally = .{};
    pen.put(0, -2, .snow);
    pen.put(0, -1, .snow);
    try t.expectEqual(Low{ .low = 50, .puts = 1 }, tally);
}
