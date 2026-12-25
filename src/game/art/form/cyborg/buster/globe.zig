//! the buster's shot itself: a small burning world a stage, its crust, its colours, its bodies

const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const orbits = @import("orbits.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// the tap, then five stages
pub const stages = 6;
pub const radius = [stages]f64{ 1.7, 3.2, 3.6, 4.8, 6.4, 8.4 };
/// the stage that is no ball
pub const shard_stage = 3;
const split_stage = 5;

/// dark to white, a stage's own colours
pub const ramps = [stages][4]Color{
    .{ .rust, .orange, .sand, .snow },
    .{ .rust, .orange, .sand, .snow },
    .{ .navy, .blue, .sky, .snow },
    .{ .red, .orange, .sand, .snow },
    .{ .navy, .blue, .sky, .snow },
    .{ .purple, .red, .pink, .snow },
};

/// a stage's crust: its shadow, its light side, the glow in the cracks, the heart of a crack
pub const skins = [stages][4]Color{
    .{ .wine, .rust, .orange, .sand },
    .{ .wine, .rust, .orange, .sand },
    .{ .navy, .blue, .sky, .snow },
    .{ .wine, .red, .orange, .sand },
    .{ .navy, .blue, .sky, .snow },
    .{ .navy, .purple, .red, .pink },
};

/// how far the widest orbit runs from the middle; the grass is seen between a body and the ball
const wide_of = [stages]f64{ 0, 8, 10, 13, 14, 16.5 };
const size_of = [stages]usize{ 0, 0, 0, 1, 1, 2 };

const lights = [stages][3]Color{
    .{ .snow, .sand, .orange },
    .{ .snow, .sand, .orange },
    .{ .snow, .sky, .blue },
    .{ .snow, .sand, .orange },
    .{ .snow, .sky, .blue },
    .{ .snow, .peach, .pink },
};

/// frames since the newest body came, once it runs with the others
pub const settled = 9;

pub const Drawn = struct {
    stage: usize,
    /// one clock from the load to the hit
    t: usize,
    /// frames since the stage began
    grown: usize = settled,
    /// px a frame, along `ahead`
    speed: f64 = 0,
    ahead: [2]f64 = .{ 1, 0 },
    /// radians the crust turns a frame
    turns: f64 = 0.4,
    size: f64 = 1,
    /// nothing is drawn under it
    floor: f64,
};

/// a body a stage; the clock is one from the load to the hit, `grown` counts from the stage before
pub fn swarm(at: [2]f64, how: Drawn) orbits.Swarm {
    const stage = how.stage;
    const opened = ease.out(.cubic, @min(1, float(how.grown + 1) / 6));
    const before = if (stage < 2) wide_of[stage] else wide_of[stage - 1];
    // the splinter's middle lies behind its point
    const middle: f64 = if (stage == shard_stage) -1 else 0;
    return .{
        .at = .{ @round(at[0]) + middle * how.ahead[0], @round(at[1]) + middle * how.ahead[1] },
        .count = stage,
        .t = float(how.t),
        .wide = before + (wide_of[stage] - before) * opened,
        .newest = how.grown,
        .speed = how.speed,
        .ahead = how.ahead,
        .light = lights[stage],
        .dim = skins[stage][0],
        .size = size_of[stage],
        .floor = how.floor,
    };
}

/// a body on its way in, off its orbit
pub fn bead(pen: anytype, at: [2]f64, stage: usize) void {
    orbits.bead(pen, at, lights[stage], size_of[stage]);
}

/// the world with its bodies, behind it and before it; `way` turns what points ahead
pub fn draw(to: anytype, at: [2]f64, how: Drawn) void {
    const bodies = swarm(at, how);
    orbits.draw(to.pen, bodies, false);
    if (how.stage == shard_stage) {
        shard(to.way, at, how.t, how.size);
    } else ball(to.pen, at, how.stage, float(how.t) * how.turns, how.size);
    orbits.draw(to.pen, bodies, true);
}

const shard_front = 7;
const shard_tail = 9;
/// charge three: no ball, a splinter of a burst world, longer than high, white hot where it cuts
/// the air, cold crust and jags behind; it rolls about its length, a picture a face
const shards = [3][9]*const [17]u8{
    .{
        ".....kk..........",
        "..kkkmrkkk.......",
        "kkmrkmrroskkkk...",
        ".kmrrkmrroosswkk.",
        "..kmmrrroosswwwwk",
        ".kmrrkmroossswwk.",
        "krrmkkmmroosskk..",
        ".kkk..kkmrkkk....",
        ".........k.......",
    },
    .{
        "..kkk............",
        ".kmrrkkkkkk......",
        "..kmmrroosskkk...",
        "kkkkmrrkroosswkk.",
        "kmrrrkkmroosswwwk",
        ".kkmmrrroossswwk.",
        "...kmmrkrooskkk..",
        "..kmrkkkmrkk.....",
        "...kk....k.......",
    },
    .{
        ".......kkk.......",
        "kkk..kkmrrkkk....",
        "kmrkkmrkroossskk.",
        ".kmmrrkkmroosswwk",
        "..kkmrrrroosswwwk",
        ".kmrrmmkroossskk.",
        "kmrkkkmrrookkk...",
        ".kk...kkmrk......",
        "........kk.......",
    },
};

fn shard(way: anytype, at: [2]f64, t: usize, grown: f64) void {
    const rows = shards[t / 3 % shards.len];
    var dy: f64 = -4;
    while (dy <= 4) : (dy += 1) {
        var dx: f64 = -shard_tail;
        while (dx <= shard_front) : (dx += 1) {
            const col = @round(dx / grown) + shard_tail;
            const row = @round(dy / grown) + 4;
            if (col < 0 or col > 16 or row < 0 or row > 8) continue;
            const tone: Color = switch (rows[@intFromFloat(row)][@intFromFloat(col)]) {
                'k' => .ink,
                'm' => .wine,
                'r' => .red,
                'o' => .orange,
                's' => .sand,
                'w' => .snow,
                else => continue,
            };
            way.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

/// plates of crust round a ball, their middles as they stand now
const Crust = struct {
    middles: [plates_most][3]f64,
    count: usize,

    const plates_most = 9;

    fn of(count: usize, turn: f64) Crust {
        var out: Crust = .{ .middles = undefined, .count = count };
        for (out.middles[0..count], 0..) |*middle, k| {
            const up = 1 - 2 * (float(k) + 0.5) / float(count);
            const wide = @sqrt(1 - up * up);
            const a = float(k) * 2.4 + turn;
            const sin = trig.sin(a);
            middle.* = .{
                trig.cos(a) * wide,
                up * 0.94 - sin * wide * 0.34,
                sin * wide * 0.94 + up * 0.34,
            };
        }
        return out;
    }

    /// how far a spot of the ball is from the seam of its plate
    fn parting(crust: *const Crust, n: [3]f64) f64 {
        var near: f64 = 9;
        var next: f64 = 9;
        for (crust.middles[0..crust.count]) |middle| {
            const flat = trig.hypot(n[0] - middle[0], n[1] - middle[1]);
            const far = trig.hypot(flat, n[2] - middle[2]);
            if (far < near) {
                next = near;
                near = far;
            } else next = @min(next, far);
        }
        return next - near;
    }
};

/// a ball with a surface: plates of crust, glowing seams between them, all turning
fn ball(pen: anytype, at: [2]f64, stage: usize, turn: f64, grown: f64) void {
    if (stage == split_stage) {
        return split(pen, at, turn, grown, 0.26 + 0.08 * (1 + trig.sin(turn * 1.7)));
    }
    const r = radius[stage] * grown;
    const skin = skins[stage];
    const crust: Crust = .of(if (stage < 2) 5 + 2 * stage else Crust.plates_most, turn);
    var dy = -@ceil(r) - 1;
    while (dy <= r + 1) : (dy += 1) {
        var dx = -@ceil(r) - 1;
        while (dx <= r + 1) : (dx += 1) {
            const d = trig.hypot(dx, dy);
            if (d > r + 1.2) continue;
            if (d > r + 0.3) {
                pen.put(at[0] + dx, at[1] + dy, .ink);
                continue;
            }
            const n = normal(dx, dy, r);
            const tone = switch (stage) {
                4 => banded(n, turn, d > r - 0.9, skin),
                else => cracked(crust.parting(n), lit_of(n), skin),
            };
            pen.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

fn normal(dx: f64, dy: f64, r: f64) [3]f64 {
    const nx = dx / (r + 0.4);
    const ny = dy / (r + 0.4);
    return .{ nx, ny, @sqrt(@max(0, 1 - nx * nx - ny * ny)) };
}

fn lit_of(n: [3]f64) f64 {
    return n[0] * 0.55 - n[1] * 0.6 + n[2] * 0.4;
}

/// charge five: the crust has burst, its plates stand apart, the burning heart is seen between
fn split(pen: anytype, at: [2]f64, turn: f64, grown: f64, apart: f64) void {
    const r = radius[split_stage] * grown;
    const crust: Crust = .of(Crust.plates_most, turn);
    cyborg_ink.disc(pen, at[0], at[1], r * 0.72, .red, 1);
    var dy = -@ceil(r) - 1;
    while (dy <= r + 1) : (dy += 1) {
        var dx = -@ceil(r) - 1;
        while (dx <= r + 1) : (dx += 1) {
            const d = trig.hypot(dx, dy);
            if (d > r + 1.2) continue;
            const n = normal(dx, dy, r);
            const open = crust.parting(n);
            if (open < apart) {
                // at the rim a gap is a notch, further in it is light
                if (d > r * 0.74) continue;
                const inner: Color = if (open < apart * 0.6) .pink else .red;
                const heat: Color = if (d < r * 0.4 and inner == .pink) .snow else inner;
                pen.put(at[0] + dx, at[1] + dy, heat);
                continue;
            }
            const shaded: Color = if (lit_of(n) > 0.15) .purple else .navy;
            const wall = open < apart + 0.13 or d > r + 0.3;
            pen.put(at[0] + dx, at[1] + dy, if (wall) .ink else shaded);
        }
    }
}

fn banded(n: [3]f64, turn: f64, rim: bool, skin: [4]Color) Color {
    const lit = lit_of(n);
    const around = trig.atan2(n[0], n[2]) + turn + n[1] * 0.4;
    const plate = trig.sin(around * 3 + trig.sin(n[1] * 4) * 1.6) +
        trig.sin(n[1] * 5 + around * 2) * 0.7;
    if (rim and lit > 0.5) return skin[3];
    if (@abs(plate) < 0.34) return if (lit > -0.1) skin[3] else skin[2];
    if (plate > 0.9 and lit > 0.35) return skin[2];
    if (lit < -0.3) return skin[0];
    return if (plate > 0) skin[1] else skin[0];
}

/// broken like cold lava: the light is only where two plates part
fn cracked(open: f64, lit: f64, skin: [4]Color) Color {
    if (open < 0.07) return if (lit > -0.2) skin[3] else skin[2];
    if (open < 0.17) return skin[2];
    return if (lit > 0.25) skin[1] else skin[0];
}
