//! the price of every heavy: the arm hangs dark, a press clicks dry, a foe comes, a cold shot

const iron_fire = @import("iron_fire.zig");
const hot_iron = @import("hot_iron.zig");
const kicked = @import("kicked.zig");
const kit = @import("../kit.zig");

const Pen = hot_iron.Pen;
const Scene = kicked.Scene;
const Fx = kicked.Fx;
const float = hot_iron.float;
const ground = hot_iron.ground;

// frames after the arm went dead
pub const click = 25;
pub const strike = 50;
pub const forged = 58;
pub const shot = 69;

const hang = 50;

pub const Gap = struct {
    // who uses it: a crab that walks in and jabs, or a big one that stands and swings
    foe: ?usize = null,
    // the frame it sets off, for a crab
    comes: usize = 24,
    // px he gives before the press and after it, and in the hop away from the blow
    first: f64 = 12,
    second: f64 = 10,
    hop: f64 = 8,
    // the cold shot that begins the circle again; its foe is `foe` where none is named
    then: kicked.Shot,
};

/// from the frame it goes dead, which is now, to the end of the cold shot
pub fn runs(s: *Scene, gap: Gap) void {
    const from = s.now;
    s.spent = from;
    s.forged = from + forged;
    falls(s, "ht_dud", 3, &.{ 14, 34, 54, 58, hang });
    drags(s, gap.first, 14);

    s.pose("ht_dud", 0, 3, hang);
    s.pose("ht_dud", 1, 1, 38);
    s.pose("ht_dud", 1, 1, 24);
    s.pose("ht_dud", 2, 1, 6);
    s.add(.{ .t = s.now, .at = s.lips(s.now - 1), .life = 20, .draw = spark });
    s.pose("ht_dud", 2, 1, -6);
    s.pose("ht_dud", 2, 3, 2);
    falls(s, "ht_dud", 3, &.{ 18, 38, 56, 58, hang });
    drags(s, gap.second, 12);

    if (gap.foe) |index| {
        const foe = &s.foes[index];
        const blow = from + strike;
        if (!foe.big) foe.goes(from + gap.comes, blow - 8, s.x + 34);
        foe.strikes(blow);
        // it draws up again, the cold shot is quicker
        if (!foe.big) foe.blows.add(from + shot + 4);
    }
    s.slides(s.x - gap.hop, 6, 5, .out);
    s.pose("ht_hop", 0, 2, 46);
    s.pose("ht_hop", 0, 4, 36);
    s.add(.{ .t = s.now, .at = .{ s.x, ground }, .under = true, .draw = heels });
    s.pose("ht_hop", 1, 2, 54);
    for ([_]f64{ 76, 64, 78, 66 }) |deg| s.pose("ht_hop", 2, 1, deg);

    wakes(s);
    // too near the strip's end for a core to come back
    if (s.now > 95) return s.stand();
    var then = gap.then;
    if (gap.foe) |index| then.foe = index;
    s.fires(then);
}

/// the new core drops home: the arm snaps up over his head and down into the aim
pub fn wakes(s: *Scene) void {
    const t = s.now;
    s.forged = t;
    s.add(.{ .t = t, .at = .{ s.x + 2, 46 }, .life = 4, .draw = whipped });
    s.add(.{ .t = t, .at = .{ 0, 0 }, .life = 12, .draw = jolt });
    s.pose("ht_snap", 0, 1, -58);
    s.pose("ht_snap", 0, 2, -46);
    s.pose("ht_snap", 1, 2, -20);
}

/// it only hangs, dark, for `n` frames: he draws breath and watches
pub fn hangs(s: *Scene, n: usize) void {
    const until = s.now + n;
    falls(s, "ht_dud", 3, &.{ 14, 34, 54, 58, hang });
    drags(s, 8, 14);
    while (s.now + 14 <= until) {
        s.pose("ht_dud", 3, 7, hang);
        s.pose("ht_dud", 0, 7, hang + 3);
    }
    s.now = until;
}

/// it sinks a step faster each frame, hits the grass and rocks there
pub fn falls(s: *Scene, move: []const u8, frame: u8, by: []const f64) void {
    for (by, 0..) |deg, i| {
        s.pose(move, frame, 1, deg);
        if (i == 2) s.add(.{ .t = s.now, .at = s.lips(s.now - 1), .under = true, .draw = drops });
    }
}

/// he goes back a pull at a time, the arm's mouth ploughs after him
fn drags(s: *Scene, back: f64, n: usize) void {
    const mouth = s.lips(s.now - 1)[0];
    s.add(.{
        .t = s.now,
        .at = .{ mouth, ground + 1 },
        .size = float(n),
        .life = n + 34,
        .under = true,
        .draw = furrow,
    });
    const start = s.now;
    s.beats.add(.{ .t = start, .move = "ht_drag", .count = 6, .pace = 3, .aim = hang });
    s.slides(s.x - back / 2, n / 2, 0, .out);
    s.now += n / 2;
    s.slides(s.x - back / 2, n - n / 2, 0, .out);
    s.now = start + n;
}

/// the line the mouth leaves in the grass, clods turned up at its end
fn furrow(pen: Pen, fx: Fx) void {
    const age = float(fx.age);
    const x = if (age < fx.size) @min(fx.at[0], pen.lip[0]) else fx.at[0] - fx.size;
    const left = 1.2 - @max(0, age - fx.size) / 30;
    hot_iron.scar(pen.c, x, fx.at[0] + 1, 2, left, .{ .rust, .wine });
    if (age < fx.size and fx.age % 7 < 5) {
        const at = [2]f64{ pen.lip[0], ground };
        kit.clods(pen.c, at, fx.age % 7, fx.seed + fx.age / 7, .{
            .n = 2,
            .up = 1.3,
            .out = 0.8,
            .grass = true,
        });
    }
}

fn drops(pen: Pen, fx: Fx) void {
    const at = [2]f64{ fx.at[0], ground };
    kit.clods(pen.c, at, fx.age, fx.seed, .{ .n = 4, .up = 1.7, .out = 1.2, .grass = true });
}

/// dry: one spark off the lock, that is all that comes
fn spark(pen: Pen, fx: Fx) void {
    if (fx.age < 3) {
        const long = ([3]f64{ 3, 2, 1 })[fx.age];
        const x, const y = fx.at;
        pen.c.line(x - long, y, x + long, y, &.{.sand});
        pen.c.line(x, y - long, x, y + long, &.{.sand});
        pen.c.put(x, y, .snow);
        return;
    }
    const age = float(fx.age - 2);
    const x = fx.at[0] + 1.3 * age;
    const y = fx.at[1] - 1.1 * age + 0.16 * age * age;
    if (y > ground + 1) return;
    pen.c.put(x, y, hot_iron.stage(age, &.{ 5, 9 }, &.{ .snow, .sand, .orange }));
    pen.c.put(x - 1, y, hot_iron.stage(age, &.{ 5, 9 }, &.{ .sand, .orange, .wine }));
}

fn heels(pen: Pen, fx: Fx) void {
    hot_iron.roll(pen.c, .{ fx.at[0] - 3, ground }, fx.age, fx.seed, .{
        .n = 3,
        .aim = 180,
        .fan = 24,
        .far = 9,
        .r = 2.4,
        .life = 16,
    });
}

/// the arm torn up from the grass over his head in one frame: a thin dark arc, gone from its foot
fn whipped(pen: Pen, fx: Fx) void {
    var u = float(fx.age) / 4;
    while (u <= 1) : (u += 0.01) {
        const wide = 3.4 * u * (1 - float(fx.age) / 5);
        var in: f64 = 0;
        while (in <= wide) : (in += 0.5) {
            const p = kit.polar(fx.at, hang - (hang + 58) * u, 17 - in);
            pen.c.put(p[0], p[1], if (in < wide * 0.4) .purple else .navy);
        }
    }
}

/// the lock falls shut on the new core: sparks and chips off the plates
fn jolt(pen: Pen, fx: Fx) void {
    iron_fire.star(pen.c, pen.lip, fx.age, 8, 22, .orange);
    kit.sparks(pen.c, pen.lip, fx.age, fx.seed, .{ .n = 5, .aim = -80, .fan = 70, .speed = 3 });
}
