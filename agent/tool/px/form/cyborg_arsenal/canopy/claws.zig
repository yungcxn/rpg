//! the foes of the umbrella's sets: they walk up, wind up, claw or blast him, are thrown and tumble

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const Rig = @import("../../Rig.zig");
const kit = @import("../kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

/// a beat by its tag, and frames after its start
pub const When = struct { []const u8, i16 };

pub const Tag = struct { name: []const u8, at: usize };

pub const Blow = struct {
    at: When,
    push: f64 = 5,
    up: f64 = 0,
    // he stays hurt this long: nailed, held
    hurt: usize = 9,
    held: bool = true,
    // frames on his back after a throw
    lies: f64 = 8,
    // one white flash a hit, not one a bite
    flash: bool = true,
};

/// a claw that lands at `at`: on the open cloth, or on him
/// (`cut`: something throws him first; `rooted`: nailed to his place he claws the air)
pub const Jab = struct {
    at: When,
    blocked: bool = true,
    cut: ?When = null,
    rooted: bool = false,
};

pub const Walk = struct { at: When, hold: usize, go: f64, down: f64 = 0 };

pub const Foe = struct {
    x: f64,
    // how far before or behind the others he stands
    down: f64 = 0,
    heavy: bool = false,
    blows: []const Blow = &.{},
    jabs: []const Jab = &.{},
    walks: []const Walk = &.{},
    // the big one's blast reaches the cloth
    blasts: []const When = &.{},
    // it goes through under him
    misses: bool = false,
};

const Act = enum { stands, walks, jabs, hurt, tumbles };

pub const Mob = struct {
    x: f64,
    lift: f64 = 0,
    down: f64 = 0,
    act: Act = .stands,
    frame: usize = 0,
    flash: bool = false,
    // degrees he has turned over in the air
    turn: f64 = 0,
};

/// what the foes see of him: where the cloth and his chest are in every frame
pub const Field = struct {
    tags: []const Tag,
    cloth: []const f64,
    chest: []const f64,

    pub fn when(field: Field, at: When) usize {
        for (field.tags) |tag| if (std.mem.eql(u8, tag.name, at[0])) {
            return @intCast(@as(isize, @intCast(tag.at)) + at[1]);
        };
        std.debug.panic("no beat {s}", .{at[0]});
    }
};

pub const wound_up = 10;
pub const blast_way = 5;
const claw_reach = 20;
const thrown_back = 9;

pub fn mob(foe: Foe, field: Field, t: usize) Mob {
    var out: Mob = .{ .x = foe.x, .down = foe.down };
    for (foe.walks) |walk| if (since(t, field.when(walk.at))) |now| {
        const part = @min(1, float(now + 1) / float(walk.hold));
        out.x += walk.go * part;
        out.down += walk.down * part;
        if (now < walk.hold) {
            out.act = .walks;
            out.frame = now / 3;
        }
    };
    for (foe.blows) |blow| {
        const now = since(t, field.when(blow.at)) orelse continue;
        const held: usize = if (blow.held) 2 else 0;
        const go = float(now -| held);
        const long: f64 = if (blow.up > 0) 5 * blow.up else 8;
        out.x += blow.push * ease.out(.cubic, @min(1, go / long));
        out.flash = now < 1 and blow.flash;
        out.lift = if (blow.up > 0) kit.toss(go, blow.up, 0.4) else 0;
        if (out.act != .walks) out.act = .stands;
        if (now < blow.hurt) {
            out.act = .hurt;
            out.frame = @min(2, now / 3);
        }
        if (blow.up >= 2) {
            tossed(&out, go, long, if (blow.push < 0) -1 else 1, blow.lies);
        } else if (out.lift > 0) {
            out.act = .hurt;
            out.frame = 1;
        }
    }
    if (foe.heavy) {
        out.lift = 0;
        return blasting(foe, field, t, out);
    }
    for (foe.jabs) |jab| {
        if (jab.cut) |cut| if (t >= field.when(cut)) continue;
        out = jabbing(jab, field, t, out);
        const now = since(t, field.when(jab.at) + 3) orelse continue;
        if (jab.blocked) out.x += thrown_back * ease.out(.cubic, @min(1, float(now + 1) / 9));
    }
    return out;
}

const great_throw = 15;
const flips_for = 6;

/// a throw lands him on his shell, he rocks, legs in the air, and flips up; a great one turns him
/// once round onto his feet
pub fn tossed(out: *Mob, go: f64, long: f64, way: f64, lies: f64) void {
    if (go < long) {
        out.act = .tumbles;
        out.turn = way * (if (long < great_throw) @as(f64, 180) else 360) * go / long;
        return;
    }
    if (long >= great_throw) return;
    const down = go - long;
    if (down >= lies + flips_for) return;
    out.act = .tumbles;
    const rocks = 24 * @sin(down * 1.3) * (1 - down / (lies + 4));
    const flips = @max(0, down - lies + 1) / flips_for;
    out.turn = way * (180 + if (flips > 0) 180 * flips else rocks);
    if (flips > 0) out.lift = 6 * @sin(flips * std.math.pi);
}

fn jabbing(jab: Jab, field: Field, t: usize, from: Mob) Mob {
    var out = from;
    const lands = field.when(jab.at);
    const now = since(t + wound_up, lands) orelse return out;
    if (now >= wound_up + 14) return out;
    const goal = if (jab.blocked) field.cloth[lands] else field.chest[lands];
    const free = @max(-18, @min(6, goal + claw_reach - from.x));
    const lunge = if (jab.rooted) 0 else free;
    out.act = .jabs;
    if (now < wound_up - 2) {
        out.frame = if (now < 4) 0 else 1;
        out.x += 3 * ease.out(.cubic, float(now + 1) / 7);
        return out;
    }
    const struck = float(now) - wound_up;
    out.frame = 2;
    if (struck < 0) {
        out.x += lunge * 0.6;
        return out;
    }
    if (struck < 3) {
        out.x += lunge;
        return out;
    }
    const back = (struck - 2) / 11;
    out.x += lunge * (1 - ease.out(.cubic, back));
    if (!jab.blocked) {
        out.frame = 3;
        return out;
    }
    // the cloth throws the claw back over him
    out.act = .hurt;
    out.frame = if (struck < 7) 1 else 2;
    out.lift = @max(0, 3 * @sin((struck - 2) / 5 * std.math.pi));
    return out;
}

fn blasting(foe: Foe, field: Field, t: usize, from: Mob) Mob {
    var out = from;
    for (foe.blasts) |at| {
        const now = since(t + blast_way + 9, field.when(at)) orelse continue;
        const age = float(now);
        if (now < 9) out.x -= 2 * age / 9 + float(now % 2) * age / 8;
        if (now >= 9 and now < 22) {
            out.x += 5 * ease.out(.cubic, @min(1, (age - 8) / 3)) * (1 - (age - 9) / 13);
            if (now < 16) out.act = .hurt;
        }
    }
    return out;
}

pub fn draw(c: Canvas, cast: kit.Cast, t: usize, foe: Foe, now: Mob) !void {
    if (foe.heavy) return kit.banger(c, cast, t, now.x, .{
        .flash = now.flash,
        .hurt = if (now.act == .hurt) now.frame else null,
        .walks = now.act == .walks,
    });
    const at = ground + now.down;
    form_fx.shade(c, now.x, at + 1, @max(3, 7 - now.lift * 0.12));
    const rig: Rig = switch (now.act) {
        .stands => cast.crab_idle,
        .walks => cast.crab_walk,
        .jabs => try cast.env.rig("crab_jab", cast.crab_idle.spec),
        .hurt, .tumbles => cast.crab_hurt,
    };
    const frame = if (now.act == .stands) t / 6 else now.frame;
    if (now.act == .tumbles) {
        tumbled(c, rig, .{ now.x, at - now.lift }, now.turn, now.flash);
        return;
    }
    try rig.put(cast.env.arena, c, frame % rig.frames.len, now.x, at - now.lift, .{
        .flip = true,
        .recolor = if (now.flash) .snow else null,
    });
}

const middle_x = 33;
const middle_y = 19;

// thrown: his body turned over in steps of a sixteenth
fn tumbled(c: Canvas, rig: Rig, at: [2]f64, turn: f64, flash: bool) void {
    const rows = rig.frames[1];
    const step = 22.5;
    const a = std.math.degreesToRadians(@round(turn / step) * step);
    const over = (1 - @cos(a)) / 2;
    const cy = @round(at[1] - (rig.spec.ground - middle_y) + shell_low * over);
    const far = 26;
    var y: f64 = -far;
    while (y <= far) : (y += 1) {
        var x: f64 = -far;
        while (x <= far) : (x += 1) {
            const i = middle_x - @round(x * @cos(a) + y * @sin(a));
            const j = middle_y + @round(y * @cos(a) - x * @sin(a));
            if (i < 0 or j < 0 or j >= float(rows.len)) continue;
            const row = rows[@intFromFloat(j)];
            if (i >= float(row.len)) continue;
            const index = row[@intFromFloat(i)];
            if (index == 0 or index == art_hole) continue;
            const spot = [2]f64{ @round(at[0]) + x, cy + y };
            if (flash) c.put(spot[0], spot[1], .snow) else c.put_raw(spot[0], spot[1], index);
        }
    }
}

// on his back the body lies this much lower than on his legs
const shell_low = 2;
const art_hole = @import("art").Grid.hole;

/// the big one's horn: air drawn in, then a cone of it, torn at the cloth
pub fn blast(c: Canvas, layer: Canvas, mouth: [2]f64, goal: [2]f64, age: usize) void {
    if (age < 9) {
        for (0..3) |k| {
            const far = 11 - float((age + k * 3) % 9);
            const from = kit.polar(mouth, 150 + 30 * float(k), far);
            const to = kit.polar(mouth, 150 + 30 * float(k), @max(1, far - 4));
            c.line(from[0], from[1], to[0], to[1], &.{if (k == 1) .snow else .sand});
        }
        return;
    }
    // fronts of air, bowed, one behind the other: the foes between are seen through the gaps
    for (0..3) |k| {
        const part = (float(age - 9) - 1.6 * float(k) + 1) / blast_way;
        if (part <= 0 or part > 1) continue;
        const at = kit.mix(mouth, goal, part);
        const high = 3 + (8 - 1.5 * float(k)) * part;
        var row = -high;
        while (row <= high) : (row += 0.5) {
            const bow = 1 - (row / high) * (row / high);
            const front = at[0] - 5 * bow;
            const fat = 0.8 + 2.6 * bow;
            layer.line(front, at[1] + row, front + fat, at[1] + row, &.{.sand});
            layer.line(front, at[1] + row, front + fat * 0.4, at[1] + row, &.{.snow});
        }
    }
    kit.lay(c, layer, .rust, ground + 2);
}
