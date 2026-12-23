//! the foes as the game has them: its own frames and facings only, never a sprite turned by hand

const art = @import("art");
const hot_iron = @import("hot_iron.zig");
const kit = @import("../kit.zig");
const foe_views = @import("../auger/foe_views.zig");
const big_views = @import("big_views.zig");
const form_fx = @import("../../fx.zig");

const Pen = hot_iron.Pen;
const float = hot_iron.float;
const ground = hot_iron.ground;

const Seen = struct { middle: usize = 16, feet: usize, flip: bool = false, flash: bool = false };

fn view(pen: Pen, rows: []const []const u8, x: f64, up: f64, how: Seen) void {
    for (rows, 0..) |row, j| for (row, 0..) |letter, i| {
        const index = art.Grid.glyph_index(letter) orelse 0;
        if (index == 0 or index == art.Grid.hole) continue;
        const across = float(i) - float(how.middle);
        const y = ground - up + float(j) - float(how.feet);
        const white = how.flash and index != @backingInt(kit.Color.ink);
        const tone = if (white) @backingInt(kit.Color.snow) else index;
        pen.c.put_raw(x + if (how.flip) -across else across, y, tone);
    };
}

/// thrown: his left side, back, right side, front in turn
pub fn whirled(pen: Pen, x: f64, up: f64, quarter: usize) !void {
    switch (quarter % 4) {
        0, 2 => try kit.crab(pen.c, pen.cast, pen.t, x, .{
            .lift = up,
            .hurt = 1,
            .flip = quarter % 4 == 0,
            .floor_shade = false,
        }),
        else => {
            const rows = foe_views.crab[if (quarter % 4 == 1) 0 else 1];
            view(pen, rows, x, up, .{ .feet = rows.len - 1 });
        },
    }
}

/// the claw drawn up and back, then down ahead of it; `age` counts from the blow
pub fn jab(pen: Pen, x: f64, age: f64) !void {
    const rig = try pen.cast.env.rig("crab_jab", pen.cast.crab_idle.spec);
    const drawn_up: usize = if (age < -5) 0 else 1;
    const down: usize = if (age < 5) 2 else 3;
    const drawing = if (age < 0) drawn_up else down;
    form_fx.shade(pen.c, x, ground + 1, 7);
    try rig.put(pen.cast.env.arena, pen.c, drawing, x, ground, .{ .flip = true });
    if (age < 0 or age > 9) return;
    const claw = [2]f64{ x - 13, ground };
    kit.clods(pen.c, claw, @intFromFloat(age), 5, .{ .n = 4, .up = 1.8, .grass = true });
}

pub const Big = struct {
    flash: bool = false,
    hurt: bool = false,
    // frames since its kick came down, negative while it winds up
    blow: ?f64 = null,
    // frames since it went down on its back
    toppled: ?usize = null,
};

/// it hisses as it winds up, kicks out, and lies on its back when its guard is broken
pub fn big(pen: Pen, x: f64, how: Big) !void {
    var seen: Seen = .{ .middle = 24, .feet = 30, .flip = true, .flash = how.flash };
    form_fx.shade(pen.c, x, ground + 1, 9);
    if (how.toppled) |age| {
        seen.flip = false;
        const settles: f64 = if (age < 6) 2 else 0;
        const bounce = if (age < 3) 6 else settles;
        return view(pen, big_views.topple[(age / 5) % 2], x, bounce, seen);
    }
    if (!how.hurt) if (how.blow) |age| {
        if (age < -4) return view(pen, big_views.hiss[if (age < -8) 0 else 1], x, 0, seen);
        if (age < 0) return view(pen, big_views.shove[0], x, 0, seen);
        if (age < 9) return view(pen, big_views.shove[1], x, 0, seen);
    };
    try kit.banger(pen.c, pen.cast, pen.t, x, .{
        .flash = how.flash,
        .hurt = if (how.hurt) 0 else null,
    });
}
