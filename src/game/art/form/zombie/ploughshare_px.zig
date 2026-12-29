//! the zombie's plough by the pen: dead wood, iron or ribs, rusted through; its rope, its strap

// the rule: plough_px and Plough.draw of agent/workfiles/art/zombie/plough.py, rusted and traces
// of ploughwheat.py, strap of game/furrow.py
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const ploughshare = @import("ploughshare.zig");
const pen = @import("hanged/pen.zig");

const Color = palette.Color;
const Lies = ploughshare.Lies;
const Turned = ploughshare.Turned;
const levels = zombie_pack.levels;

/// what it does as it is drawn: frames gone by, how far its wheel is turned (level 2)
pub const Clock = struct { frame: u32, wheel: f64 };

const Drawing = struct {
    lies: *const Lies,
    turn: Turned,
    clock: Clock,
    out: *ZombieShape,
    // a part before it is laid on the rest
    part: ZombieShape,

    fn seen(own: *const Drawing, along: f64, across: f64, up: f64) [2]f64 {
        return own.turn.seen(.{ along, across, up });
    }

    // a bent bar through places on it, `wide` px from its first to its last
    fn rod(own: *Drawing, spots: []const [3]f64, wide: [2]f64, tones: []const Color) void {
        var room: [6][2]f64 = undefined;
        for (room[0..spots.len], spots) |*to, spot| to.* = own.turn.seen(spot);
        const points = room[0..spots.len];
        const count: f64 = @floatFromInt(pen.count_on(points));
        var each: pen.Curve = .{ .points = points };
        var last = each.next().?;
        var nth: f64 = 0;
        while (each.next()) |at| : (nth += 1) {
            pen.line(&own.part, last, at, number.mix(wide[0], wide[1], nth / count), tones);
            last = at;
        }
    }

    fn lay_part(own: *Drawing) void {
        own.part.outline(.ink);
        own.out.lay(&own.part);
    }
};

/// its px round the place its share meets the ground
pub fn draw(out: *ZombieShape, lies: *const Lies, clock: Clock) void {
    var bare: ZombieShape = undefined;
    bare.clear();
    var own: Drawing = .{
        .lies = lies,
        .turn = lies.turned(),
        .clock = clock,
        .out = &bare,
        .part = undefined,
    };
    switch (lies.level) {
        0, 1 => draw_parts(&own, &wooden),
        2 => draw_parts(&own, &wheeled),
        3 => draw_parts(&own, &ribbed),
    }
    out.clear();
    rust(out, &bare, lies);
    draw_straw(out, &bare, lies.level, clock.frame);
}

/// what of it is seen as its share is in the ground
pub fn sink(out: *ZombieShape, lies: *const Lies) void {
    if (lies.sunk <= 0) return;
    const down = number.half_even(lies.sunk);
    const toward = @max(0, lies.turned().yaw[1] * 14);
    out.cut_below(2 + number.half_even(toward) - down);
    out.lower(@intFromFloat(down));
}

const Part = struct {
    /// the farther from us, the earlier it is drawn
    at: [3]f64,
    draw: *const fn (*Drawing) void,
};

fn draw_parts(own: *Drawing, comptime parts: []const Part) void {
    var order: [parts.len]u8 = undefined;
    var keys: [parts.len]f64 = undefined;
    for (parts, 0..) |*part, nth| {
        const at = own.turn.at(part.at);
        const key = at[1] + 0.02 * at[2];
        var place = nth;
        while (place > 0 and keys[place - 1] > key) : (place -= 1) {
            keys[place] = keys[place - 1];
            order[place] = order[place - 1];
        }
        keys[place] = key;
        order[place] = @intCast(nth);
    }
    for (order) |nth| {
        own.part.clear();
        parts[nth].draw(own);
        own.lay_part();
    }
}

// level 1: a split beam, a share of wrought iron
const wooden = [_]Part{
    .{ .at = .{ 9, 0, 6 }, .draw = draw_beam },
    .{ .at = .{ -6, 0, 8 }, .draw = draw_stem },
    .{ .at = .{ -7, 0.5, 14 }, .draw = draw_grip },
    .{ .at = .{ -7, 0.4, 14 }, .draw = draw_lash },
    .{ .at = .{ 3, 1, 2 }, .draw = draw_share },
    .{ .at = .{ 4, 1.4, 6 }, .draw = draw_bolt },
};

fn draw_beam(own: *Drawing) void {
    plank(own, .{ 1, 0, 6.5 }, .{ 22, 0, 9 }, 3.4, &pen.colors("suw"), 4);
    own.rod(&.{ .{ 17, 0, 10.6 }, .{ 17, 0, 6.2 } }, .{ 1.8, 1.8 }, &pen.colors("sW"));
    own.rod(&.{ .{ 19.4, 0, 10.8 }, .{ 19.4, 0, 6.6 } }, .{ 1.2, 1.2 }, &pen.colors("s"));
}
fn draw_stem(own: *Drawing) void {
    plank(own, .{ 0, 0, 4 }, .{ -9, 0, 17 }, 3, &pen.colors("suw"), 9);
}
fn draw_grip(own: *Drawing) void {
    plank(own, .{ -6.5, -5, 13.5 }, .{ -6.5, 5, 13.5 }, 2.2, &pen.colors("su"), 2);
}
fn draw_lash(own: *Drawing) void {
    own.rod(&.{ .{ -9.5, 0, 12 }, .{ -4, 0, 14.8 } }, .{ 1.4, 1.4 }, &pen.colors("su"));
}
fn draw_share(own: *Drawing) void {
    fill(&own.part, &.{
        own.seen(-3, -0.6, 6),
        own.seen(2, -2.4, 5.6),
        own.seen(10, 0, -1),
        own.seen(1, 2.4, 1),
        own.seen(-3, 0.6, 2.6),
    }, .sky);
    own.rod(&.{ .{ -2, 0.6, 5.6 }, .{ 9, 0.2, -0.6 } }, .{ 1.4, 1.4 }, &pen.colors("W"));
    own.rod(&.{ .{ -2, 1.4, 2.6 }, .{ 8, 0.4, -1 } }, .{ 1.3, 1.3 }, &pen.colors("b"));
}
fn draw_bolt(own: *Drawing) void {
    own.rod(&.{ .{ 4, 0.6, 9 }, .{ 1.5, 0.6, 4 } }, .{ 1.8, 1.8 }, &pen.colors("Wb"));
}

// split timber: flat, grain in it, its end cut square
fn plank(
    own: *Drawing,
    from: [3]f64,
    to: [3]f64,
    wide: f64,
    tones: []const Color,
    seed: u32,
) void {
    const a = own.turn.seen(from);
    const b = own.turn.seen(to);
    var whole: ZombieShape = undefined;
    whole.clear();
    pen.line(&whole, a, b, wide, tones);
    const gap = pen.far_of(a, b);
    const long = if (gap == 0) 1 else gap;
    const way = [2]f64{ (b[0] - a[0]) / long, (b[1] - a[1]) / long };
    var each = whole.drawn();
    while (each.next()) |px| {
        const x: f64 = @floatFromInt(px.x);
        const y: f64 = @floatFromInt(px.y);
        const along = (x - a[0]) * way[0] + (y - a[1]) * way[1];
        const across: i32 = @intFromFloat((x * way[1] - y * way[0]) * 1.5);
        const cut = along > long - 1.2 or along < 0.8;
        const half: i32 = @intFromFloat(along / 2);
        const veined = px.color != .sand and
            number.soft_noise(half, across + @as(i32, @intCast(seed)), seed) > 0.66;
        const grain: Color = if (veined) .wine else px.color;
        const color: Color = if (cut) .sand else grain;
        own.part.put(px.x, px.y, color);
    }
}

// a face, the px whose middle is in it
fn fill(out: *ZombieShape, points: []const [2]f64, color: Color) void {
    var least = points[0];
    var most = points[0];
    for (points[1..]) |at| for (0..2) |axis| {
        least[axis] = @min(least[axis], at[axis]);
        most[axis] = @max(most[axis], at[axis]);
    };
    var y = @floor(least[1]);
    while (y <= @ceil(most[1])) : (y += 1) {
        var x = @floor(least[0]);
        while (x <= @ceil(most[0])) : (x += 1) {
            var inside = false;
            for (points, 0..) |a, nth| {
                const b = points[if (nth == 0) points.len - 1 else nth - 1];
                if ((a[1] > y) == (b[1] > y)) continue;
                const edge = (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0] + 0.01;
                if (x < edge) inside = !inside;
            }
            if (inside) out.put(@intFromFloat(x), @intFromFloat(y), color);
        }
    }
}

// level 2: an iron plough, a wheel ahead, a plate that turns over like a wave
const wheeled = [_]Part{
    .{ .at = .{ 8, 0, 8 }, .draw = draw_iron_beam },
    .{ .at = .{ -10, -3, 11 }, .draw = draw_far_handle },
    .{ .at = .{ -10, 3, 11 }, .draw = draw_near_handle },
    .{ .at = .{ 9, 0, 4 }, .draw = draw_knife },
    .{ .at = .{ 17, 2.4, 4 }, .draw = draw_wheel },
    .{ .at = .{ 0, 3, 4 }, .draw = draw_plate },
};

fn draw_iron_beam(own: *Drawing) void {
    const spots = [_][3]f64{ .{ 25, 0, 7 }, .{ 17, 0, 10.5 }, .{ 4, 0, 10 }, .{ -7, 0, 8 } };
    own.rod(&spots, .{ 2.6, 3.4 }, &pen.colors("ybn"));
}
fn draw_far_handle(own: *Drawing) void {
    draw_handle(own, -1);
}
fn draw_near_handle(own: *Drawing) void {
    draw_handle(own, 1);
}
fn draw_handle(own: *Drawing, side: f64) void {
    const spots = [_][3]f64{ .{ -4, side, 7 }, .{ -10, 2.5 * side, 11 }, .{ -16, 4 * side, 16 } };
    own.rod(&spots, .{ 2.4, 2.2 }, &pen.colors("ruw"));
    const end = [_][3]f64{ .{ -14.5, 3.7 * side, 14.6 }, .{ -17, 4 * side, 16.4 } };
    own.rod(&end, .{ 2.4, 2.4 }, &pen.colors("Wb"));
}
fn draw_knife(own: *Drawing) void {
    const spots = [_][3]f64{ .{ 9, 0, 10 }, .{ 10, 0, 4 }, .{ 13, 0, 0 } };
    own.rod(&spots, .{ 2.6, 1.2 }, &pen.colors("Wb"));
}

const hub = [3]f64{ 17, 2, 4 };
const spokes = 4;
const rim_px = 40;
fn draw_wheel(own: *Drawing) void {
    for (0..spokes) |nth| {
        const angle = @as(f64, @floatFromInt(nth)) * std.math.pi / 2.0 + own.clock.wheel;
        const out = [2]f64{ 3.6 * trig.cos(angle), 3.6 * trig.sin(angle) };
        const end = [3]f64{ hub[0] + out[0], hub[1], hub[2] + out[1] };
        own.rod(&.{ hub, end }, .{ 1, 1 }, &pen.colors("u"));
    }
    for (rim) |px| {
        const at = own.seen(hub[0] + px.at[0], hub[1], hub[2] + px.at[1]);
        own.part.put_at(at[0], at[1], px.color);
    }
    const middle = own.turn.seen(hub);
    own.part.put_at(middle[0], middle[1], .sand);
    own.part.put_at(middle[0], number.half_even(middle[1]) + 1, .wine);
}
const RimPx = struct { at: [2]f64, color: Color };
const rim = blk: {
    var out: [rim_px]RimPx = undefined;
    for (&out, 0..) |*own, nth| {
        const angle = @as(f64, @floatFromInt(nth)) / rim_px * std.math.tau;
        const lit = angle > 1.6 and angle < 2.6;
        const dark = angle > 4.4 and angle < 6.1;
        const plain: Color = if (dark) .wine else .red;
        own.* = .{
            .at = .{ 5 * @cos(angle), 5 * @sin(angle) },
            .color = if (lit) .snow else plain,
        };
    }
    break :blk out;
};

// along, across, its lower and its upper edge
const plate = [_][4]f64{
    .{ 11, 0, -1, -0.4 }, .{ 6, 0.8, -1, 3.4 }, .{ 1, 2, -1, 7 },       .{ -4, 4, 0.6, 9.6 },
    .{ -9, 6.6, 4, 12 },  .{ -13, 9, 9, 14.5 }, .{ -15, 10.5, 13, 16 },
};
const strips = 4;
const plate_tones = [plate.len - 1][strips]Color{
    pen.colors("byyW"), pen.colors("byWy"), pen.colors("nbyW"),
    pen.colors("nbby"), pen.colors("nnby"), pen.colors("nnbW"),
};
const bulge = blk: {
    var out: [strips + 1]f64 = undefined;
    for (&out, 0..) |*own, nth| own.* = 2.2 * @sin(@as(f64, @floatFromInt(nth)) / strips * 3);
    break :blk out;
};
fn draw_plate(own: *Drawing) void {
    for (plate[0 .. plate.len - 1], plate[1..], &plate_tones) |*from, *to, *tones| {
        for (tones, 0..) |color, nth| fill(&own.part, &.{
            on_plate(own, from, nth),
            on_plate(own, to, nth),
            on_plate(own, to, nth + 1),
            on_plate(own, from, nth + 1),
        }, color);
    }
}
fn on_plate(own: *const Drawing, rib: *const [4]f64, nth: usize) [2]f64 {
    const share = @as(f64, @floatFromInt(nth)) / strips;
    return own.seen(rib[0], rib[1] + bulge[nth], number.mix(rib[2], rib[3], share));
}

// level 3: three ribs of something large on a yoke of iron
const ribbed = [_]Part{
    .{ .at = .{ 14, 0, 9 }, .draw = draw_yoke },
    .{ .at = .{ -10, -9, 8 }, .draw = draw_far_rib },
    .{ .at = .{ 0, 1, 8 }, .draw = draw_middle_rib },
    .{ .at = .{ 10, 11, 8 }, .draw = draw_near_rib },
};

fn draw_yoke(own: *Drawing) void {
    const near = [_][3]f64{ .{ 28, 0, 8 }, .{ 20, 0, 10 }, .{ 12, 14, 8 } };
    const far = [_][3]f64{ .{ 28, 0, 8 }, .{ 18, 0, 10 }, .{ -10, -14, 8 } };
    own.rod(&near, .{ 2.6, 2.6 }, &pen.colors("yb"));
    own.rod(&far, .{ 2.6, 2.6 }, &pen.colors("yb"));
}
fn draw_far_rib(own: *Drawing) void {
    draw_rib(own, 0);
}
fn draw_middle_rib(own: *Drawing) void {
    draw_rib(own, 1);
}
fn draw_near_rib(own: *Drawing) void {
    draw_rib(own, 2);
}

const rib_most = 160;
fn draw_rib(own: *Drawing, nth: usize) void {
    const aside = @as(f64, @floatFromInt(nth)) * 10 - 10;
    const now: f64 = @floatFromInt(own.clock.frame);
    const live = own.lies.live;
    // it breathes, and it opens as it cuts
    const open = live * 1.2 + 0.5 * (0.5 + 0.5 * trig.sin(now * 0.11));
    const foot = aside * 1.2;
    const across = aside * 1.4;
    const points = [_][2]f64{
        own.seen(foot + 11, across, -1),
        own.seen(foot + 4, across, 1),
        own.seen(foot - 1 - open, across, 6),
        own.seen(foot - 3 - 2 * open, across, 12),
        own.seen(foot - 1 - 3 * open, across, 18),
        own.seen(foot + 5 - 3 * open, across, 22 + open),
    };
    var way: [rib_most][2]f64 = undefined;
    var count: usize = 0;
    var each: pen.Curve = .{ .points = &points };
    while (each.next()) |at| : (count += 1) way[count] = at;
    const whole: f64 = @floatFromInt(count);
    for (way[0 .. count - 1], way[1..count], 0..) |from, to, i| {
        pen.line(&own.part, from, to, 0.8 + 4.6 * thick(i, whole), &.{.navy});
    }
    own.part.outline(.ink);
    // its back is an edge and catches the light, one that climbs in it
    const runs = number.past(now * 0.9 + @as(f64, @floatFromInt(nth)) * 13, whole + 30);
    for (way[0..count], 0..) |at, i| {
        const share = @as(f64, @floatFromInt(i));
        const wide = 0.3 + 2 * thick(i, whole);
        const from = way[i -| 2];
        const to = way[@min(count - 1, i + 2)];
        const gap = pen.far_of(from, to);
        const long = if (gap == 0) 1 else gap;
        const out = [2]f64{ (to[1] - from[1]) / long, -(to[0] - from[0]) / long };
        const lit_side = out[0] < 0 or (@abs(out[0]) < 0.2 and out[1] < 0);
        const off = if (lit_side) wide else -wide;
        if (share < whole * 0.25 or share > whole * 0.9) {
            const tip = share < whole * 0.2 or share > whole * 0.94;
            own.part.put_at(at[0], at[1], if (tip) .snow else .sky);
        }
        const i_px: i32 = @intCast(i);
        const lit = @abs(share - runs) < 5 or
            (live > 0.6 and number.soft_noise(i_px, @intCast(nth), 3) > 0.4);
        const plain: Color = if (share < whole * 0.75) .sky else .blue;
        const back = [2]f64{ at[0] + out[0] * off, at[1] + out[1] * off };
        own.part.put_at(back[0], back[1], if (lit) .snow else plain);
        if (i % 9 == 4 and share > whole * 0.25 and share < whole * 0.8) {
            const x = at[0] - out[0] * off * 0.4;
            own.part.put_at(x, at[1] - out[1] * off * 0.4, .blue);
        }
    }
}

fn thick(nth: usize, whole: f64) f64 {
    const share = 0.1 + @as(f64, @floatFromInt(nth)) / whole * 0.95;
    return trig.sin(@min(1, share) * std.math.pi);
}

// wood gone grey and split, iron rust to the core with holes in it
fn rust(out: *ZombieShape, bare: *const ZombieShape, lies: *const Lies) void {
    const golden = lies.level == 3 and lies.live > 0.5;
    var each = bare.drawn();
    while (each.next()) |px| {
        const color: Color = if (golden and px.color == .snow) .sand else eaten(px, lies.level);
        out.put(px.x, px.y, color);
    }
}

fn eaten(px: ZombieShape.Px, level: u2) Color {
    const plain = rusted[level - 1].get(px.color);
    const holed = number.noise(@divFloor(px.x, 2), @divFloor(px.y, 2), 31) > 0.86;
    const fleck = number.noise(px.x, px.y, 32);
    switch (px.color) {
        .snow => {
            if (holed) return .rust;
            return if (fleck > 0.9) .sand else plain;
        },
        .sky => {
            if (holed) return .navy;
            return if (fleck > 0.9) .orange else plain;
        },
        .blue => return if (holed) .navy else plain,
        .sand => return if (level == 1 and fleck > 0.82) .sky else plain,
        .rust => return if (level == 1 and fleck > 0.7) .rust else plain,
        .clear, .ink, .wine, .navy, .red, .green, .orange => return plain,
        .lime, .purple, .pink, .peach => return plain,
    }
}
const Rusted = std.EnumArray(Color, Color);
const rusted = blk: {
    @setEvalBranchQuota(10_000);
    break :blk [levels]Rusted{
        dress("suwWyb", "uwwouw"), dress("ybWrs", "uwouo"), dress("Wyb", "ouw"),
    };
};
fn dress(comptime from: []const u8, comptime to: *const [from.len]u8) Rusted {
    var out: Rusted = undefined;
    for (std.enums.values(Color)) |color| out.set(color, color);
    for (pen.colors(from), pen.colors(to)) |own, now| out.set(own, now);
    return out;
}

const straw_reach = 60;
// old straw hangs off what is over the grass, it stirs
fn draw_straw(out: *ZombieShape, bare: *const ZombieShape, level: u2, frame: u32) void {
    const now: f64 = @floatFromInt(frame);
    const fewest = 0.93 - 0.05 * @as(f64, @floatFromInt(level));
    var x: i32 = -straw_reach;
    while (x <= straw_reach) : (x += 1) {
        if (number.noise(x, level, 33) <= fewest) continue;
        const long = 2 + number.count_of(2 * number.noise(x, 7, 0));
        const sways = trig.sin(now * 0.1 + @as(f64, @floatFromInt(x))) * 0.35;
        var y = bare.top();
        while (y < -2) : (y += 1) {
            if (bare.at(x, y) == .clear or bare.at(x, y + 1) != .clear) continue;
            for (1..long + 1) |j| {
                const down: f64 = @floatFromInt(j);
                const aside: i32 = @intFromFloat(number.half_even(sways * down));
                const color: Color = switch (j % 3) {
                    0 => .rust,
                    1 => .orange,
                    else => .sand,
                };
                out.put(x + aside, y + @as(i32, @intCast(j)), color);
            }
        }
    }
}

/// frames before this one it leaves streaks of
pub const streaks_most = 3;
const flown = [levels][3]Color{ pen.colors("ouw"), pen.colors("suw"), pen.colors("sow") };

/// where it was `nth` frames before the oldest one kept, torn into streaks; `goes`: px from where
/// it is now, `at`: its column of the world then
pub fn draw_streak(
    out: *ZombieShape,
    was: *const ZombieShape,
    level: u2,
    nth: usize,
    goes: [2]i32,
    at: i32,
) void {
    const tones = &flown[level - 1];
    const color = switch (nth) {
        0 => tones[2],
        1 => tones[1],
        else => tones[0],
    };
    const thin = 0.62 - 0.12 * @as(f64, @floatFromInt(nth));
    var each = was.drawn();
    while (each.next()) |px| {
        if (px.color == .ink) continue;
        if (number.soft_noise(@divFloor(px.x + at, 4), px.y * 2, 5) <= thin) continue;
        out.put(px.x + goes[0], px.y + goes[1], color);
    }
}

/// one of its ropes: px it hangs through; it hums as it is drawn tight
pub const Rope = struct { strand: ploughshare.Strand, sag: f64, hums: bool, frame: u32 };

pub fn draw_rope(out: *ZombieShape, level: u2, rope: *const Rope) void {
    const count = @max(2, @as(usize, @intFromFloat(rope.strand.long * 1.4)));
    for (0..count + 1) |i| {
        const at = rope_at(rope, i, count);
        out.put_at(at[0], at[1], twist(level, i));
    }
    // the last one is thick
    if (level == 3) for (0..count + 1) |i| {
        const at = rope_at(rope, i, count);
        const x: i32 = @intFromFloat(number.half_even(at[0]));
        const y: i32 = @intFromFloat(number.half_even(at[1]));
        if (@mod(x, 3) != 0) out.put_under(x, y + 1, .navy);
    };
    out.outline(.ink);
}

fn rope_at(rope: *const Rope, i: usize, count: usize) [2]f64 {
    const step: f64 = @floatFromInt(i);
    const share = step / @as(f64, @floatFromInt(count));
    var at: [3]f64 = undefined;
    for (&at, rope.strand.from, rope.strand.to) |*own, a, b| own.* = number.mix(a, b, share);
    const now = @as(f64, @floatFromInt(rope.frame)) * 2.2;
    const shakes = if (rope.hums) trig.sin(now + step) * 0.6 else 0;
    return .{ at[0], at[1] - @max(0, at[2] - rope.sag * 4 * share * (1 - share) + shakes) };
}

// a turn of each of them
const twists = [levels][]const Color{
    &pen.colors("uuww"), &pen.colors("oouun"), &pen.colors("uuuwwn"),
};
// the tone of its `i`th px
fn twist(level: u2, i: usize) Color {
    // each length its own: no divide while it runs
    return switch (level) {
        0 => unreachable,
        inline 1, 2, 3 => |own| twists[own - 1][i % twists[own - 1].len],
    };
}

const straps = [levels][2]Color{ pen.colors("uw"), pen.colors("uw"), pen.colors("on") };

/// the rope over his shoulder into his fist; `bowed`: up between them, as from the side
pub fn draw_strap(
    out: *ZombieShape,
    level: u2,
    from: [2]f64,
    fist: [2]f64,
    bowed: bool,
) void {
    const middle = pen.mixed(from, fist, 0.5);
    const aside: f64 = if (from[0] < 0) -1 else 1;
    const bend = if (bowed)
        [2]f64{ middle[0] + 0.5, @min(from[1], fist[1]) - 0.2 }
    else
        [2]f64{ middle[0] + aside, middle[1] };
    var each: pen.Curve = .{ .points = &.{ from, bend, fist }, .steps = 6 };
    var i: usize = 0;
    while (each.next()) |at| : (i += 1) {
        out.put_at(at[0], at[1], straps[level - 1][i / 2 % 2]);
    }
    out.outline(.ink);
}
