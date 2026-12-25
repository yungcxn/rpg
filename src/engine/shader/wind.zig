//! the one wind shared by shaders, particles and sound: pure math of tick and spot

const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");
const ease = @import("engine:ease.zig");

// a lean past this tips a row one art pixel
const lean_tip = 0.45;
// the wind changes every this many ticks, so a leaning row holds at least that long
// (a smooth gust near the tip would otherwise toggle a row tick by tick: flicker)
pub const wind_ticks = 6;
const step_s: f32 = @as(f32, wind_ticks) / layout.ticks_per_second;

// gusts roll west at `roll_px_s`, their fronts slanted by `slant` px of x a px of y; a gust
// covers a band of rows, centered at one of 16 spots in `band_px`, `width` of it
const roll_px_s = 40.0;
const slant = 0.35;
const band_px = 400.0;
const width = [2]f32{ 0.3, 0.6 };
// one gust slot every `slot_steps`, holding a gust in `occupied`/64 of them; a gust lasts
// `rise` + `fall` s at most, so the slots `slots_back` behind can still blow
const slot_steps = 30;
const slot_s = slot_steps * step_s;
const occupied = 38;
const rise = [2]f32{ 0.5, 2 };
const fall = [2]f32{ 2, 6 };
const slots_back = 4;
// a gust's peak: weakest, strongest (most are weak: the draw is squared)
const peak = [2]f32{ 0.12, 1 };
// the drifting breeze: a knot every `knot_steps` (20 s), between these
const knot_steps = 200;
const knot_s = knot_steps * step_s;
const base = [2]f32{ 0.06, 0.32 };
// the strongest calm_blow: the breeze's top plus the strongest gust's peak
const calm_most = base[1] + peak[1];
const gust_salt = 0x51ED27;
const knot_salt = 0x2C1B3C6;

// the wind along x at a world spot and tick for a strength of 1, + right (the way the grass
// leans): it always blows west, so it is never above 0
pub fn calm_blow(tick: u32, wx: f32, wy: f32) f32 {
    const steps = tick / wind_ticks;
    // seconds the wind here runs ahead of the line x + slant y = 0 (gusts reach east first)
    const ahead = (wx + slant * wy) / roll_px_s;
    return -(drift(steps, ahead) + gusts(steps, ahead, wy));
}

// the wind at a spot times the weather's strength (1 calm, 2 in a full windy spell): what
// the grass sways in, the light things ride and the air, the whistle and the leaves sound by
pub fn blow(tick: u32, wx: f32, wy: f32, strength: f32) f32 {
    return calm_blow(tick, wx, wy) * strength;
}

// of the gusts one now and then comes in under the crowns of a giant wood, about every 80 s at a
// spot: one of these peaks (of 16), none like it in so many slots before it, never stronger
// than `sheltered_most`
const sheltered_peak = [2]u32{ 10, 14 };
const quiet_slots = 5;
const sheltered_most = 0.66;

/// `blow` between giant trees: the same breeze, and few of the same gusts
pub fn sheltered_blow(tick: u32, wx: f32, wy: f32, strength: f32) f32 {
    const steps = tick / wind_ticks;
    const ahead = (wx + slant * wy) / roll_px_s;
    const at = span(steps, ahead, slot_steps);
    var most: f32 = 0;
    inline for (0..slots_back) |b| {
        const back: u32 = b;
        const index = at.index -% back;
        if (comes_in(index)) {
            most = @max(most, Gust.of(slot_hash(index)).blow(at.into + back_s(b), wy));
        }
    }
    return -@min(drift(steps, ahead) + most, sheltered_most) * strength;
}

fn comes_in(index: u32) bool {
    if (!is_small_gust(slot_hash(index))) return false;
    for (1..quiet_slots + 1) |back| {
        if (is_small_gust(slot_hash(index -% @as(u32, @intCast(back))))) return false;
    }
    return true;
}

fn is_small_gust(h: u32) bool {
    const peak_drawn = h >> 24 & 15;
    return h & 63 < occupied and
        peak_drawn >= sheltered_peak[0] and peak_drawn <= sheltered_peak[1];
}

// a slot's or knot's index from the whole steps since tick 0 and the seconds `ahead` of
// them, and the seconds into it (integers keep long play exact)
const Span = struct { index: u32, into: f32 };

fn span(steps: u32, ahead: f32, comptime every: u32) Span {
    const len = every * step_s;
    const local = @as(f32, @floatFromInt(steps % every)) * step_s + ahead;
    const whole = @floor(local / len);
    const shift: i32 = @intFromFloat(whole);
    return .{ .index = steps / every +% @as(u32, @bitCast(shift)), .into = local - whole * len };
}

fn drift(steps: u32, ahead: f32) f32 {
    const at = span(steps, ahead, knot_steps);
    const a = knot(at.index);
    return a + (knot(at.index +% 1) - a) * ease.smoothstep(at.into / knot_s);
}

fn knot(n: u32) f32 {
    return base[0] + (base[1] - base[0]) * unit(shader_hash.scramble(n ^ knot_salt), 0, 255);
}

// the strongest gust blowing here: a slot's hash draws whether it holds one, when in the
// slot it starts, its rise, fall, peak and the band it covers
fn gusts(steps: u32, ahead: f32, across: f32) f32 {
    const at = span(steps, ahead, slot_steps);
    var most: f32 = 0;
    inline for (0..slots_back) |b| {
        const back: u32 = b;
        const h = slot_hash(at.index -% back);
        if (h & 63 < occupied) most = @max(most, Gust.of(h).blow(at.into + back_s(b), across));
    }
    return most;
}

fn slot_hash(index: u32) u32 {
    return shader_hash.scramble(index ^ gust_salt);
}

fn back_s(comptime b: u32) f32 {
    return @as(f32, b) * slot_s;
}

// a slot's gust as its hash draws it
const Gust = struct {
    start: f32,
    up: f32,
    down: f32,
    top: f32,
    middle: f32,
    half: f32,

    fn of(h: u32) Gust {
        const p = unit(h, 24, 15);
        return .{
            .start = unit(h, 8, 255) * slot_s,
            .up = rise[0] + (rise[1] - rise[0]) * unit(h, 16, 15),
            .down = fall[0] + (fall[1] - fall[0]) * unit(h, 20, 15),
            .top = peak[0] + (peak[1] - peak[0]) * p * p,
            .middle = unit(h, 28, 15) * band_px,
            .half = (width[0] + (width[1] - width[0]) * unit(h, 6, 3)) * band_px,
        };
    }

    // `into` s into its slot, at row `across`
    fn blow(self: Gust, into: f32, across: f32) f32 {
        const since = into - self.start;
        const env = if (since < self.up)
            ease.smoothstep(since / self.up)
        else
            fade((since - self.up) / self.down);
        return self.top * env * band(across, self);
    }
};

/// calm_blow at many spots of one tick (the clouds' beat, hundreds of cells): each gust slot is
/// drawn once (they are a pure function of the slot), the same bits as calm_blow
pub const Memo = struct {
    steps: u32,
    // the slot held in each place (index % memo_places), null none yet
    held: [memo_places]?u32 = @splat(null),
    gusts: [memo_places]?Gust = undefined,

    const memo_places = 64;

    pub fn init(tick: u32) Memo {
        return .{ .steps = tick / wind_ticks };
    }

    pub fn calm_blow(self: *Memo, wx: f32, wy: f32) f32 {
        const ahead = (wx + slant * wy) / roll_px_s;
        const at = span(self.steps, ahead, slot_steps);
        var most: f32 = 0;
        inline for (0..slots_back) |b| {
            const back: u32 = b;
            if (self.slot(at.index -% back)) |gust| {
                most = @max(most, gust.blow(at.into + back_s(b), wy));
            }
        }
        return -(drift(self.steps, ahead) + most);
    }

    pub fn blow(self: *Memo, wx: f32, wy: f32, strength: f32) f32 {
        return self.calm_blow(wx, wy) * strength;
    }

    fn slot(self: *Memo, index: u32) ?Gust {
        const place = index % memo_places;
        if (self.held[place] != index) {
            const h = slot_hash(index);
            self.held[place] = index;
            self.gusts[place] = if (h & 63 < occupied) Gust.of(h) else null;
        }
        return self.gusts[place];
    }
};

// 0..1 from `mask` bits of `h` at `shift`
fn unit(h: u32, comptime shift: u5, comptime mask: u32) f32 {
    return @as(f32, @floatFromInt(h >> shift & mask)) / mask;
}

// a fall fast at first, easing out to 0 at 1
fn fade(x0: f32) f32 {
    const x = 1 - @max(0.0, @min(x0, 1.0));
    return x * x;
}

// how much of a gust reaches row `across`: full at its band's middle, none past its half
// width (the band repeats every `band_px`)
fn band(across: f32, gust: Gust) f32 {
    const q = (across - gust.middle) / band_px + 0.5;
    const off = (q - @floor(q) - 0.5) * band_px / gust.half;
    const k = @max(0.0, 1 - off * off);
    return k * k;
}

// whole art pixels a row leans: `up` is 0 at the base, 1 at the top; `most` px at most
// (tall trees bend 2 px at the crown in strong gusts)
pub fn lean(g: f32, up: f32, most: i32) i32 {
    const l = g * up;
    const far: i32 = if (most >= 2 and @abs(l) > 2 * lean_tip) 2 else 1;
    if (l > lean_tip) return far;
    if (l < -lean_tip) return -far;
    return 0;
}

// whether a row `up` high can tip at all in a wind of `strength`: calm_blow never passes
// calm_most, so a row below this leans 0 whatever blows
pub fn may_tip(up: f32, strength: f32) bool {
    return up * calm_most * strength > lean_tip;
}

// how far up a sprite row is, 0..1, for leaning: tall sprites (trees) bend only above their
// trunk, short ones (grass) from the base
pub fn up_of(row: i32, h: i32) f32 {
    const hf: f32 = @floatFromInt(h);
    const stem: f32 = if (h >= tall) hf * trunk_share else 0;
    const above = hf - stem - @as(f32, @floatFromInt(row));
    return std.math.clamp(above / (hf - stem), 0, 1);
}

// sprites this tall count as trees; their lower part is trunk
pub const tall = 48;
const trunk_share = 0.4;
const std = @import("std");

test "trees bend above the trunk only, grass from the base" {
    try std.testing.expectEqual(@as(f32, 0), up_of(60, 64));
    try std.testing.expectEqual(@as(f32, 0), up_of(40, 64));
    try std.testing.expect(up_of(5, 64) > 0.8);
    try std.testing.expect(up_of(14, 16) > 0 and up_of(15, 16) > 0);
}

test "the base never moves, the top leans at most one pixel" {
    for (0..600) |t| {
        const g = calm_blow(@intCast(t), 37, 12);
        try std.testing.expectEqual(@as(i32, 0), lean(g, 0, 2));
        try std.testing.expect(@abs(lean(g, 1, 1)) <= 1);
        try std.testing.expect(@abs(lean(g, 1, 2)) <= 2);
    }
}

test "no row flickers: a lean holds at least wind_ticks ticks" {
    var x: f32 = 0;
    while (x < 1600) : (x += 7) {
        for ([_]f32{ 0.3, 0.6, 1.0 }) |up| {
            var last = lean(blow(0, x, 40, 2), up, 2);
            var held: u32 = wind_ticks;
            for (1..60 * 60) |t| {
                const now = lean(blow(@intCast(t), x, 40, 2), up, 2);
                if (now != last) {
                    try std.testing.expect(held >= wind_ticks);
                    held = 0;
                }
                held += 1;
                last = now;
            }
        }
    }
}

// |blow| every wind step for 20 minutes at a spot
fn envelope(x: f32, y: f32, strength: f32) [20 * 60 * 10]f32 {
    var out: [20 * 60 * 10]f32 = undefined;
    for (&out, 0..) |*e, i| e.* = @abs(blow(@intCast(i * wind_ticks), x, y, strength));
    return out;
}

test "gusts come as events, not a breathing: the envelope forgets itself within 2 s" {
    for ([_][2]f32{ .{ 736, 432 }, .{ 96, 320 }, .{ 640, 480 } }) |at| {
        const e = envelope(at[0], at[1], 1);
        var mean: f32 = 0;
        for (e) |v| mean += v / e.len;
        var spread: f32 = 0;
        for (e) |v| spread += (v - mean) * (v - mean);
        var lag: usize = 2 * 10;
        while (lag <= 60 * 10) : (lag += 5) {
            var c: f32 = 0;
            for (e[0 .. e.len - lag], e[lag..]) |a, b| c += (a - mean) * (b - mean);
            const n: f32 = @floatFromInt(e.len);
            const k: f32 = @floatFromInt(e.len - lag);
            try std.testing.expect(c / spread * n / k < 0.5);
        }
    }
}

test "a calm day stays calm with sparse gusts, a windy spell bends the grass much of the time" {
    const at = [2]f32{ 736, 432 };
    for ([_]f32{ 1, 2 }) |strength| {
        const e = envelope(at[0], at[1], strength);
        var leaning: u32 = 0;
        var gusts_seen: u32 = 0;
        for (e[1..], e[0 .. e.len - 1]) |now, before| {
            leaning += @intFromBool(now > lean_tip);
            gusts_seen += @intFromBool(now > lean_tip and before <= lean_tip);
        }
        const share = @as(f32, @floatFromInt(leaning)) / e.len;
        if (strength == 1) {
            try std.testing.expect(share > 0.04 and share < 0.2);
            try std.testing.expect(gusts_seen > 20 * 2 and gusts_seen < 20 * 6);
        } else try std.testing.expect(share > 0.4);
    }
}

test "between giant trees a gust comes every 60 to 90 s, never two at once, none strong" {
    const spots = [_][2]f32{
        .{ 13072, 7344 }, .{ 12160, 7520 }, .{ 11840, 8000 }, .{ 13600, 8240 },
        .{ 12800, 7840 }, .{ 14080, 7584 }, .{ 12800, 7680 }, .{ 12640, 8080 },
    };
    const hours = 2;
    var gusts_seen: u32 = 0;
    for (spots) |at| {
        var blew = false;
        var last: ?usize = null;
        for (0..hours * 3600 * layout.ticks_per_second / wind_ticks) |i| {
            const now = -sheltered_blow(@intCast(i * wind_ticks), at[0], at[1], 1);
            try std.testing.expect(now > 0 and now <= sheltered_most);
            const blows = now > 0.45;
            if (blows and !blew) {
                if (last) |before| try std.testing.expect(i - before > 10 * 10);
                last = i;
                gusts_seen += 1;
            }
            blew = blows;
        }
    }
    const every = spots.len * hours * 3600 / gusts_seen;
    try std.testing.expect(every >= 60 and every <= 90);
}

test "the wind always blows west, never east of still nor past calm_most" {
    for (0..20 * 60 * 10) |i| {
        const t: u32 = @intCast(i * wind_ticks);
        const g = calm_blow(t, @floatFromInt(i % 1600), @floatFromInt(i % 900));
        try std.testing.expect(g < 0 and -g <= calm_most);
    }
}

test "a gust rolls west: the wind 40 px east blows a second earlier" {
    for (0..2000) |i| {
        const t: u32 = @intCast(i * wind_ticks + 600);
        const here = calm_blow(t, 500, 300);
        try std.testing.expectApproxEqAbs(here, calm_blow(t - 60, 500 + roll_px_s, 300), 1e-3);
    }
}

test "the memo blows the same bits as calm_blow, slots wrapping at tick 0 and far apart" {
    for ([_]u32{ 0, 5, 6, 179, 180, 123_456 }) |tick| {
        var memo: Memo = .init(tick);
        var x: f32 = -300;
        while (x < 9000) : (x += 37.5) {
            for ([_]f32{ -40, 0, 333.3, 2900 }) |y| {
                const want: u32 = @bitCast(calm_blow(tick, x, y));
                try std.testing.expectEqual(want, @as(u32, @bitCast(memo.calm_blow(x, y))));
            }
        }
    }
}
