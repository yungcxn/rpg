//! the pirate's black flag: a cloth hung on his pole as a rope of ten knots, dragged, blown, swung

// step once a strip frame (two ticks), drawing only reads. the numbers are the picked strips' own
// (agent/workfiles/art/pirate/tricorn.py Flag): facing right it is that cloth, px for px
const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const cloth_px = @import("Cloth/cloth_px.zig");
const number = @import("../../../base/number.zig");

pub const knots = 10;
/// by level: the pole past his fist, the cloth along the wind, its height at the pole
pub const reach = [3]f64{ 35, 41, 45 };
pub const width = [3]f64{ 30, 33, 44 };
pub const height = [3]f64{ 13, 21, 24 };

const radians = std.math.degreesToRadians;
/// past it he was set down elsewhere, not moved
const jump_px = 60;
const swing_frames = 8;
const settle_frames = 12;
/// a frame's drag in which the picture is a blur anyway, and the frames it may stand on its head
const blur = 12;
const head_frames = 3;
/// strip frames the smear of the pole's head remembers
const way_frames = 3;

/// its level, 0 to 2
level: u2 = 0,
/// the lit part of the skull, from the jaw up
full: f64 = 0,
/// px the jaw stands open
jaw: u8 = 0,
/// strip frames its hem still flares
hot: u8 = 0,
/// how much larger than its cut the wind fills it
swell: f64 = 1,
/// the skull is off it
bare: bool = false,

time: u32 = 0,
hung: bool = false,
pole: Pole = .{},
look: [2]f64 = .{ 1, 0 },
ground: f64 = 0,
/// px under the ground line it may lie
deep: f64 = shallow,
rope: [knots + 1][2]f64 = @splat(@splat(0)),
/// each knot's way in the last frame
drift: [knots + 1][2]f64 = @splat(@splat(0)),
/// degrees: each piece of the rope, and the way down across the cloth at each knot
lie: [knots]f64 = @splat(0),
down: [knots]f64 = @splat(0),
side: f64 = 1,
stretch: f64 = 0,
/// px the pole dragged its root in the last frame: over 5 it sheds
speed: f64 = 0,
ways: [way_frames]Way = @splat(.{}),
chain: Chain = .{},
/// frames it hung on the wrong side of a pole that stands
wrong: u8 = 0,
swing: Swing = .{},
/// facing us or away the picture on it is turned over where it would stand on its head, and the
/// frames it has stood so
turned: bool = false,
on_head: u8 = 0,

const Cloth = @This();

const shallow = 3;
const lying = 15;

const Pole = struct { fist: [2]f64 = .{ 0, 0 }, degrees: f64 = 0, long: f64 = 1 };
pub const Way = struct { from: Pole = .{}, to: Pole = .{}, smear: bool = false };
const Chain = struct { lean: f64 = 0, speed: f64 = 0 };

/// it swings over like a door, from where it hung to where the wind lays it; frame 0: shut
const Swing = struct {
    frame: u8 = 0,
    // along the pole and off it
    from: [knots + 1][2]f64 = @splat(@splat(0)),
    to: [knots + 1][2]f64 = @splat(@splat(0)),
    from_down: [knots]f64 = @splat(0),
    to_down: [knots]f64 = @splat(0),
    // how it hangs once over, its knots from its root
    rope: [knots + 1][2]f64 = @splat(@splat(0)),
    lie: [knots]f64 = @splat(0),
    side: f64 = 1,
};

/// where he holds it now
pub const Held = struct {
    /// world px
    fist: [2]f64,
    /// on the screen, 0 right, 90 down
    degrees: f64,
    /// how much of its length shows
    long: f64 = 1,
    /// his way, a unit vector
    look: [2]f64,
    /// world y of the line his feet stand on
    ground: f64,
    /// a blow smears now
    smear: bool = false,
    /// light3 and its flat turn: it may lie lower
    flat: bool = false,
    /// px a frame of air besides the wind
    gust: [2]f64 = .{ 0, 0 },
};

/// where the wind lays it: against his look; seen from before or behind it blows across the
/// picture too, or the skull would lie on its side
pub fn wind(look: [2]f64) [2]f64 {
    if (@abs(look[0]) >= @abs(look[1])) return .{ if (look[0] < 0) 1 else -1, 0 };
    return if (look[1] > 0) .{ 0.9, -0.26 } else .{ 0.72, 0.2 };
}

/// 1 where it flies to the left, -1 to the right: all that is not square to it turns with that
pub fn front(cloth: *const Cloth) f64 {
    return if (wind(cloth.look)[0] < 0) 1 else -1;
}

pub fn step(cloth: *Cloth, held: Held) void {
    const to: Pole = .{ .fist = held.fist, .degrees = held.degrees, .long = held.long };
    cloth.time +%= 1;
    cloth.hot -|= 1;
    cloth.look = held.look;
    cloth.ground = held.ground;
    if (cloth.hung and (@abs(cloth.pole.fist[0] - to.fist[0]) > jump_px or
        @abs(cloth.pole.fist[1] - to.fist[1]) > jump_px)) cloth.hung = false;
    if (!cloth.hung) {
        cloth.hang(to, held);
        cloth.turned = false;
    }
    const before = cloth.pole;
    if (!cloth.swing_over(to, held)) cloth.drag(to, held);
    cloth.ways = .{ cloth.ways[1], cloth.ways[2], .{
        .from = before,
        .to = to,
        .smear = held.smear and cloth.swing.frame == 0,
    } };
    cloth.turn_picture();
}

// his pole points down the field at us: hung on it truly, the skull would run on its head
fn turn_picture(cloth: *Cloth) void {
    if (@abs(cloth.look[0]) >= @abs(cloth.look[1])) {
        cloth.turned = false;
        cloth.on_head = 0;
        return;
    }
    const down = trig.sin(radians(cloth.down[2]));
    const upward = if (cloth.turned) down else -down;
    cloth.on_head = if (upward > 0.2) cloth.on_head + 1 else 0;
    if (cloth.on_head == 0 or (cloth.speed < blur and cloth.on_head < head_frames)) return;
    cloth.turned = !cloth.turned;
    cloth.on_head = 0;
}

fn hang(cloth: *Cloth, to: Pole, held: Held) void {
    const top = cloth.root(to);
    const way: f64 = if (air_of(held)[0] < 0) -1 else 1;
    const piece = width[cloth.level] / knots;
    for (&cloth.rope, 0..) |*knot, i| {
        const far = float(i) * piece;
        knot.* = .{ top[0] + way * far * 0.95, top[1] + far * 0.3 };
    }
    cloth.drift = @splat(@splat(0));
    cloth.lie = @splat(if (way < 0) 180 else 0);
    cloth.pole = to;
    cloth.ways = @splat(.{ .from = to, .to = to });
    // open_swing sets the rest of it
    cloth.swing.frame = 0;
    cloth.wrong = 0;
    cloth.hung = true;
}

// the wind at its middle strength
fn air_of(held: Held) [2]f64 {
    const blow = wind(held.look);
    return .{ blow[0] * 3.5 + held.gust[0], blow[1] * 3.5 + held.gust[1] };
}

fn root(cloth: *const Cloth, pole: Pole) [2]f64 {
    const far = reach[cloth.level] - 0.5 - cloth.tall() / 2;
    return cyborg_ink.polar(pole.fist, pole.degrees, far * pole.long);
}

fn tall(cloth: *const Cloth) f64 {
    return height[cloth.level] * cloth.swell;
}

// the pole's own way cut into small steps: in each the knots go by the air and their last speed,
// then are laid out again from the pole at a knot's length
fn drag(cloth: *Cloth, to: Pole, held: Held) void {
    const last = cloth.pole;
    const turn = wrap(to.degrees - last.degrees);
    const way = trig.hypot(to.fist[0] - last.fist[0], to.fist[1] - last.fist[1]);
    const steps = std.math.clamp(number.half_even(@abs(turn) / 7 + way / 4), 2, 16);
    const from = cloth.root(last);
    const until = cloth.root(to);
    const calm = trig.hypot(until[0] - from[0], until[1] - from[1]) < 15;
    const t: f64 = @floatFromInt(cloth.time);
    const strength = 3.5 * (1 + 0.45 * trig.sin(t * 0.11) * trig.sin(t * 0.043 + 1));
    const blow = wind(held.look);
    const air: [2]f64 = .{
        blow[0] * strength + held.gust[0],
        0.45 + 0.55 * trig.sin(t * 0.17) + blow[1] * strength + held.gust[1],
    };
    cloth.deep = cloth.depth(until, held);
    const low = held.ground +
        (if (cloth.deep < 9) shallow - cloth.tall() * 0.45 else cloth.deep);
    const start = cloth.rope;
    const piece = width[cloth.level] * cloth.swell / knots * (1 + cloth.stretch);
    var far: f64 = 0;
    var j: f64 = 1;
    while (j <= steps) : (j += 1) {
        const k = j / steps;
        const now: Pole = .{
            .fist = cyborg_ink.mix(last.fist, to.fist, k),
            .degrees = last.degrees + turn * k,
            .long = last.long + (to.long - last.long) * k,
        };
        const top = cloth.root(now);
        far += trig.hypot(top[0] - cloth.rope[0][0], top[1] - cloth.rope[0][1]);
        const lie = cloth.lie;
        cloth.lay_out(top, now.degrees, .{
            .air = air,
            .share = 1 / steps,
            .piece = piece,
            .low = low,
            .calm = calm and j == steps,
        });
        // only how it lies as the frame ends counts
        if (j < steps) cloth.lie = lie;
    }
    for (&cloth.drift, cloth.rope, start) |*drift, knot, was| drift.* = .{
        std.math.clamp(knot[0] - was[0], -7, 7),
        std.math.clamp(knot[1] - was[1], -7, 7),
    };
    cloth.speed = far;
    const pulled = if (held.smear or far > 16)
        @min(([3]f64{ 0.45, 0.6, 0.8 })[cloth.level], @max(0, far - 9) / 30)
    else
        0;
    cloth.stretch = @max(cloth.stretch * 0.55, pulled);
    const off = wrap(cloth.lie[0] - to.degrees);
    if (@abs(off) > 30 and @abs(off) < 150) cloth.side = if (off > 0) 1 else -1;
    cloth.chain.speed = 0.8 * (cloth.chain.speed - (to.fist[0] - last.fist[0]) * 0.1 -
        turn * 0.02 - cloth.chain.lean * 0.25);
    cloth.chain.lean += cloth.chain.speed;
    cloth.pole = to;
    cloth.turn_down();
}

// this side of him the field lies lower in the picture than his feet: there it hangs towards us
// as he looks away, and there a pole that points at us takes it
fn depth(cloth: *const Cloth, top: [2]f64, held: Held) f64 {
    const sideways = @abs(held.look[0]) >= @abs(held.look[1]);
    const own: f64 = if (held.flat or (!sideways and held.look[1] < 0)) lying else shallow;
    if (sideways) return own;
    return @max(own, top[1] + cloth.tall() - held.ground);
}

const Laying = struct { air: [2]f64, share: f64, piece: f64, low: f64, calm: bool };

fn lay_out(cloth: *Cloth, top: [2]f64, pole_degrees: f64, how: Laying) void {
    var before: ?f64 = null;
    cloth.rope[0] = top;
    for (1..knots + 1) |i| {
        const k = float(i) / knots;
        const was = cloth.rope[i];
        const last = cloth.rope[i - 1];
        const drift = cloth.drift[i];
        const x = was[0] + (how.air[0] * (0.55 + 0.45 * k) + drift[0] * 0.45) * how.share;
        const y = was[1] + (how.air[1] * (1 + k * 0.5) + drift[1] * 0.45) * how.share;
        var degrees = std.math.radiansToDegrees(trig.atan2(y - last[1], x - last[0]));
        if (before) |bent| {
            degrees = bent + std.math.clamp(wrap(degrees - bent), -34, 34);
        } else {
            const off = wrap(degrees - pole_degrees);
            const way: f64 = if (off > 0) 1 else -1;
            if (@abs(off) < 24) degrees = pole_degrees + 24 * way;
            if (@abs(off) > 158) degrees = pole_degrees + 158 * way;
        }
        const lie = &cloth.lie[i - 1];
        if (how.calm) degrees = lie.* + std.math.clamp(wrap(degrees - lie.*), -28, 28);
        before = degrees;
        lie.* = degrees;
        const next = cyborg_ink.polar(last, degrees, how.piece);
        cloth.rope[i] = .{ next[0], @min(next[1], how.low) };
    }
}

// from the pole's own way to square on the rope, never folded sharper than the cloth can
fn turn_down(cloth: *Cloth) void {
    cloth.down[0] = cloth.pole.degrees + 180;
    for (cloth.down[1..], cloth.down[0 .. knots - 1], cloth.lie[0 .. knots - 1]) |
        *down,
        above,
        lie,
    | down.* = above + std.math.clamp(wrap(lie + 90 * cloth.side - above), -38, 38);
}

// after a blow it may hang on the wrong side of its pole: once that stands it swings over, the
// tip last. true: this frame is the swing's
fn swing_over(cloth: *Cloth, to: Pole, held: Held) bool {
    const top = cloth.root(to);
    const along: [2]f64 = .{ trig.cos(radians(to.degrees)), trig.sin(radians(to.degrees)) };
    const lee: f64 = if (air_of(held)[0] > 0) 1 else -1;
    const off: [2]f64 = if (-along[1] * lee > 0)
        .{ -along[1], along[0] }
    else
        .{ along[1], -along[0] };
    const still = !held.smear and along[1] < -0.55 and
        @abs(wrap(to.degrees - cloth.pole.degrees)) < 9;
    if (cloth.swing.frame == 0) {
        var least: f64 = std.math.inf(f64);
        for (cloth.rope[1..5]) |knot|
            least = @min(least, (knot[0] - top[0]) * off[0] + (knot[1] - top[1]) * off[1]);
        cloth.wrong = if (still and least < -1.5) cloth.wrong + 1 else 0;
        if (cloth.wrong < 2) return false;
        cloth.open_swing(to, held, along, off);
    }
    if (!still) {
        cloth.swing.frame = 0;
        cloth.wrong = 0;
        return false;
    }
    const swing = &cloth.swing;
    swing.frame += 1;
    const k = @as(f64, @floatFromInt(swing.frame)) / swing_frames;
    var eased: [knots + 1]f64 = undefined;
    for (&eased, &cloth.rope, swing.from, swing.to, 0..) |*share, *knot, from, until, i| {
        const down_it = float(i) / knots;
        share.* = smooth(k * 1.55 - 0.55 * down_it);
        const laid = cyborg_ink.mix(from, until, share.*);
        const u = laid[0] + 3 * trig.sin(share.* * std.math.pi) * down_it;
        knot.* = .{
            top[0] + u * along[0] + laid[1] * off[0],
            top[1] + u * along[1] + laid[1] * off[1],
        };
    }
    cloth.drift = @splat(.{ off[0] * 4 * (1 - k), 0 });
    cloth.down[0] = to.degrees + 180;
    for (cloth.down[1..], swing.from_down[1..], swing.to_down[1..], eased[1..knots]) |
        *down,
        from,
        until,
        share,
    | {
        const settled = share > 0.75 or share < 0.15;
        down.* = if (settled) from + wrap(until - from) * share else to.degrees + 180;
    }
    cloth.pole = to;
    cloth.speed = 12;
    cloth.chain.lean *= 0.8;
    if (swing.frame < swing_frames) return true;
    for (&cloth.rope, swing.rope) |*knot, from_root|
        knot.* = .{ top[0] + from_root[0], top[1] + from_root[1] };
    cloth.lie = swing.lie;
    cloth.side = swing.side;
    cloth.drift = @splat(@splat(0));
    cloth.wrong = 0;
    swing.frame = 0;
    cloth.turn_down();
    return true;
}

// where it will hang: a second cloth on the same pole, left to the wind
fn open_swing(cloth: *Cloth, to: Pole, held: Held, along: [2]f64, off: [2]f64) void {
    // hang sets the rest: a copy of the whole costs more than what is read
    var calm: Cloth = undefined;
    calm.level = cloth.level;
    calm.swell = cloth.swell;
    calm.time = cloth.time;
    calm.side = cloth.side;
    calm.stretch = cloth.stretch;
    calm.chain = cloth.chain;
    calm.hang(to, held);
    var at_rest = held;
    at_rest.smear = false;
    for (0..settle_frames) |_| calm.drag(to, at_rest);
    const swing = &cloth.swing;
    swing.from_down = cloth.down;
    swing.to_down = calm.down;
    swing.lie = calm.lie;
    swing.side = calm.side;
    for (cloth.rope, calm.rope, 0..) |own, other, i| {
        const a: [2]f64 = .{ own[0] - cloth.rope[0][0], own[1] - cloth.rope[0][1] };
        const b: [2]f64 = .{ other[0] - calm.rope[0][0], other[1] - calm.rope[0][1] };
        swing.from[i] = .{ a[0] * along[0] + a[1] * along[1], a[0] * off[0] + a[1] * off[1] };
        swing.to[i] = .{ b[0] * along[0] + b[1] * along[1], b[0] * off[0] + b[1] * off[1] };
        swing.rope[i] = b;
    }
    cloth.stretch = 0;
}

/// a place on it: `k` from the pole to the tip, `j` -0.5 its upper hem, 0.5 the lower
pub fn at(cloth: *const Cloth, k: f64, j: f64) [2]f64 {
    const column = cloth.column_at(k);
    const off = column.high * j;
    return .{ column.at[0] + column.across[0] * off, column.at[1] + column.across[1] * off };
}

/// the way the cloth goes there, px a frame
pub fn hem_speed(cloth: *const Cloth, k: f64) [2]f64 {
    const knot: usize = @intFromFloat(std.math.clamp(k * knots, 0, knots));
    return cloth.drift[knot];
}

/// a place on the pole, `past` px over its shaft's end: 4 its head's tip
pub fn pole_end(cloth: *const Cloth, past: f64) [2]f64 {
    const pole = cloth.pole;
    return cyborg_ink.polar(pole.fist, pole.degrees, (reach[cloth.level] + past) * pole.long);
}

/// one line across it: its middle, the way down it, its height there
pub const Column = struct { at: [2]f64, across: [2]f64, high: f64 };

pub fn column_at(cloth: *const Cloth, k: f64) Column {
    const piece: usize = @intFromFloat(std.math.clamp(k * knots, 0, knots - 1));
    const u = k * knots - float(piece);
    const next = cloth.down[@min(knots - 1, piece + 1)];
    const own = cloth.down[piece];
    const degrees = own + if (piece == knots - 1) 0 else wrap(next - own) * u;
    const short = @max(0.6, cloth.pole.long);
    const taper = switch (cloth.level) {
        0 => 1 - 0.72 * k,
        1 => 1 - 0.06 * k,
        else => 1 + 0.08 * k,
    };
    return .{
        .at = cyborg_ink.mix(cloth.rope[piece], cloth.rope[piece + 1], u),
        .across = .{ trig.cos(radians(degrees)), trig.sin(radians(degrees)) },
        .high = cloth.tall() * (short + (1 - short) * @min(1, k * 3)) * taper,
    };
}

/// the cloth with its fire and rim
pub fn draw(cloth: *const Cloth, pen: anytype) void {
    if (cloth.hung) cloth_px.draw_cloth(pen, cloth);
}

/// level 3: the chain that hangs under it, before him
pub fn draw_chain(cloth: *const Cloth, pen: anytype) void {
    if (cloth.hung and cloth.level == 2) cloth_px.draw_chain(pen, cloth);
}

/// the signed turn, -180 to 180
pub fn wrap(degrees: f64) f64 {
    return degrees - 360 * @floor((degrees + 180) / 360);
}

fn smooth(x: f64) f64 {
    const k = std.math.clamp(x, 0, 1);
    return k * k * (3 - 2 * k);
}

fn float(i: usize) f64 {
    return @floatFromInt(i);
}

// the cast from rest, back over the shoulder, ahead, up again: the pole's angle a frame
fn swung(cloth: *Cloth, look: [2]f64, n: usize) void {
    const cut = [_]f64{
        -76, -88, -100, -112, -122, -130, -132, -93, -53, -14, -12,
        -10, -9,  -8,   -12,  -20,  -30,  -42,  -53, -61, -65,
    };
    const degrees = if (n < 20 or n >= 20 + cut.len) -66 else cut[n - 20];
    const side: f64 = if (look[0] < 0) -1 else 1;
    cloth.step(.{
        .fist = .{ side * 9, 95 },
        .degrees = if (side < 0) 180 - degrees else degrees,
        .look = look,
        .ground = 100,
        .smear = n >= 27 and n < 30,
    });
}

// a drawing's px as one number
const Print = struct {
    sum: *u64,

    pub fn put(print: Print, x: f64, y: f64, color: palette.Color) void {
        const spot: [2]i64 = .{ @intFromFloat(x), @intFromFloat(y) };
        print.sum.* +%= std.hash.Wyhash.hash(@backingInt(color), std.mem.asBytes(&spot));
    }
};

test "cloth: the picked strips' cloth, px for px, through a blow at every level" {
    // taken where 0 px of 2939 frames were off the strips' own (agent/scratch/pirate/flag/cloth)
    const strips = [3]u64{
        7344877188399423747,
        17940649513499988750,
        9348682035813833552,
    };
    var sums: [3]u64 = @splat(0);
    for (&sums, 0..) |*sum, level| {
        var cloth: Cloth = .{ .level = @intCast(level), .full = 1 };
        for (0..50) |n| {
            cloth.swung(.{ 1, 0 }, n);
            cloth.draw(Print{ .sum = sum });
            cloth.draw_chain(Print{ .sum = sum });
        }
    }
    try std.testing.expectEqual(strips, sums);
}

test "cloth: to the left it is mirrored, px for px" {
    const side = 200;
    const Canvas = struct {
        px: [2 * side][2 * side]palette.Color = @splat(@splat(.clear)),
        mirror: f64,

        pub fn put(canvas: *@This(), x: f64, y: f64, color: palette.Color) void {
            const column: usize = @intFromFloat(x * canvas.mirror + side);
            canvas.px[@intFromFloat(y + side)][column] = color;
        }
    };
    for (0..3) |level| {
        var right: Cloth = .{ .level = @intCast(level), .full = 1 };
        var left = right;
        var off: usize = 0;
        for (0..50) |n| {
            right.swung(.{ 1, 0 }, n);
            left.swung(.{ -1, 0 }, n);
            var a: Canvas = .{ .mirror = 1 };
            var b: Canvas = .{ .mirror = -1 };
            right.draw(&a);
            left.draw(&b);
            right.draw_chain(&a);
            left.draw_chain(&b);
            for (a.px, b.px) |own, other| for (own, other) |c, d| {
                off += @intFromBool(c != d);
            };
        }
        try std.testing.expectEqual(0, off);
    }
}

test "cloth: a blow leaves it on the wrong side, it swings over and hangs behind him" {
    var cloth: Cloth = .{ .level = 2 };
    var swinging: usize = 0;
    for (0..70) |n| {
        cloth.swung(.{ 1, 0 }, n);
        swinging += @intFromBool(cloth.swing.frame > 0);
        for (cloth.rope) |knot| try std.testing.expect(knot[1] <= 100 + lying);
    }
    try std.testing.expectEqual(swing_frames - 1, swinging);
    try std.testing.expect(cloth.at(0.5, 0)[0] < cloth.at(0, 0)[0] - 15);
}

test "cloth: the skull never runs on its head as he looks down or up, set down elsewhere it hangs" {
    for ([_][2]f64{ .{ 0, 1 }, .{ 0, -1 } }) |look| for ([_]f64{ 90, -90 }) |degrees| {
        var cloth: Cloth = .{ .level = 1 };
        for (0..40) |_| cloth.step(.{
            .fist = .{ 0, 90 },
            .degrees = degrees,
            .look = look,
            .ground = 100,
        });
        const down = trig.sin(radians(cloth.down[2]));
        try std.testing.expect((if (cloth.turned) -down else down) > -0.2);
        cloth.step(.{ .fist = .{ 300, 90 }, .degrees = -90, .look = look, .ground = 100 });
        try std.testing.expect(@abs(cloth.at(1, 0)[0] - 300) < 40);
        try std.testing.expectEqual(0, cloth.ways[0].from.fist[0] - cloth.ways[0].to.fist[0]);
    };
}
