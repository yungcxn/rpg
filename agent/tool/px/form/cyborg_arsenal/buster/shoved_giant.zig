//! the big foe under the hammers: folded over the sphere, driven back on its heels, up again

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const thrown_crab = @import("thrown_crab.zig");

const float = form_fx.float;
const ground = form_fx.ground;

const sheet: Rig.Spec = .{ .frame_w = 64, .center = 32, .ground = 30, .mark_dx = 0, .mark_dy = 0 };
/// the drawing's row and column it bends round
const hip = [2]f64{ 29, 20 };

pub const Look = struct {
    flash: bool = false,
    since_blow: ?usize = null,
    blows: usize = 0,
    /// the sphere is in it: it never comes quite upright
    nailed: bool = false,
    walks: ?usize = null,
};

/// degrees it hangs over the sphere, the hammer dips with it
fn folded(how: Look) f64 {
    const age = how.since_blow orelse return 0;
    const deep = 14 + 5 * float(how.blows);
    const rests: f64 = if (how.nailed) 7 else 0;
    if (age == 0) return deep * 0.55;
    if (age < 3) return deep;
    const back = @min(1, float(age - 2) / @as(f64, if (how.nailed) 4 else 22));
    return deep + (rests - deep) * back;
}

pub fn draw(c: Canvas, cast: cyborg_ideas.Cast, x: f64, how: Look) !void {
    const rig = try cast.env.rig("banger_walk", sheet);
    form_fx.shade(c, x, ground + 1, 9);
    // a leg goes back with every blow
    const braced = if (how.since_blow) |age| age < 4 else false;
    const step = how.walks orelse if (braced) how.blows % 2 * 2 + 1 else 0;
    const legs = rig.frames[step % rig.frames.len];
    const trunk = rig.frames[0];
    put(c, legs, x, how.flash, 0, .legs);
    put(c, trunk, x, how.flash, folded(how), .trunk);
}

const Part = enum { legs, trunk };
const reach = 30;

fn put(c: Canvas, rows: anytype, x: f64, flash: bool, bend: f64, part: Part) void {
    const a = std.math.degreesToRadians(-bend);
    const turned = [2]f64{ @cos(a), @sin(a) };
    const ink = @backingInt(palette.Color.ink);
    const snow = @backingInt(palette.Color.snow);
    const middle = [2]f64{ @round(x) + sheet.center - hip[0], ground - sheet.ground + hip[1] };
    var dy: f64 = -reach;
    while (dy <= reach) : (dy += 1) {
        const y = middle[1] + dy;
        if (y > ground + 1) break;
        var dx: f64 = -reach;
        while (dx <= reach) : (dx += 1) {
            const px = hip[0] - (dx * turned[0] + dy * turned[1]);
            const py = hip[1] + (dy * turned[0] - dx * turned[1]);
            if ((py < hip[1] + 1) != (part == .trunk)) continue;
            const index = if (bend == 0) plain(rows, px, py) else thrown_crab.sharp(rows, px, py);
            if (index == 0) continue;
            c.put_raw(middle[0] + dx, y, if (flash and index != ink) snow else index);
        }
    }
}

fn plain(rows: anytype, x: f64, y: f64) u8 {
    if (x < 0 or y < 0 or y >= float(rows.len) or x >= float(rows[0].len)) return 0;
    const index = rows[@intFromFloat(y)][@intFromFloat(x)];
    return if (index == art.Grid.hole) 0 else index;
}

/// what each shove leaves in the grass: the heel's rut, a wall of earth pushed up behind it
pub fn heel(c: Canvas, x: f64, age: usize, seed: usize) void {
    if (age > 40) return;
    for (0..5) |k| {
        const at = x + 3 + float(k);
        if (form_fx.noise(k, seed) * 30 < float(age) - 10) continue;
        c.put(at, ground + 1, if (k == 4) .rust else .wine);
        if (k > 2) c.put(at, ground, .rust);
    }
    kit.puff(c, x + 10, ground - 2, 2.6, age, 12, seed + 3);
    kit.clods(c, .{ x + 9, ground }, age, seed * 5 + 1, .{
        .n = 4,
        .up = 2.2,
        .lean = 1.2,
        .out = 1,
    });
}
