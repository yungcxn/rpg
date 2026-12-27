//! who hangs out of the glass of the zombie's old screen while he holds it, by the pen

// round the middle of the glass, y down; agent/workfiles/art/zombie/game/guest.py is the rule, its
// cases: test_guest.txt. a frame is two ticks
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const static = @import("static.zig");

const Color = palette.Color;
const deg = std.math.pi / 180.0;
/// what is as far down the ground looks nearer
const slant = 0.6;

const Bones = struct {
    upper: f64,
    fore: f64,
    wide: f64,
    hand: f64,
    head: [2]f64,
    body: [2]f64,
};
const bones = [zombie_pack.levels]Bones{
    .{
        .upper = 12,
        .fore = 12,
        .wide = 2.7,
        .hand = 4.2,
        .head = .{ 4.2, 5.4 },
        .body = .{ 4.5, 7.5 },
    },
    .{ .upper = 16, .fore = 17, .wide = 3.1, .hand = 5.2, .head = .{ 5, 6.4 }, .body = .{ 5, 9 } },
    .{ .upper = 27, .fore = 27, .wide = 4.2, .hand = 8, .head = .{ 6.8, 6.6 }, .body = .{ 8, 13 } },
};
const tones = [zombie_pack.levels][3]Color{
    .{ .snow, .snow, .green }, .{ .snow, .snow, .green }, .{ .green, .ink, .ink },
};
/// px the glass lies behind the front of the set
const behind_front = [zombie_pack.levels]f64{ 4, 7, 9 };

/// how it hangs out of the glass; a place from its middle: px of ground ahead of it, px down, px of
/// ground aside
pub const Look = struct {
    /// px its shoulder is out, degrees it leans down
    out: f64 = 0,
    way: f64 = 0,
    near: ?[3]f64 = null,
    far: ?[3]f64 = null,
    /// how far each hand is open
    near_open: f64 = 0.6,
    far_open: f64 = 0.6,
    head: f64 = 0,
    jaw: f64 = 0.3,

    /// before the first stage: a hand just behind the glass
    pub const hidden: Look = .{ .near = .{ 2, 1, 0 }, .near_open = 0.1 };

    pub fn mix(a: Look, b: Look, share: f64) Look {
        return .{
            .out = number.mix(a.out, b.out, share),
            .way = number.mix(a.way, b.way, share),
            .near = mix_place(a.near, b.near, share),
            .far = mix_place(a.far, b.far, share),
            .near_open = number.mix(a.near_open, b.near_open, share),
            .far_open = number.mix(a.far_open, b.far_open, share),
            .head = number.mix(a.head, b.head, share),
            .jaw = number.mix(a.jaw, b.jaw, share),
        };
    }

    /// that hand shuts on what stands at `place`, `share` 0 to 1
    pub fn holds(look: Look, hand: Hand, place: [3]f64, share: f64) Look {
        var out = look;
        const own = if (hand == .near) &out.near else &out.far;
        own.* = mix_place(own.* orelse .{ 2, 1, 0 }, place, share);
        (if (hand == .near) &out.near_open else &out.far_open).* = shut;
        return out;
    }
    const shut = 0.25;
};
pub const Hand = enum { near, far };

fn mix_place(a: ?[3]f64, b: ?[3]f64, share: f64) ?[3]f64 {
    if (a == null and b == null) return null;
    if (share >= 1) return b;
    const from = a orelse .{ 0, 0, 0 };
    const to = b orelse .{ 0, 0, 0 };
    var out: [3]f64 = undefined;
    for (&out, from, to) |*own, p, q| own.* = number.mix(p, q, share);
    return out;
}

/// of a clawing: from there on the hand is down and it drags itself along by it
pub const down_from = 0.4;

fn eased(share: f64) f64 {
    return share * share * (3 - 2 * share);
}

// how far ahead a hand is at `share` of its round, and how far up: ahead, down, back
fn reaches(share: f64) [2]f64 {
    if (share < 0.3) return .{ eased(share / 0.3), 1 };
    if (share < down_from) return .{ 1, 1 - (share - 0.3) / 0.1 };
    return .{ 1 - eased((share - down_from) / 0.6), 0 };
}

/// how it claws at a stage (1 to 3), `rounds` of it gone, the glass `low` px over the ground
pub fn claws(level: u2, stage: u2, rounds: f64, low: f64) Look {
    const nearest = ([zombie_pack.levels][3]f64{
        .{ 7, 0, 0 }, .{ 4, 21, 0 }, .{ 11, 27, 38 },
    })[level - 1][stage - 1];
    const first = reaches(number.past(rounds, 1));
    const second = reaches(number.past(rounds + 0.5, 1));
    const own: f64 = @floatFromInt(level);
    const goes = (6 + 2 * own) * @as(f64, if (stage == 1 and level > 1) 0.45 else 1);
    const ahead = nearest + goes * first[0];
    const up = first[1];
    const turn = rounds * std.math.tau;
    return switch (stage) {
        0 => .hidden,
        1 => .{
            .near = .{
                ahead,
                @min(low - 2, ([_]f64{ 7.5, 7.5, 10.5 })[level - 1]) - 4 * up * first[0],
                0,
            },
            .near_open = 0.3 + 0.7 * up * first[0],
        },
        2 => .{
            .out = 4,
            .way = 10,
            .near = .{ ahead, low - 2 - 13 * up * trig.sin(first[0] * std.math.pi / 2), 0 },
            .far = if (level == 2) .{ 9, 6, 0 } else .{ 12, 9, 0 },
            .near_open = 0.4 + 0.6 * up,
            .far_open = 0.35,
        },
        3 => .{
            .out = 21 + 3 * trig.sin(turn),
            .way = 4,
            .near = .{ ahead, low - 2 - 13 * up * first[0], 0 },
            .far = .{
                nearest - 13 + goes * second[0],
                low - 4 - 11 * second[1] * second[0],
                0,
            },
            .near_open = 0.4 + 0.6 * up,
            .far_open = 0.4 + 0.6 * second[1],
            .head = 1.5 * trig.sin(turn),
            .jaw = 0.7,
        },
    };
}

/// the way the glass looks on the ground: degrees, 0 to the right, 90 toward us
const Way = struct {
    cos: f64,
    sin: f64,
    /// how far it is turned out of the side view
    turned: f64,

    fn of(degrees: f64) Way {
        const sin = trig.sin(degrees * deg);
        if (@abs(sin) < 1e-9) return .{ .cos = 1, .sin = 0, .turned = 0 };
        return .{ .cos = trig.cos(degrees * deg), .sin = sin, .turned = @abs(sin) };
    }

    fn on_view(way: Way, ahead: f64, down: f64, aside: f64) [2]f64 {
        return .{
            ahead * way.cos - aside * way.sin,
            (ahead * way.sin + aside * way.cos) * slant + down,
        };
    }
};

/// px it is drawn over the set in, at `way` -20 and less under it
pub fn draw(out: *ZombieShape, level: u2, look: Look, degrees: f64, low: f64, frame: u32) void {
    const way: Way = .of(degrees);
    const own: f64 = @floatFromInt(level);
    const lean = look.way * deg;
    const now: f64 = @floatFromInt(frame);
    const sways = trig.sin(now * 0.11) * 0.6 * (0.4 + 0.1 * own);
    const body: Body = .{
        .level = level,
        .look = &look,
        .way = way,
        .shoulder = .{ trig.cos(lean) * look.out, trig.sin(lean) * look.out + sways },
        .wide = ([_]f64{ 2, 3, 6 })[level - 1] * way.turned * @min(1, look.out / 9),
        .frame = frame,
    };
    const from_front: [4]Part = .{ .trunk, .far, .near, .head };
    const from_behind: [4]Part = .{ .far, .near, .head, .trunk };
    const turned = if (way.sin > 0) from_front else from_behind;
    const order: [4]Part = if (way.turned < 0.3) .{ .far, .trunk, .near, .head } else turned;
    var whole: ZombieShape = undefined;
    whole.clear();
    for (order) |part| {
        var shape: ZombieShape = undefined;
        shape.clear();
        if (!body.draws(&shape, part)) continue;
        shape.outline(.ink);
        whole.lay(&shape);
    }
    var slipped: ZombieShape = undefined;
    slipped.clear();
    static.lines(&slipped, &whole, frame, 0, 0);
    const deepest = low + 1 + @max(0, way.sin) * slant * 60;
    const nearest = -behind_front[level - 1] - 60 * way.turned;
    var each = slipped.drawn();
    while (each.next()) |px| {
        const x: f64 = @floatFromInt(px.x);
        if (x * way.cos < nearest or @as(f64, @floatFromInt(px.y)) > deepest) continue;
        out.put(px.x, px.y, px.color);
    }
}

const Part = enum { far, trunk, near, head };

const Body = struct {
    level: u2,
    look: *const Look,
    way: Way,
    shoulder: [2]f64,
    wide: f64,
    frame: u32,

    fn draws(body: *const Body, shape: *ZombieShape, part: Part) bool {
        const look = body.look;
        const from = body.shoulder;
        const straight = 1 - body.way.turned;
        switch (part) {
            .far => {
                const hand = look.far orelse return false;
                const place = [3]f64{ from[0] + 1.5 * straight, from[1] - straight, body.wide };
                body.arm(shape, place, hand, look.far_open, 1);
            },
            .near => {
                const hand = look.near orelse return false;
                const place = [3]f64{
                    from[0] - 0.5 * straight,
                    from[1] + 1.5 * straight,
                    -body.wide,
                };
                body.arm(shape, place, hand, look.near_open, -1);
            },
            .trunk => {
                if (look.out <= 2) return false;
                body.trunk(shape);
            },
            .head => {
                if (look.out <= 5) return false;
                body.head(shape);
            },
        }
        return true;
    }

    // in the upright plane through shoulder and hand: the elbow stands up over them
    fn arm(
        body: *const Body,
        shape: *ZombieShape,
        from: [3]f64,
        to: [3]f64,
        open: f64,
        side: f64,
    ) void {
        const own = &bones[body.level - 1];
        const tone = &tones[body.level - 1];
        const a, const y, const l = from;
        const b = to[0];
        const m = to[2] + side * body.wide * 0.8;
        var z = to[1];
        const in_line = m == l;
        var far = if (in_line) @abs(b - a) else trig.hypot(b - a, m - l);
        const e: [2]f64 = if (in_line)
            .{ if (b >= a) 1 else -1, 0 }
        else
            .{ (b - a) / far, (m - l) / far };
        const sign: f64 = if (in_line and b < a) -1 else 1;
        var long = trig.hypot(far, z - y);
        const most = own.upper + own.fore - 0.5;
        if (long > most) {
            far *= most / long;
            z = y + (z - y) * (most / long);
            long = most;
        }
        const in_glass = body.look.out < 5;
        const upper = if (in_glass)
            @max(1.5, @min(own.upper, long * 1.15 + 1 - own.fore))
        else
            own.upper;
        const hand = body.way.on_view(a + e[0] * far, z, l + e[1] * far);
        const start = body.way.on_view(a, y, l);
        var elbow: ?[2]f64 = null;
        if (!(in_glass and long <= own.fore + 1)) {
            const one = joint(.{ 0, y }, .{ sign * far, z }, upper, own.fore, 1);
            const other = joint(.{ 0, y }, .{ sign * far, z }, upper, own.fore, -1);
            const bent = if (other[1] < one[1]) other else one;
            // swung out to its own side seen from the front or behind: straight up it stands there
            // like a horn
            const per = if (long == 0) 1 else long;
            const u = sign * far / per;
            const v = (z - y) / per;
            const along_line = bent[0] * u + (bent[1] - y) * v;
            const off_x = bent[0] - along_line * u;
            const off_y = bent[1] - y - along_line * v;
            const high = trig.hypot(off_x, off_y);
            const swings = outward * body.way.turned;
            const along = along_line * u + off_x * trig.cos(swings);
            const aside = high * trig.sin(swings) * side;
            elbow = body.way.on_view(
                a + e[0] * sign * along - e[1] * aside,
                y + along_line * v + off_y * trig.cos(swings),
                l + e[1] * sign * along + e[0] * aside,
            );
        }
        if (elbow) |at| limb(shape, start, at, own.wide * 1.1, own.wide * 0.85, tone);
        const wrist = elbow orelse start;
        limb(shape, wrist, hand, own.wide * 0.9, own.wide * 0.6, tone);
        if (elbow) |at| {
            const x: i32 = @intFromFloat(number.half_even(at[0]));
            const down: i32 = @intFromFloat(number.half_even(at[1]));
            shape.put(x, down, tone[0]);
            for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |off| {
                shape.put(x + off[0], down + off[1], tone[0]);
            }
        }
        fingers(shape, hand, trig.atan2(hand[1] - wrist[1], hand[0] - wrist[0]), body.level, open);
    }
    const outward = 62 * deg;

    // narrow in the glass, wide at the shoulders, its ribs across it
    fn trunk(body: *const Body, shape: *ZombieShape) void {
        const level = body.level;
        const own = &bones[level - 1];
        const tone = &tones[level - 1];
        const turned = body.way.turned;
        const to = body.shoulder;
        const bend = [3][2]f64{
            body.way.on_view(0, 0, 0),
            body.way.on_view(to[0] * 0.5, to[1] * 0.5 - body.look.out * 0.1, 0),
            body.way.on_view(to[0], to[1], 0),
        };
        var room: [160][2]f64 = undefined;
        const line = curve(&bend, &room);
        const wider = 1 + 0.3 * turned;
        for (line, 0..) |at, i| {
            const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(line.len));
            const tapers = if (share < 0.85) 1 else 1 - (share - 0.85) * 1.6;
            const wide = number.mix(own.body[0], own.body[1], share) * wider * tapers;
            const before = line[i -| 2];
            const after = line[@min(line.len - 1, i + 2)];
            const gap = trig.hypot(after[0] - before[0], after[1] - before[1]);
            const long = if (gap == 0) 1 else gap;
            var nx = -(after[1] - before[1]) / long;
            var ny = (after[0] - before[0]) / long;
            if (turned > 0) {
                // its lit side is the left one
                if (nx + ny * 0.2 > 0) {
                    nx = -nx;
                    ny = -ny;
                }
                nx = -nx;
                ny = -ny;
            }
            const rib = i / 2;
            var off = -wide / 2;
            while (off <= wide / 2) : (off += 0.5) {
                const lit: f64 = if (level < 3) 0.1 else 0.36;
                var color = tone[shade_of(off, wide, lit, 0.28)];
                if (level < 3) {
                    if (rib % 3 == 0 and i > 5 and off > -wide * 0.2 and off < wide * 0.4) {
                        color = if (off > 0) .ink else .green;
                    }
                } else if (rib % 5 == 0 and off > -wide * 0.35 and
                    off < wide * (0.1 + 0.25 * turned)) color = .green;
                shape.put_at(at[0] + nx * off, at[1] + ny * off, color);
            }
        }
    }

    // no face, only what looks; from behind not even that
    fn head(body: *const Body, shape: *ZombieShape) void {
        const wide, const high = bones[body.level - 1].head;
        const look = body.look;
        const to = body.shoulder;
        const at = body.way.on_view(to[0] + high * 1.15, to[1] - high * 0.8 + look.head, 0);
        const jaw = look.jaw + 0.15 * trig.sin(@as(f64, @floatFromInt(body.frame)) * 0.17);
        const aside: f64 = if (body.way.cos > 0.9) 0.5 else 0;
        const lids: f64 = if (jaw < 0.7) 0.6 else 1.9;
        const looks = body.way.sin > -0.3 and body.frame % 70 > 3;
        var row: f64 = -10;
        while (row <= 10) : (row += 1) {
            const drops: f64 = if (row > 0) jaw * 1.6 else 0;
            const down = row / (high + drops);
            const across = wide + 0.2 * @max(0, row / high);
            var x: f64 = -9;
            while (x <= 9) : (x += 1) {
                const far = trig.hypot(x / across, down);
                if (far > 1) continue;
                const eye = looks and row > -1.9 and row < lids and
                    @abs(@abs(x - body.way.cos - aside) - 2.8) < 1.1;
                const rim = far > 0.74 and x + row < -2;
                const bare: Color = if (rim) .green else static.hole;
                shape.put_at(at[0] + x, at[1] + row, if (eye) static.eye else bare);
            }
        }
    }
};

fn joint(a: [2]f64, b: [2]f64, upper: f64, lower: f64, turn: f64) [2]f64 {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const gap = trig.hypot(dx, dy);
    const long = if (gap == 0) 0.1 else gap;
    const d = std.math.clamp(long, @abs(upper - lower) + 0.1, upper + lower - 0.1);
    const along = (upper * upper - lower * lower + d * d) / (2 * d);
    const high = @sqrt(@max(0, upper * upper - along * along));
    return .{
        a[0] + dx / long * along - dy / long * high * turn,
        a[1] + dy / long * along + dx / long * high * turn,
    };
}

// which of three tones a px across a limb has: lit, plain, in the shade
fn shade_of(off: f64, wide: f64, lit: f64, dark: f64) u2 {
    if (off < -wide * lit) return 0;
    return if (off < wide * dark) 1 else 2;
}

// tapered, lit from the upper left
fn limb(
    shape: *ZombieShape,
    from: [2]f64,
    to: [2]f64,
    wide0: f64,
    wide1: f64,
    tone: *const [3]Color,
) void {
    const gap = trig.hypot(to[0] - from[0], to[1] - from[1]);
    const long = if (gap == 0) 1 else gap;
    const steps = @max(1, number.count_of(gap * 2));
    const ux = (to[0] - from[0]) / long;
    const uy = (to[1] - from[1]) / long;
    const across: [2]f64 = if (ux >= 0) .{ -uy, ux } else .{ uy, -ux };
    const lit: f64 = if (tone[2] == .green) 0.12 else 0.3;
    for (0..steps + 1) |i| {
        const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
        const wide = number.mix(wide0, wide1, share);
        var off = -wide / 2;
        while (off <= wide / 2) : (off += 0.5) {
            const color = tone[shade_of(off, wide, lit, 0.3)];
            shape.put_at(
                number.mix(from[0], to[0], share) + across[0] * off,
                number.mix(from[1], to[1], share) + across[1] * off,
                color,
            );
        }
    }
}

// a small palm, long fingers of two bones
fn fingers(shape: *ZombieShape, at: [2]f64, heading: f64, level: u2, open: f64) void {
    const long = bones[level - 1].hand;
    const tone = &tones[level - 1];
    const palm: f64 = if (level < 3) 1.5 * 1.5 else 2.2 * 2.2;
    var y: f64 = -2;
    while (y <= 2) : (y += 1) {
        var x: f64 = -2;
        while (x <= 2) : (x += 1) {
            if (x * x + y * y > palm) continue;
            shape.put_at(at[0] + x, at[1] + y, if (x + y < 1) tone[0] else tone[1]);
        }
    }
    const spread: []const f64 = if (level == 1) &.{
        -0.9,
        0,
        0.9,
    } else &.{ -1.05, -0.36, 0.3, 0.95 };
    for (spread) |apart| {
        const first = heading + apart * (0.3 + 0.6 * open);
        const middle = [2]f64{
            at[0] + trig.cos(first) * long * 0.55,
            at[1] + trig.sin(first) * long * 0.55,
        };
        const curls = (1.5 * (1 - open) - 0.3) * @as(f64, if (apart <= 0) 1 else -1);
        const second = first + curls;
        const tip = [2]f64{
            middle[0] + trig.cos(second) * long * 0.5,
            middle[1] + trig.sin(second) * long * 0.5,
        };
        for ([_][2][2]f64{ .{ at, middle }, .{ middle, tip } }) |bone| {
            const gap = trig.hypot(bone[1][0] - bone[0][0], bone[1][1] - bone[0][1]);
            const steps = @max(1, number.count_of(gap * 2));
            for (0..steps + 1) |i| {
                const share = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(steps));
                shape.put_at(
                    number.mix(bone[0][0], bone[1][0], share),
                    number.mix(bone[0][1], bone[1][1], share),
                    tone[0],
                );
            }
        }
        if (level == 3) shape.put_at(tip[0], tip[1], .snow);
    }
}

/// a smooth way through the points, a place every half px or so
pub fn curve(points: []const [2]f64, room: [][2]f64) []const [2]f64 {
    var n: usize = 0;
    for (0..points.len - 1) |i| {
        const a = points[i -| 1];
        const b = points[i];
        const c = points[i + 1];
        const d = points[@min(points.len - 1, i + 2)];
        const steps = @max(2, number.count_of(trig.hypot(c[0] - b[0], c[1] - b[1]) * 2));
        for (0..steps) |step| {
            if (n + 1 >= room.len) break;
            const t = @as(f64, @floatFromInt(step)) / @as(f64, @floatFromInt(steps));
            for (0..2) |axis| room[n][axis] = 0.5 * (2 * b[axis] + (c[axis] - a[axis]) * t +
                (2 * a[axis] - 5 * b[axis] + 4 * c[axis] - d[axis]) * t * t +
                (3 * b[axis] - a[axis] - 3 * c[axis] + d[axis]) * t * t * t);
            n += 1;
        }
    }
    room[n] = points[points.len - 1];
    return room[0 .. n + 1];
}

/// px of ground its shade reaches, null: it is not out far enough to throw one
pub fn shade(look: Look, low: f64) ?f64 {
    const near = if (look.near) |hand| hand[0] else 0;
    const far = if (look.far) |hand| hand[0] else 0;
    const down = if (look.near) |hand| hand[1] > low - 6 else false;
    if (look.out <= 8 and !down) return null;
    return @max(look.out, near, far);
}

test {
    _ = @import("test_guest.zig");
}
