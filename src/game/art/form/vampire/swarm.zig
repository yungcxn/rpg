//! the vampire's bats as drawn: the flyer and its echoes, the coat's burst, the nip, a puff

// drawn through a pen as ink.zig's fx; ages and `t` in the mockups' frames, two ticks each

const std = @import("std");
const palette = @import("palette");
const vampire_ink = @import("ink.zig");
const trig = @import("engine:trig.zig");

const float = vampire_ink.float;
const noise = vampire_ink.noise;

/// a small picture written as rows of the sheet's letters
fn Picture(comptime rows: []const []const u8) type {
    return struct {
        pub const w = rows[0].len;
        pub const h = rows.len;
        pub const px: [h][w]palette.Color = blk: {
            var out: [h][w]palette.Color = undefined;
            for (rows, 0..) |row, y| for (row, 0..) |letter, x| {
                out[y][x] = switch (letter) {
                    '.' => .clear,
                    'k' => .ink,
                    'n' => .navy,
                    'p' => .purple,
                    'r' => .red,
                    'w' => .wine,
                    'b' => .blue,
                    's' => .sky,
                    'i' => .pink,
                    'S' => .snow,
                    else => @compileError("a letter no picture uses"),
                };
            };
            break :blk out;
        };
        // its outermost px: one beside it is clear or off the picture
        pub const rim: [h][w]bool = blk: {
            var out: [h][w]bool = undefined;
            for (&out, 0..) |*row, y| for (row, 0..) |*edge, x| {
                const outside = y == 0 or y + 1 == h or x == 0 or x + 1 == w;
                edge.* = outside or px[y - 1][x] == .clear or px[y + 1][x] == .clear or
                    px[y][x - 1] == .clear or px[y][x + 1] == .clear;
            };
            break :blk out;
        };
    };
}

/// a picture drawn as its left half and its middle column
fn Half(comptime rows: []const []const u8) type {
    comptime var whole: [rows.len][]const u8 = undefined;
    inline for (rows, &whole) |row, *out| {
        comptime var line = row;
        inline for (2..row.len + 1) |back| line = line ++ row[row.len - back ..][0..1];
        out.* = line;
    }
    const mirrored = whole;
    return Picture(&mirrored);
}

fn stamp(pen: anytype, picture: type, x: f64, y: f64) void {
    const left = @round(x - @as(f64, @floatFromInt(picture.w)) / 2);
    const top = @round(y - @as(f64, @floatFromInt(picture.h)) / 2);
    for (picture.px, 0..) |row, j| for (row, 0..) |color, i| {
        if (color == .clear) continue;
        const px = [2]f64{ left + float(i), top + float(j) };
        if (@hasDecl(@TypeOf(pen), "put_part")) {
            pen.put_part(px[0], px[1], picture.rim[j][i]);
        } else pen.put(px[0], px[1], color);
    };
}

/// a bat's drawing grows with the set's level: small, middle, then the broad black one, the only
/// one whose eyes burn red; the bigger, the more horns, wing claws and fangs (the user 2026-12-22)
pub const Size = enum {
    small,
    middle,
    broad,

    pub fn of(level: usize) Size {
        return switch (level) {
            0, 1 => .small,
            2 => .middle,
            else => .broad,
        };
    }

    /// how much further apart than the small ones they fly, so each is seen by itself
    pub fn apart(size: Size) f64 {
        return switch (size) {
            .small => 1,
            .middle => 1.4,
            .broad => 2.1,
        };
    }

    /// px across, wing tip to wing tip
    pub fn across(size: Size) usize {
        return switch (size) {
            .small => small[0].w,
            .middle => drawn.blood.middle[0].w,
            .broad => drawn.blood.broad[0].w,
        };
    }
};

/// whose swarm it is: by day full of blood, by night lit by the moon (the user 2026-12-22)
const Coat = enum { blood, moon };

/// the coat of bat `seed` as the day has gone `night` far into the night: they turn one by one
pub fn coat_at(night: f64, seed: usize) Coat {
    return if (night > 0 and noise(seed, 71) <= night) .moon else .blood;
}

/// how a bat is drawn; `spent`: frames since it can bite nobody any more, null while it can
pub const Look = struct { size: Size, coat: Coat, spent: ?f64 = null };

// the wing beat: up, level, down; the left half drawn, the last column the middle; both coats one
// shape, the broad one's horns, wing claws and fangs too
const small = .{
    Half(&.{ "k...", "kkk.", ".kwk", "...k" }),
    Half(&.{ "....", "..k.", "kkwk", "k.kk" }),
    Half(&.{ "..k.", ".kwk", "kkkk", "k..." }),
};
const drawn = struct {
    const blood = struct {
        const middle = .{
            Half(&.{ "k.....", "kk..k.", "kwk.kk", "kwwkwk", ".kwwkk", "..kkkr" }),
            Half(&.{ "......", "....k.", ".kk.kk", "kwwkwk", "kwwwkk", "kk.kkr" }),
            Half(&.{ "....k.", ".kk.kk", "kwwkwk", "kwwwkk", "kw.kkr", "k....." }),
        };
        const broad = .{
            Half(&.{
                "k.........", "kk.....k..", "kwk....k..", "krwk...kk.", "kwrwk..kkk", ".kwrwkkkrk",
                ".kkwrwkkkk", "...kkwkkSk", "....k.kkri", ".......krr", "........k.",
            }),
            Half(&.{
                ".......k..", "..k....k..", ".kkkkk.kk.", "kwrwwk.kkk", "krwrwwkkrk",
                "kwwkwrkkkk", "kwk.kkkkSk", "kk....kkri", "k......krr", "........k.",
            }),
            Half(&.{
                ".......k..", ".......k..", "..kkkk.kk.", ".kwrwk.kkk", "kwrwrwkkrk",
                "krwwwrkkkk", "kwk.wkkkSk", "kw...kkkri", "kk.....krr", "k.......k.",
            }),
        };
    };
    const moon = struct {
        const middle = .{
            Half(&.{ "s.....", "kb..k.", "kpb.kk", "kppkwk", ".kppkk", "..kk.k" }),
            Half(&.{ "......", "....k.", ".bb.kk", "bppkwk", "kpppkk", "kk.k.k" }),
            Half(&.{ "....k.", ".bb.kk", "bppkwk", "kpppkk", "kp.k.k", "k....." }),
        };
        const broad = .{
            Half(&.{
                "s.........", "kb.....k..", "kpb....k..", "kppb...kk.", "kpkpb..kkk", ".kpkpbkkrk",
                ".kkpkpkkkk", "...kkpkkSk", "....k.kkkk", ".......kkk", "........k.",
            }),
            Half(&.{
                ".......k..", "..s....k..", ".sbbbb.kk.", "bppkpb.kkk", "kpppkpkkrk",
                "kpkkppkkkk", "kpk.kkkkSk", "kk....kkkk", "k......kkk", "........k.",
            }),
            Half(&.{
                ".......k..", ".......k..", "..sbbb.kk.", ".bpkpb.kkk", "bppkppkkrk",
                "kpkpppkkkk", "kpk.pkkkSk", "kp...kkkkk", "kk.....kkk", "k.......k.",
            }),
        };
    };
};
const beats = small.len;
const folded = Picture(&.{ "k.k", "krk", "nkn", ".n." });
const puffs = .{
    Picture(&.{ ".pn.", "pnnn", "nnnk", ".nk." }),
    Picture(&.{ ".n.", "nnk", ".k." }),
    Picture(&.{ "nk", "k." }),
};

pub fn bat(pen: anytype, x: f64, y: f64, phase: usize, size: Size, coat: Coat) void {
    switch (phase % beats) {
        inline 0...beats - 1 => |k| switch (size) {
            .small => stamp(pen, small[k], x, y),
            inline .middle, .broad => |own| switch (coat) {
                inline else => |worn| {
                    const pictures = @field(@field(drawn, @tagName(worn)), @tagName(own));
                    stamp(pen, pictures[k], x, y);
                },
            },
        },
        else => unreachable,
    }
}

// a bat that can bite nobody any more (the user 2026-12-22: ash, but shadowy): its own shadow
// flies on, no light, no eyes, flakes falling off it
fn spent_bat(pen: anytype, x: f64, y: f64, phase: usize, look: Look, frames: f64) void {
    bat(Shade(@TypeOf(pen)){ .pen = pen }, x, y, phase, look.size, look.coat);
    for (0..2) |k| {
        const age = frames + float(k) * 3;
        const fall = age - @floor(age / 6) * 6;
        const aside = (noise(phase, k + 81) - 0.5) * float(look.size.across());
        if (fall > 1) pen.put(x + aside, y + 2 + fall * 1.2, .ink);
    }
}

// a pen that leaves of a bat only its shape: ink, its edge navy
fn Shade(comptime Pen: type) type {
    return struct {
        pen: Pen,

        pub fn put_part(self: @This(), x: f64, y: f64, rim: bool) void {
            self.pen.put(x, y, if (rim) .navy else .ink);
        }
    };
}

/// the drawing `t` frames on: up, level, down, level; the bigger ones beat half as fast
pub fn beat(t: usize, seed: usize, size: Size) usize {
    const slow: usize = switch (size) {
        .small => 1,
        .middle, .broad => 2,
    };
    return ([_]usize{ 0, 1, 2, 1 })[(t / slow + seed) % 4];
}

/// folded, holding on to the coat
pub fn clinging(pen: anytype, x: f64, y: f64) void {
    stamp(pen, folded, x, y);
}

/// dark mist, size 0 (the biggest, lit purple) to 2 (a speck)
pub fn puff(pen: anytype, x: f64, y: f64, size: usize) void {
    switch (@min(size, puffs.len - 1)) {
        inline 0...puffs.len - 1 => |k| stamp(pen, puffs[k], x, y),
        else => unreachable,
    }
}

/// a bat in flight over its shadow on the `ground` below; nothing bat shaped trails it (its echoes
/// read as more, smaller bats: the user 2026-12-22)
pub fn flyer(
    pen: anytype,
    x: f64,
    y: f64,
    t: usize,
    seed: usize,
    ground: f64,
    look: Look,
) void {
    const phase = beat(t, seed, look.size);
    // with nothing left to bite it casts no shadow
    if (look.spent) |frames| return spent_bat(pen, x, y, phase, look, frames);
    const height = ground - y;
    if (height > 3 and height < 48) {
        const wide: f64 = @floatFromInt(look.size.across() / 4 + 1);
        const half = if (height < 16) wide else wide - 1;
        var sx = -half;
        while (sx <= half) : (sx += 1) {
            if (pen.kept(x + sx, ground + 1, 0.7)) pen.put(x + sx, ground + 1, .navy);
        }
    }
    bat(pen, x, y, phase, look.size, look.coat);
}

/// the coat letting bats out (or taking them back): a puff of dark mist and membrane flecks
/// thrown off it, falling and fading
pub fn coat_burst(pen: anytype, x: f64, y: f64, age: usize, seed: usize) void {
    if (age > 9) return;
    const t = float(age);
    vampire_ink.murk(pen, x, y, 4 + t * 1.2, 2 + t * 0.6, 0.9 - t * 0.08, float(seed));
    for (0..10) |k| {
        const a = noise(k, seed) * std.math.tau;
        const v = 1.0 + noise(k + 3, seed) * 1.6;
        const px = x + trig.cos(a) * v * t;
        const py = y + trig.sin(a) * v * t * 0.7 + 0.08 * t * t;
        if (!pen.kept(px, py, 1 - t / 10)) continue;
        const color: palette.Color = switch (k % 3) {
            0 => .purple,
            1 => .navy,
            else => .ink,
        };
        pen.put(px, py, color);
    }
    if (age < 2) pen.put(x, y, .purple);
}

/// a bite mark (two pink fang px) and a few drops thrown off
pub fn nip(pen: anytype, x: f64, y: f64, gy: f64, age: usize, seed: usize) void {
    if (age < 3) {
        const fang: palette.Color = if (age == 0) .snow else .pink;
        pen.put(x - 1, y, fang);
        pen.put(x + 1, y, fang);
        pen.put(x, y + 1, .red);
    }
    vampire_ink.spray(pen, x, y, gy, age, seed, 4, -1.4 - noise(seed, 1) * 0.6, 1.3);
}

const tau = std.math.tau;

/// a place along a move: px ahead of his feet, aside to the right of his way, up over the ground
pub const Place = struct { ahead: f64, aside: f64 = 0, up: f64 = 0 };

fn put_at(pen: anytype, way: anytype, place: Place, color: palette.Color) void {
    const at = way.beside(place.ahead, place.aside, place.up);
    pen.put(at[0], at[1], color);
}

// put where the dither keeps `share` at `where` (the mockups test a px beside the one they draw)
fn put_kept(
    pen: anytype,
    way: anytype,
    place: Place,
    share: f64,
    color: palette.Color,
) void {
    const at = way.beside(place.ahead, place.aside, place.up);
    if (pen.kept(at[0], at[1], share)) pen.put(at[0], at[1], color);
}

fn oval(pen: anytype, cx: f64, cy: f64, rx: f64, ry: f64, color: palette.Color, keep: f64) void {
    var y = @floor(cy - ry - 1);
    while (y <= cy + ry + 1) : (y += 1) {
        var x = @floor(cx - rx - 1);
        while (x <= cx + rx + 1) : (x += 1) {
            const dx = (x - cx) / rx;
            const dy = (y - cy) / ry;
            if (dx * dx + dy * dy <= 1 and pen.kept(x, y, keep)) pen.put(x, y, color);
        }
    }
}

// the screen's edge: every bat comes in from it (round 4)

/// a point on the edge of a view `w` px wide, the left, the top or the right by seed; the sides
/// break open over the top `band` px
pub fn edge_point(seed: usize, w: f64, band: f64) [2]f64 {
    return switch (seed % 3) {
        0 => .{ -4, 6 + noise(seed, 1) * band },
        1 => .{ 8 + noise(seed, 1) * (w - 16), -4 },
        else => .{ w + 4, 6 + noise(seed, 1) * band },
    };
}

/// a bat of a group: along one of three streams (left, top, right), a few px apart, so a crowd
/// comes in as a few wakes, not a scatter
pub fn stream_point(b: usize, salt: usize, w: f64, band: f64) [2]f64 {
    const from = edge_point(b % 3 + salt * 3, w, band);
    const jitter = (noise(b, salt + 20) - 0.5) * 8;
    return if (b % 3 == 1) .{ from[0] + jitter, from[1] } else .{ from[0], from[1] + jitter };
}

pub const tear_frames = 6;

/// the dark tear where a bat broke in at the screen's edge: a puff of night that closes, flecks
/// thrown inward
pub fn edge_tear(pen: anytype, x: f64, y: f64, age: usize, seed: usize) void {
    if (age >= tear_frames) return;
    const a = float(age);
    vampire_ink.murk(pen, x, y, 5 - a * 0.7, 3.5 - a * 0.5, 0.95 - a * 0.15, float(seed));
    for (0..7) |k| {
        const ang = noise(k, seed) * tau;
        const r = 2 + a * (1.2 + noise(k + 2, seed));
        const px = x + trig.cos(ang) * r;
        const py = y + trig.sin(ang) * r;
        if (!pen.kept(px, py, 1 - a / 6)) continue;
        const fleck: palette.Color = if (k % 2 == 0) .purple else .navy;
        pen.put(px, py, if (k == 0) .red else fleck);
    }
}

// the flick: in to the hand, flung on an arc, a nip, a hop on to the next, off and away; the
// frames each part takes
pub const flick = struct {
    pub const come = 5;
    pub const flight = 7;
    pub const nip = 3;
    pub const hop = 4;
    pub const away = 9;
    // the bats of one flick leave this many frames apart, on ever higher arcs
    pub const apart = 2;
    pub const hop_lift = 9;
    pub const come_lift = -8;

    pub fn lift(lane: usize) f64 {
        return 6 + float(lane) * 6;
    }

    /// round its bite, `into` frames in
    pub fn nipping(target: [2]f64, into: f64) [2]f64 {
        const a = into * 2.1;
        return .{ target[0] + trig.cos(a) * 3, target[1] + 2 + trig.sin(a) * 2 };
    }

    /// px ahead and up from its last bite, `into` frames after it
    pub fn leaving(into: f64) [2]f64 {
        return .{ 6 + into * 3, 4 + into * into * 0.5 };
    }
};

// the cloud: gathered on the coat, swept out ahead, off or home
pub const cloud = struct {
    pub const sweep = 18;
    pub const homing = 14;
    pub const gather_flight = 7;
    const turns_before = 2;

    /// frames from its release to its last bat gone
    pub fn frames(level: usize) usize {
        return if (level == 1) sweep + homing else sweep - turns_before + homing;
    }

    pub fn count(level: usize) usize {
        return switch (level) {
            0, 1 => 9,
            2 => 12,
            else => 16,
        };
    }

    // where a bat clings on the coat while the cloud gathers (dx, dy from the feet)
    const perches = [_][2]f64{
        .{ -5, -14 }, .{ 4, -12 }, .{ -3, -6 }, .{ 5, -5 },  .{ -6, -9 },
        .{ 2, -17 },  .{ 6, -9 },  .{ -1, -3 }, .{ 0, -10 },
    };

    pub fn perch(b: usize) [2]f64 {
        return perches[b % perches.len];
    }

    /// bat `b` on its way in onto the coat, `share` of it done
    pub fn landing(from: [2]f64, to: [2]f64, b: usize, share: f64) [2]f64 {
        const sway = trig.sin(share * std.math.pi) * 10;
        return .{
            vampire_ink.lerp(from[0], to[0], share) + sway * (noise(b, 9) - 0.5),
            vampire_ink.lerp(from[1], to[1], share) - sway,
        };
    }

    /// px ahead its front has flown `out` frames after its release: 5 tiles, level 3 7 and more
    pub fn front(level: usize, out: f64) f64 {
        const reach: f64 = if (level >= 3) 150 else 92;
        return 10 + vampire_ink.ease_out(out / sweep) * reach;
    }

    /// px either side of its way the cloud spreads
    pub fn spread(level: usize, out: f64) f64 {
        const lead = vampire_ink.ease_out(out / sweep);
        return switch (level) {
            0, 1 => 6,
            2 => 6 + lead * 12,
            else => 10 + lead * 16,
        };
    }

    /// bat `b` `out` frames after its release (`t` the clock its wobble runs on): out in the
    /// sweep, then off (level 1) or in a loop home to him, `home` (ahead, aside) from where he
    /// let go; null once gone
    pub fn at(level: usize, b: usize, out: f64, t: f64, home: [2]f64) ?Place {
        const deep: f64 = switch (level) {
            0, 1 => 18,
            2 => 26,
            else => 44,
        };
        var ahead = front(level, out) - noise(b, 7) * deep;
        const aside = (noise(b, 3) - 0.5) * 2 * spread(level, out);
        var up = 14 - trig.sin(t * 0.7 + float(b) * 1.9) * 2;
        if (level >= 3) {
            const churn = t * 0.55 + float(b) * 2.4;
            ahead += trig.cos(churn) * 6;
            up += 3 - trig.sin(churn) * 4;
        }
        if (level <= 1) {
            const gone = out - sweep;
            if (gone <= 0) return .{ .ahead = ahead, .aside = aside, .up = up };
            return .{
                .ahead = ahead + gone * (1.5 + noise(b, 4)),
                .aside = aside,
                .up = up + gone * gone * 0.18 * (0.6 + noise(b, 5)),
            };
        }
        if (out <= sweep - turns_before) return .{ .ahead = ahead, .aside = aside, .up = up };
        const back = vampire_ink.ease_in((out - sweep + turns_before) / homing);
        if (back >= 1) return null;
        const loop = back * std.math.pi;
        return .{
            .ahead = vampire_ink.lerp(ahead, home[0] + 2, back) + trig.sin(loop) * 10,
            .aside = vampire_ink.lerp(aside, home[1], back),
            .up = vampire_ink.lerp(up, 12, back) + trig.sin(loop) * (16 + noise(b, 6) * 8),
        };
    }

    /// blades of the ground kicked up under the front
    pub fn dust(
        pen: anytype,
        way: anytype,
        level: usize,
        out: f64,
        t: usize,
        colors: [2]palette.Color,
    ) void {
        for (0..5 * level) |k| {
            const kick = float((t + k * 3) % 6);
            put_at(pen, way, .{
                .ahead = front(level, out) - 4 - float(k) * 4 - kick,
                .up = kick * 0.8 - 0.1 * kick * kick,
            }, colors[k % 2]);
        }
    }

    /// the red heart level 3's column churns round
    pub fn core(pen: anytype, way: anytype, out: f64, t: usize) void {
        const middle = front(3, out) - 12;
        for (0..3) |k| {
            const a = float(t) * 0.55 + float(k) * tau / 3;
            const ahead = middle + trig.cos(a) * 5;
            const up = 17 - trig.sin(a) * 3;
            put_at(pen, way, .{ .ahead = ahead, .up = up }, .red);
            put_at(pen, way, .{ .ahead = ahead + 1, .up = up }, .red);
        }
    }

    /// charge motes while it gathers: specks of night drawn in to the coat from all round
    pub fn motes(pen: anytype, cx: f64, gy: f64, t: usize) void {
        for (0..10) |k| {
            const life = (t + k * 3) % 9;
            const a = noise(k, t / 9) * tau;
            const r = 26 * (1 - float(life) / 9) + 4;
            const x = cx + trig.cos(a) * r;
            const y = gy - 12 + trig.sin(a) * r * 0.6;
            const color: palette.Color = switch (k % 4) {
                0 => .red,
                1 => .purple,
                else => .navy,
            };
            pen.put(x, y, color);
            if (life < 3) pen.put(x + trig.cos(a), y + trig.sin(a) * 0.6, .ink);
        }
    }

    /// the bats home in his coat: small hoops of light rising off him
    pub fn healed(pen: anytype, cx: f64, gy: f64, heal: usize) void {
        for (0..4) |k| {
            const y = gy - 18 - float((heal + k * 3) % 10);
            const x = cx - 6 + float(k) * 4;
            if ((heal + k) % 2 == 0) {
                for ([_][2]f64{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } }) |o| {
                    pen.put(x + o[0], y + o[1], .pink);
                }
            }
            pen.put(x, y, .snow);
        }
    }
};

// the ward: rings of ten whirling round the body
pub const ward = struct {
    pub const a_ring = 10;
    pub const rings = 3;
    pub const entry = 7;
    pub const reach_squash = 0.22;

    /// a ring's half sizes, its middle over the ground, its turn a frame
    pub const Ring = struct { rx: f64, ry: f64, up: f64, turn: f64 };

    /// the ward let out: the mockup's one ring, held wards wider ones round it
    pub fn free_ring(k: usize, size: Size) Ring {
        const n = float(k);
        const wide = size.apart();
        return .{
            .rx = (18 + 6 * n) * wide,
            .ry = (6 + 3 * n) * wide,
            .up = 12 + 2.5 * n * wide,
            .turn = 0.32 / wide,
        };
    }

    /// the ward still held: tighter, each ring further out turning the other way
    pub fn held_ring(k: usize, size: Size) Ring {
        const n = float(k);
        const wide = size.apart();
        const way: f64 = if (k % 2 == 0) 1 else -1;
        return .{
            .rx = (14 + 6 * n) * wide,
            .ry = (4.5 + 3.2 * n) * wide,
            .up = 11 + 2.5 * n * wide,
            .turn = (0.3 - 0.05 * n) * way / wide,
        };
    }

    /// bat `b`'s place round the ring turned by `turned`
    pub fn angle(b: usize, turned: f64) f64 {
        return turned + float(b % a_ring) * tau / a_ring;
    }

    /// a bat of a ring round his feet (cx, gy), drawn in to his middle by `tight` (1 out, 0 in)
    pub fn slot(ring: Ring, cx: f64, gy: f64, a: f64, bob: f64, tight: f64) [2]f64 {
        return .{
            cx + trig.cos(a) * ring.rx * tight,
            vampire_ink.lerp(gy - 12, gy - ring.up, tight) + trig.sin(a) * ring.ry * tight + bob,
        };
    }

    /// the reach round him a bat darts out over, dotted on the ground
    pub fn reach(pen: anytype, cx: f64, gy: f64, rx: f64, ry: f64, t: usize) void {
        const steps: usize = 90;
        for (0..steps) |k| {
            if ((k + t / 2) % 4 != 0) continue;
            const a = float(k) / float(steps) * tau;
            pen.put(cx + trig.cos(a) * rx, gy + 1 + trig.sin(a) * ry, .navy);
        }
    }

    /// the wind the ring drags round
    pub fn wind(pen: anytype, cx: f64, gy: f64, t: usize, size: Size) void {
        const ring = free_ring(0, size);
        for (0..18) |k| {
            if ((k + t) % 3 != 0) continue;
            const a = float(k) / 18 * tau + float(t) * ring.turn;
            const y = gy - 12 + trig.sin(a) * (ring.ry - 0.5);
            pen.put(cx + trig.cos(a) * (ring.rx - 1), y, .navy);
        }
    }

    /// a spent bat bursting where it struck: a puff of night, two wing flakes spinning down, a
    /// red fleck
    pub fn spent(pen: anytype, at: [2]f64, gy: f64, age: usize, seed: usize) void {
        if (age > 10) return;
        coat_burst(pen, at[0], at[1], age, seed + 30);
        const a = float(age);
        for (0..2) |k| {
            const side: f64 = if (k == 0) -1 else 1;
            const x = at[0] + side * (2 + a * 0.8) + trig.sin(a * 1.3 + side) * 1.5;
            const y = at[1] + a * 1.1 + 0.05 * a * a;
            if (y > gy + 1) continue;
            pen.put(x, y, if ((age + k) % 3 == 0) .purple else .navy);
            pen.put(x + side, y - float((age + k) % 2), .ink);
        }
        if (age < 4) pen.put(at[0], at[1] - a, .red);
    }

    /// a shot caught by a bat: its fire flung out round it
    pub fn quenched(pen: anytype, at: [2]f64, age: usize) void {
        if (age < 8) for (0..8) |k| {
            const a = float(k) / 8 * tau;
            const r = 1 + float(age) * 1.6;
            const ember: palette.Color = if (k % 2 == 0) .orange else .sand;
            const y = at[1] + trig.sin(a) * r * 0.8 + float(age) * 0.3;
            pen.put(at[0] + trig.cos(a) * r, y, ember);
        };
        vampire_ink.hit(pen, at[0], at[1], age, false);
    }
};

// the ward's charge: what the held heavy draws round him as it fills (0 to 1)
pub const charge = struct {
    /// the ground stirred round the feet, a dark glow under them, the sigil
    pub fn ground(
        pen: anytype,
        cx: f64,
        gy: f64,
        t: usize,
        filled: f64,
        colors: [2]palette.Color,
    ) void {
        for (0..14) |k| {
            const a = float(t) * 0.35 + float(k) * tau / 14;
            const r = 10 + 12 * filled + float(k % 3) * 2;
            const lift = float((t + k * 2) % 5) * filled;
            const blade = colors[@intFromBool(k % 3 != 0)];
            pen.put(cx + trig.cos(a) * r, gy + 1 + trig.sin(a) * r * 0.25 - lift, blade);
        }
        const glow = 0.12 + 0.2 * filled;
        oval(pen, cx, gy + 1, 6 + 10 * filled, 1.5 + 2 * filled, .wine, glow);
        sigil(pen, cx, gy, 12 + 16 * filled, t, filled);
    }

    // a rune ring turning under the feet, its ticks lit red one by one as the charge fills
    fn sigil(pen: anytype, cx: f64, gy: f64, r: f64, t: usize, filled: f64) void {
        const steps: usize = @intFromFloat(@round(r * 5));
        for (0..steps) |k| {
            if ((k + t / 2) % 5 == 0) continue;
            const a = float(k) / float(steps) * tau - float(t) * 0.06;
            pen.put(cx + trig.cos(a) * r, gy + 1 + trig.sin(a) * r * 0.24, .wine);
        }
        const ticks: usize = 8;
        const lit: usize = @intFromFloat(@floor(filled * ticks));
        for (0..ticks) |k| {
            const a = float(k) / ticks * tau - float(t) * 0.06;
            const x = cx + trig.cos(a) * r;
            const y = gy + 1 + trig.sin(a) * r * 0.24;
            const color: palette.Color = if (k < lit) .red else .navy;
            pen.put(x, y, color);
            pen.put(x, y - 1, color);
            if (k < lit and (t + k) % 6 == 0) pen.put(x, y - 2, .pink);
        }
    }

    /// the wind the near side of each ring drags round once it fills
    pub fn wind(pen: anytype, cx: f64, gy: f64, t: usize, filled: f64, size: Size) void {
        for (0..ward.rings) |k| {
            if (filled * ward.rings - float(k) <= 0) continue;
            const ring = ward.held_ring(k, size);
            const way: f64 = if (k % 2 == 0) 1 else -1;
            for (0..24) |dot| {
                if ((dot + t) % 3 != 0) continue;
                const a = float(dot) / 24 * tau + float(t) * 0.3 * way;
                if (trig.sin(a) < 0) continue;
                const color: palette.Color = if (dot % 6 == 0) .purple else .navy;
                const y = gy - ring.up + trig.sin(a) * ring.ry;
                pen.put(cx + trig.cos(a) * ring.rx, y, color);
            }
        }
    }

    /// motes drawn in from far out, more as it fills, a few rising off his chest
    pub fn motes(pen: anytype, cx: f64, gy: f64, t: usize, filled: f64) void {
        const count: usize = 6 + @as(usize, @intFromFloat(filled * 14));
        for (0..count) |k| {
            const life = (t + k * 5) % 10;
            const a = noise(k, (t + k * 5) / 10) * tau;
            const r = (44 - 10 * filled) * (1 - float(life) / 10) + 3;
            const x = cx + trig.cos(a) * r;
            const y = gy - 12 + trig.sin(a) * r * 0.55;
            const color: palette.Color = switch (k % 5) {
                0 => .red,
                1 => .pink,
                2 => .purple,
                else => .navy,
            };
            pen.put(x, y, color);
            if (life < 4) pen.put(x + trig.cos(a), y + trig.sin(a) * 0.55, .ink);
        }
        for (0..3) |k| {
            const rise = float((t + k * 4) % 12);
            const color: palette.Color = if (rise < 6) .red else .wine;
            pen.put(cx - 4 + float(k) * 4, gy - 6 - rise * 1.5, color);
        }
    }

    const flash_frames = 6;

    /// full: a ring of light out of the body and a star
    pub fn flash(pen: anytype, cx: f64, gy: f64, age: usize) void {
        if (age >= flash_frames) return;
        const rx = 6 + float(age) * 6;
        const ry = 4 + float(age) * 3;
        const color: palette.Color = if (age < 2) .snow else .pink;
        vampire_ink.loop(pen, cx, gy - 12, rx, ry, color, if (age < 2) 0 else 4, 0);
        if (age < 3) vampire_ink.hit(pen, cx, gy - 14, age, true);
    }
};

// the rush: thirty bats in an arrowhead, the scar, ribbon and streaks it leaves
pub const rush = struct {
    pub const bats = 30;
    pub const reform = 7;
    // the ribbon's wave and the scar's crumbs run on from the mockup's own start
    const origin = 30;
    pub const scar_frames = 26;
    pub const ribbon_frames = 14;

    /// bat `b` of the arrowhead whose tip is `front` px ahead; `loose`: 0 as seen from the side,
    /// 1 seen along its way, broader, deeper and ragged (the bats side by side, not stacked)
    pub fn at(b: usize, front: f64, t: f64, loose: f64, size: Size) Place {
        const wide = size.apart();
        const row = float(b / 6) * (1 + 0.6 * loose) * wide;
        const col = (float(b % 6) - 2.5) * wide;
        return .{
            .ahead = front - row * 8 - @abs(col) * 3.5 - loose * noise(b, 51) * 12,
            .aside = col * 4 * (1 + 0.4 * loose) + loose * (noise(b, 52) - 0.5) * 8,
            .up = 13 - trig.sin(t * 0.8 + float(b) * 1.7) * 1.5,
        };
    }

    /// bat `b` in the spiral the body grows back out of at his feet (cx, gy), `into` frames in;
    /// null once it is in
    pub fn reforming(b: usize, cx: f64, gy: f64, into: f64, t: f64) ?[2]f64 {
        const u = vampire_ink.ease_in(into / reform);
        if (u >= 1) return null;
        const spin = t * 0.7 + float(b) * tau / 7;
        const r = (1 - u) * (8 + float(b % 5) * 2);
        const rise = float(b % 7) * 2 * (1 - u);
        return .{ cx + trig.cos(spin) * r, gy - 11 - rise + trig.sin(spin) * r * 0.35 };
    }

    /// a furrow torn in the ground along the way to `to` px ahead, drying as `fade` falls to 0
    pub fn scar(pen: anytype, way: anytype, to: f64, fade: f64) void {
        var ahead: f64 = 6;
        while (ahead < to) : (ahead += 1) {
            const seed: usize = @intFromFloat(ahead + origin);
            const wobble = noise(seed, 3) * 1.5 * 0.3;
            scratch(pen, way, ahead, 2, wobble, 0.9 * fade, .ink);
            scratch(pen, way, ahead, 3, wobble, 0.5 * fade, .wine);
            if (seed % 5 == 0) scratch(pen, way, ahead, 0, 1, 0.6 * fade, .navy);
        }
    }

    // the dither of the row `aside` keeps a px `off` further
    fn scratch(
        pen: anytype,
        way: anytype,
        ahead: f64,
        aside: f64,
        off: f64,
        share: f64,
        color: palette.Color,
    ) void {
        const test_at = way.beside(ahead, aside, 0);
        if (!pen.kept(test_at[0], test_at[1], share)) return;
        put_at(pen, way, .{ .ahead = ahead, .aside = aside + off }, color);
    }

    /// streaks of night along rows either side of the way, behind the front
    pub fn streaks(pen: anytype, way: anytype, front: f64, t: usize) void {
        for (0..7) |k| {
            const aside = float(k) * 4 - 12 + noise(k, t) * 2;
            const start = front - 70 + noise(k + 7, t) * 50;
            const len = 8 + noise(k + 3, t) * 16;
            const color: palette.Color = if (k % 3 == 0) .purple else .navy;
            var ahead = start;
            while (ahead < start + len) : (ahead += 1) {
                put_kept(pen, way, .{ .ahead = ahead, .aside = aside, .up = 14 }, 0.8, color);
            }
        }
    }

    /// a ribbon of night from where he stood to `to` px ahead, its shadow on the ground, motes
    /// shed off it
    pub fn ribbon(
        pen: anytype,
        way: anytype,
        front: f64,
        to: f64,
        t: usize,
        fade: f64,
    ) void {
        var ahead: f64 = 4;
        while (ahead < to) : (ahead += 1) {
            const behind = (front - ahead) / 60;
            const keep = (0.75 - behind * 0.6) * fade;
            if (keep <= 0) continue;
            const wave = trig.sin((ahead + origin) * 0.18 - float(t) * 0.6) * 2.5;
            put_kept(pen, way, .{ .ahead = ahead, .aside = wave, .up = 13 }, keep, .navy);
            const lit: Place = .{ .ahead = ahead, .aside = wave - 1, .up = 13 };
            put_kept(pen, way, lit, keep * 0.6, .purple);
            const dark: Place = .{ .ahead = ahead, .aside = wave + 2, .up = 13 };
            put_kept(pen, way, dark, keep * 0.5, .ink);
            const shade = way.beside(ahead + 1, 1, 0);
            if (pen.kept(shade[0], shade[1], keep * 0.6)) {
                put_at(pen, way, .{ .ahead = ahead, .aside = 1 }, .navy);
            }
            const seed: usize = @intFromFloat(ahead + origin);
            const fall = (front - ahead) * 0.25;
            if (seed % 6 != 0 or fall >= 12) continue;
            put_at(pen, way, .{
                .ahead = ahead - fall * 0.3,
                .aside = wave,
                .up = 11 - fall,
            }, if (seed % 12 == 0) .red else .purple);
        }
    }

    /// the body whole again: rings of light off it, dust round its feet
    pub fn whole(pen: anytype, cx: f64, gy: f64, age: usize, t: usize) void {
        if (age < 7) {
            const rx = 4 + float(age) * 3;
            const ry = 3 + float(age) * 2;
            const color: palette.Color = if (age < 3) .pink else .purple;
            vampire_ink.loop(pen, cx, gy - 11, rx, ry, color, 3, float(t));
        }
        if (age < 5) vampire_ink.dust(pen, cx, gy, age, 12);
    }
};

/// bat `b` let go with nothing to do, `into` frames after it left `from`: up and off, each its way
pub fn leaving(from: [2]f64, b: usize, into: f64) [2]f64 {
    const side = noise(b, 41) * 2 - 1;
    const across = side * (1.6 * into + 0.25 * into * into);
    const rise = into * (1 + noise(b, 42)) + into * into * 0.45;
    return .{ from[0] + across, from[1] - rise };
}

test "swarm: by day every bat is full of blood, by night moonlit, between they turn one by one" {
    var moonlit: [3]usize = @splat(0);
    for ([_]f64{ 0, 0.5, 1 }, &moonlit) |night, *count| {
        for (0..200) |seed| count.* += @intFromBool(coat_at(night, seed) == .moon);
    }
    try std.testing.expectEqual(0, moonlit[0]);
    try std.testing.expect(moonlit[1] > 60 and moonlit[1] < 140);
    try std.testing.expectEqual(200, moonlit[2]);
}
