//! the blade engine: a look's blade, smear, thrust band and outline in a pose; rakes, glints

const std = @import("std");
const Grid = @import("../Grid.zig");
const palette = @import("palette");

pub const levels = 3;

// lit: the edge faces the upper left light; tick: the frame (the hum and the blink run on it);
// hone: the recover frame, the hedge blades' edge honed bright
pub const Shade = struct { lit: bool, tick: u32, hone: bool };

pub const BladeFn = *const fn (u: f32, v: f32, c: Shade) palette.Color;

// t 0 at the tail, 1 at the head; d the depth inside the tip path (0 at its rim); len the arc
// length back from the head
pub const SmearFn = *const fn (t: f32, d: f32, len: f32, x: i32, y: i32) palette.Color;

// a curved blade's rows: a rounded centre line from `start` along u, bent by `bend` u squared
// across, each row a copy moved by a whole px, so bands stay clean at every angle
// a row's root: its colour up to `root_upto` of the length (the white hot root of a glow blade)
pub const Row = struct {
    off: i32,
    color: palette.Color,
    upto: f32 = 1,
    root: ?palette.Color = null,
    root_upto: f32 = 0,
};

pub const Stroke = struct {
    start: f32,
    len: f32,
    bend: f32,
    rows: []const Row,
    hum: ?palette.Color = null,
    blink: ?palette.Color = null,
    // a 4 point sparkle at the tip on the contact frame, its arms in this colour
    spark: ?palette.Color = null,
    // flame tongues rising off the blade, flickering per frame: body, tip
    tongues: ?[2]palette.Color = null,
};

pub const Look = struct {
    blade: BladeFn,
    // u where the blade leaves the guard: a shortened spec shortens only past it
    start: f32,
    stroke: ?Stroke = null,
    outline: palette.Color = .ink,
    // the outline on the side away from the light, one step darker than the lit side's
    rim_shadow: ?palette.Color = null,
    smear: SmearFn,
    facet: f32 = 0,
    // the thrust band: how far it runs past the point, its height
    lead: f32 = 1,
    band: f32 = 5,
    // how deep the stab band may run (a smear with teeth and cinders keeps them to its arcs)
    band_max: f32 = std.math.inf(f32),
    // a stab's flash: two lines closing on the point, their front and tail colours
    cone: ?[2]palette.Color = null,
};

pub fn sq(x: f32) f32 {
    return x * x;
}

pub fn fl(x: f32) i32 {
    return @intFromFloat(@floor(x));
}

// the frame the blade meets its target (bladespec's phases: wind up, contact, follow, ...)
const contact_frame = 1;

// dot dash dot: on 1, off 1, on 3, off 1, on 1, off 3
pub fn blink(tick: u32) bool {
    const pattern = [_]u1{ 1, 0, 1, 1, 1, 0, 1, 0, 0, 0 };
    return pattern[tick % pattern.len] == 1;
}

// FIXME: another hand rolled hash (engine Rng.zig FIXME: the one hash)
pub fn hash(x: i32, yy: i32) u32 {
    var h: u32 = @bitCast(x *% 73856093 ^ yy *% 19349663);
    h ^= h >> 13;
    h *%= 0x5bd1e995;
    h ^= h >> 15;
    return h;
}

/// where a blade is, as the spec's frame line gives it: hand and angle in grid px, the spec's
/// length over its weapon's full one (a shortened blade shortens past the guard), which side
/// its edge leads on (+1 the turning way), the frame (the hum and blink run on it), recovering
pub const Pose = struct {
    hand: [2]f64,
    deg: f64,
    scale: f32 = 1,
    edge: f32 = 1,
    frame: u32 = 0,
    hone: bool = false,
    // u the weapon shows from: a haft pointing at the viewer hides behind its hands
    from: f32 = -std.math.inf(f32),
};

/// a hand closed over a long haft: two lit px of fingers between dark creases, their shade under
pub fn fist(grid: Grid, at: [2]i32) void {
    const rows = [_][4]palette.Color{
        .{ .clear, .orange, .orange, .clear },
        .{ .wine, .orange, .orange, .wine },
        .{ .wine, .rust, .rust, .wine },
    };
    for (rows, 0..) |row, dy| for (row, 0..) |color, dx| {
        const px = [2]i32{ at[0] + @as(i32, @intCast(dx)) - 2, at[1] + @as(i32, @intCast(dy)) - 1 };
        if (color != .clear) set(grid, px, color);
    };
}

const sides = [4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

fn axes(deg: f64, edge: f32) [2][2]f32 {
    const a: f32 = @floatCast(deg * std.math.pi / 180);
    const dir = [2]f32{ @cos(a), @sin(a) };
    return .{ dir, .{ -dir[1] * edge, dir[0] * edge } };
}

/// the blade drawn over the grid: shape, stroke, outline
pub fn blade(gpa: std.mem.Allocator, grid: Grid, l: *const Look, pose: Pose) !void {
    var tmp = try layer(gpa, grid);
    const ax = axes(pose.deg, pose.edge);
    const dir = ax[0];
    const side = ax[1];
    const shade: Shade = .{ .lit = side[0] + side[1] < 0, .tick = pose.frame, .hone = pose.hone };
    const hand = [2]f32{ @floatCast(pose.hand[0]), @floatCast(pose.hand[1]) };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const dx = @as(f32, @floatFromInt(px)) - hand[0];
        const dy = @as(f32, @floatFromInt(py)) - hand[1];
        var uu = dx * dir[0] + dy * dir[1];
        const v = dx * side[0] + dy * side[1];
        if (uu < pose.from) continue;
        if (uu > l.start) uu = l.start + (uu - l.start) / pose.scale;
        if (l.stroke) |stroke| if (uu >= stroke.start) continue;
        const c = l.blade(uu, v, shade);
        if (c != .clear) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    if (l.stroke) |stroke| paint_stroke(tmp, stroke, hand, ax, pose);
    tidy(tmp);
    const lit_side: f32 = if (shade.lit) 1 else -1;
    try outline(gpa, tmp, .{ .shadow = l.rim_shadow orelse l.outline, .lit = l.outline }, .{
        .hand = hand,
        .side = side,
        .lit_side = lit_side,
    });
    if (l.stroke) |stroke| if (stroke.spark) |arm| if (pose.frame == contact_frame) {
        sparkle(tmp, stroke_tip(stroke, hand, ax, pose.scale), arm);
    };
    over(grid, tmp);
}

fn paint_stroke(tmp: Grid, stroke: Stroke, hand: [2]f32, ax: [2][2]f32, pose: Pose) void {
    const dir = ax[0];
    const side = ax[1];
    const shift: [2]i32 = if (@abs(side[0]) >= @abs(side[1]))
        .{ if (side[0] > 0) 1 else -1, 0 }
    else
        .{ 0, if (side[1] > 0) 1 else -1 };
    const len = stroke.len * pose.scale;
    var along: f32 = 0;
    while (along <= len) : (along += 0.25) {
        const bend = stroke.bend * along * along;
        const u = stroke.start + along;
        const cx: i32 = @intFromFloat(@round(hand[0] + dir[0] * u + side[0] * bend));
        const cy: i32 = @intFromFloat(@round(hand[1] + dir[1] * u + side[1] * bend));
        const share = along / len;
        for (stroke.rows) |row| {
            if (share > row.upto) continue;
            var c = if (row.root != null and share < row.root_upto) row.root.? else row.color;
            const tick: f32 = @floatFromInt(pose.frame % 16);
            if (stroke.hum) |hum| if (row.off >= 0 and @abs(along - tick) < 0.6) {
                c = hum;
            };
            const glinting = @abs(along - glint_at(len, pose.frame)) < 0.8;
            if (stroke.spark != null and row.off == 1 and glinting) c = .snow;
            if (stroke.blink) |dim| {
                const step: u32 = @intFromFloat(along / 3);
                if (row.off == 0 and !blink(pose.frame + step)) c = dim;
            }
            set(tmp, .{ cx + shift[0] * row.off, cy + shift[1] * row.off }, c);
        }
        if (stroke.tongues) |tongue| if (along > 1.5 and along < len - 1 and
            tongue_at(along, pose.frame))
        {
            const trail: i32 = if (dir[0] > 0.3) -1 else if (dir[0] < -0.3) 1 else 0;
            const body = [2]i32{ cx, cy - 2 };
            const flick = [2]i32{ cx + trail, cy - 3 };
            if (get(tmp, body) == 0) set(tmp, body, tongue[0]);
            if (get(tmp, flick) == 0 and get(tmp, body) == @backingInt(tongue[0])) {
                set(tmp, flick, tongue[1]);
            }
        };
    }
}

// the light's glint slides down the edge as the blade turns through its frames
fn glint_at(len: f32, frame: u32) f32 {
    return len * (0.25 + 0.15 * @as(f32, @floatFromInt(frame % 5)));
}

// whether a flame tongue rises off the blade at `along`, new on every frame (fire rises: the
// tongues lick up the screen whatever the blade's angle, so none ever hangs under the feet)
fn tongue_at(along: f32, frame: u32) bool {
    const slot: i32 = @intFromFloat(@floor(along / 2.5));
    return hash(slot, @intCast(frame)) % 3 == 0;
}

// a 4 point sparkle at the blade's tip: a snow centre, arms in `arm`
fn sparkle(grid: Grid, at: [2]i32, arm: palette.Color) void {
    set(grid, at, .snow);
    for (sides) |d| set(grid, .{ at[0] + d[0], at[1] + d[1] }, arm);
}

fn stroke_tip(stroke: Stroke, hand: [2]f32, ax: [2][2]f32, scale: f32) [2]i32 {
    const len = stroke.len * scale;
    const bend = stroke.bend * len * len;
    const u = stroke.start + len + 1;
    return .{
        @intFromFloat(@round(hand[0] + ax[0][0] * u + ax[1][0] * bend)),
        @intFromFloat(@round(hand[1] + ax[0][1] * u + ax[1][1] * bend)),
    };
}

/// the blade's reach from the hand at full length, px
pub fn tip(l: *const Look) f32 {
    var reach: f32 = if (l.stroke) |stroke| stroke.start + stroke.len else 0;
    var uu: f32 = 40;
    const shade: Shade = .{ .lit = true, .tick = 0, .hone = false };
    scan: while (uu > reach) : (uu -= 0.25) {
        var v: f32 = -6;
        while (v < 6) : (v += 0.25) if (l.blade(uu, v, shade) != .clear) {
            reach = uu;
            break :scan;
        };
    }
    return reach;
}

/// an arc smear over the grid: around `center` from the tail angle to the head, its rim on the
/// tip's path `radius` out; depths scaled by `thick` (1 the look's own)
pub const Arc = struct { center: [2]f32, tail: f32, head: f32, radius: f32, thick: f32 = 1 };

// FIXME: the blades' smear here and agent/tools/px/smear.zig smear are two smear
// renderers: px previews a smear the bake never draws; arc_share is the third copy of the
// angle wrap (px/smear.zig FIXME); outline below is px/grid_ops.zig outline again
pub fn smear(gpa: std.mem.Allocator, grid: Grid, l: *const Look, arc: Arc) !void {
    var tmp = try layer(gpa, grid);
    const sweep = arc.head - arc.tail;
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const x: i32 = @intCast(px);
        const yy: i32 = @intCast(py);
        const dx = @as(f32, @floatFromInt(px)) - arc.center[0];
        const dy = @as(f32, @floatFromInt(py)) - arc.center[1];
        const t = arc_share(std.math.atan2(dy, dx) * 180 / std.math.pi, arc.tail, sweep) orelse
            continue;
        var rim = arc.radius;
        if (l.facet > 0) {
            const back = (1 - t) * @abs(sweep);
            const off = @mod(back, l.facet) - l.facet / 2;
            rim = arc.radius * @cos(rad(l.facet / 2)) / @cos(rad(off));
        }
        const d = (rim - @sqrt(dx * dx + dy * dy)) / arc.thick;
        const len = (1 - t) * @abs(sweep) * std.math.pi / 180 * arc.radius;
        const c = l.smear(t, d, len, x, yy);
        if (c != .clear) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    tidy(tmp);
    over(grid, tmp);
}

fn rad(deg: f32) f32 {
    return deg * std.math.pi / 180;
}

// where an angle lies along a sweep from `tail`: 0 at the tail, 1 at the head, null outside
fn arc_share(deg: f32, tail: f32, sweep: f32) ?f32 {
    var angle = deg;
    var t = (angle - tail) / sweep;
    for (0..3) |_| {
        if (t >= 0 and t <= 1) return t;
        angle += if ((t < 0) == (sweep > 0)) 360 else -360;
        t = (angle - tail) / sweep;
    }
    return if (t >= 0 and t <= 1) t else null;
}

// the stab flash's length back from its point and how fast its lines open
const cone_px = 14;

const cone_spread = 0.42;

/// a stab's band: the look's smear laid straight along the blade from the hand to past the
/// point, its rim along the back; past the point a 1 px lead
pub fn thrust(gpa: std.mem.Allocator, grid: Grid, l: *const Look, pose: Pose) !void {
    var tmp = try layer(gpa, grid);
    const ax = axes(pose.deg, 1);
    const reach = (tip(l) - l.start) * pose.scale + l.start;
    const from: f32 = 3;
    const to = reach + l.lead;
    const half = l.band / 2;
    const hand = [2]f32{ @floatCast(pose.hand[0]), @floatCast(pose.hand[1]) };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const dx = @as(f32, @floatFromInt(px)) - hand[0];
        const dy = @as(f32, @floatFromInt(py)) - hand[1];
        const uu = dx * ax[0][0] + dy * ax[0][1];
        const v = dx * ax[1][0] + dy * ax[1][1];
        if (uu < from or uu > to) continue;
        if (l.cone) |cone| {
            const back = to - uu;
            if (back < cone_px and @abs(@abs(v) - 0.8 - back * cone_spread) < 0.5) {
                tmp.px[py * grid.w + px] = @backingInt(cone[@intFromBool(back > cone_px / 2)]);
                continue;
            }
        }
        if (l.band == 0) continue;
        if (uu > reach - 1 and @abs(v) > 0.6) continue;
        const t = @min(1, (uu - from) / (to - from) * 1.15);
        if (v + half > l.band_max) continue;
        const c = l.smear(t, v + half, to - uu, @intCast(px), @intCast(py));
        if (c != .clear) tmp.px[py * grid.w + px] = @backingInt(c);
    };
    tidy(tmp);
    over(grid, tmp);
}

pub fn layer(gpa: std.mem.Allocator, grid: Grid) !Grid {
    const px = try gpa.alloc(u8, grid.w * grid.h);
    @memset(px, 0);
    return .{ .w = grid.w, .h = grid.h, .px = px };
}

// FIXME: set and get are Grid.zig put and pixel again (and derive/cards/Canvas.zig): on Grid
// once
fn set(grid: Grid, at: [2]i32, c: palette.Color) void {
    if (at[0] < 0 or at[1] < 0 or at[0] >= grid.w or at[1] >= grid.h) return;
    grid.px[@as(usize, @intCast(at[1])) * grid.w + @as(usize, @intCast(at[0]))] = @backingInt(c);
}

fn get(grid: Grid, at: [2]i32) u8 {
    if (at[0] < 0 or at[1] < 0 or at[0] >= grid.w or at[1] >= grid.h) return 0;
    return grid.px[@as(usize, @intCast(at[1])) * grid.w + @as(usize, @intCast(at[0]))];
}

fn over(grid: Grid, top: Grid) void {
    for (grid.px, top.px) |*dest, c| if (c != 0) {
        dest.* = c;
    };
}

// a px with no 4 neighbour goes (a speck); a lone dark px inside a shape (a broken groove or
// wire) takes its right neighbour's fill
fn tidy(grid: Grid) void {
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const at = [2]i32{ @intCast(px), @intCast(py) };
        if (get(grid, at) == 0) continue;
        var any = false;
        for (sides) |d| any = any or get(grid, .{ at[0] + d[0], at[1] + d[1] }) != 0;
        if (!any) grid.px[py * grid.w + px] = 0;
    };
    for (1..grid.h -| 1) |py| for (1..grid.w -| 1) |px| {
        const here = grid.px[py * grid.w + px];
        if (!dark(here)) continue;
        var alone = true;
        for ([3]usize{ py - 1, py, py + 1 }) |ny| for ([3]usize{ px - 1, px, px + 1 }) |nx| {
            if (nx == px and ny == py) continue;
            const c = grid.px[ny * grid.w + nx];
            if (c == 0 or dark(c)) alone = false;
        };
        if (alone) grid.px[py * grid.w + px] = grid.px[py * grid.w + px + 1];
    };
}

fn dark(c: u8) bool {
    return c == @backingInt(palette.Color.navy) or c == @backingInt(palette.Color.wine) or
        c == @backingInt(palette.Color.ink);
}

const Rims = struct { shadow: palette.Color, lit: palette.Color };

// where the light falls: px whose offset from the hand along `side` has the sign of `lit_side`
const Light = struct { hand: [2]f32 = .{ 0, 0 }, side: [2]f32 = .{ 0, 0 }, lit_side: f32 = 0 };

fn outline(gpa: std.mem.Allocator, grid: Grid, rims: Rims, light: Light) !void {
    const before = try gpa.dupe(u8, grid.px);
    defer gpa.free(before);
    const old: Grid = .{ .w = grid.w, .h = grid.h, .px = before };
    for (0..grid.h) |py| for (0..grid.w) |px| {
        const at = [2]i32{ @intCast(px), @intCast(py) };
        if (get(old, at) != 0) continue;
        for (sides) |d| if (get(old, .{ at[0] + d[0], at[1] + d[1] }) != 0) {
            const dx = @as(f32, @floatFromInt(px)) - light.hand[0];
            const dy = @as(f32, @floatFromInt(py)) - light.hand[1];
            const v = (dx * light.side[0] + dy * light.side[1]) * light.lit_side;
            grid.px[py * grid.w + px] = @backingInt(if (v > 1.5) rims.lit else rims.shadow);
            break;
        };
    };
}

pub const Rake = struct {
    cx: f64,
    cy: f64,
    radius: f64,
    from: f64,
    to: f64,
    thick: f64,
    gap: f64,
    stagger: f64 = 0,
    bands: []const u8,
    erode: f64 = 0,
};

const claws = 3;

const rake_peak = 0.6;

const rake_head = 0.3;

const full_mark = 2;

pub fn rake(grid: Grid, spec: Rake) void {
    const rad_to_deg = 180.0 / std.math.pi;
    const mid = (spec.from + spec.to) / 2;
    const back = std.math.sign(spec.to - spec.from) * spec.stagger;
    for (0..claws) |claw| {
        const claw_f: f64 = @floatFromInt(claw);
        const rim = spec.radius - spec.gap * claw_f;
        const span = (spec.to - spec.from) * spec.radius / rim;
        const from = mid - back * claw_f / rim * rad_to_deg - span / 2;
        for (0..grid.h) |y| for (0..grid.w) |x| {
            const dx = @as(f64, @floatFromInt(x)) + 0.5 - spec.cx;
            const dy = @as(f64, @floatFromInt(y)) + 0.5 - spec.cy;
            const depth = rim - @sqrt(dx * dx + dy * dy);
            if (depth < 0 or depth >= spec.thick) continue;
            var angle = std.math.atan2(dy, dx) * rad_to_deg;
            while (angle < @min(from, from + span) - 180) angle += 360;
            while (angle > @max(from, from + span) + 180) angle -= 360;
            const along = (angle - from) / span;
            if (along < spec.erode or along > 1) continue;
            const eroded = (along - spec.erode) / (1 - spec.erode);
            const shape = if (eroded < rake_peak)
                @sqrt(eroded / rake_peak)
            else
                1 - (1 - rake_head) * (eroded - rake_peak) / (1 - rake_peak);
            const thickness = spec.thick * shape;
            if (depth >= thickness) continue;
            const last = spec.bands.len - 1;
            const band: usize = @intFromFloat(@floor(depth));
            const band_color = spec.bands[if (thickness < full_mark) 0 else @min(band, last)];
            const at = [2]i32{ @intCast(x), @intCast(y) };
            if (grid.pixel(at) == 0) grid.put(at, band_color);
        };
    }
}

test "rake: three parallel marks, a white core in the middle, thin ends in the rim color" {
    var px: [40 * 40]u8 = @splat(0);
    const grid: Grid = .{ .w = 40, .h = 40, .px = &px };
    const snow = @backingInt(palette.Color.snow);
    const pink = @backingInt(palette.Color.pink);
    const bands = [_]u8{ pink, snow, pink };
    rake(grid, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
    });
    var marks: usize = 0;
    var was: u8 = 0;
    var step: usize = 39;
    while (step > 4) : (step -= 1) {
        const value = px[step * 40 + step];
        if (value != 0 and was == 0) marks += 1;
        was = value;
    }
    try std.testing.expectEqual(@as(usize, claws), marks);
    try std.testing.expect(std.mem.indexOfScalar(u8, &px, snow) != null);
    var tail: [16]usize = @splat(0);
    for (0..40) |y| tail[px[y * 40 + 33]] += 1;
    try std.testing.expectEqual(@as(usize, 0), tail[snow]);
    try std.testing.expect(tail[pink] > 0);
    var faded: [40 * 40]u8 = @splat(0);
    rake(.{ .w = 40, .h = 40, .px = &faded }, .{
        .cx = 4,
        .cy = 4,
        .radius = 30,
        .from = 0,
        .to = 90,
        .thick = 2.5,
        .gap = 4,
        .bands = &bands,
        .erode = 0.5,
    });
    for (0..40) |y| try std.testing.expectEqual(@as(u8, 0), faded[y * 40 + 33]);
    try std.testing.expect(faded[33 * 40 + 4] != 0 and px[33 * 40 + 4] != 0);
}

pub fn glint(grid: Grid, at: [2]f64) void {
    const center = [2]i32{ @intFromFloat(@floor(at[0])), @intFromFloat(@floor(at[1])) };
    grid.put(center, @backingInt(palette.Color.snow));
    for ([4][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |offset| {
        grid.put(
            .{ center[0] + offset[0], center[1] + offset[1] },
            @backingInt(palette.Color.pink),
        );
    }
}

test "glint: a snow core with four pink arms" {
    var px: [5 * 5]u8 = @splat(0);
    glint(.{ .w = 5, .h = 5, .px = &px }, .{ 2.5, 2.5 });
    try std.testing.expectEqual(@as(u8, @backingInt(palette.Color.snow)), px[12]);
    for ([_]usize{ 7, 11, 13, 17 }) |index| {
        try std.testing.expectEqual(@backingInt(palette.Color.pink), px[index]);
    }
    var lit: usize = 0;
    for (px) |value| lit += @intFromBool(value != 0);
    try std.testing.expectEqual(@as(usize, 5), lit);
}
