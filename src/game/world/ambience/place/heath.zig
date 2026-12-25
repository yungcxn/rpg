//! the heath's gust: where its heather lies, how the wind's front runs over it, what is heard

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const wind = @import("engine:shader/wind.zig");
const shader_hash = @import("engine:shader/hash.zig");
const panning = @import("engine:audio/panning.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const audio_sfx = @import("../../../audio/sfx.zig");
const Heard = @import("../Heard.zig");
const Where = @import("../Where.zig");

const second = layout.ticks_per_second;
/// px: heard no farther than this
const reach = 320.0;

/// a patch of the heath: 4 x 4 tiles, all heather
const patch_px = 4 * layout.tile_px;
const corner = [2]i32{ 588 * layout.tile_px, 676 * layout.tile_px };
const patches = [_][]const u8{
    "......................................",
    "......................................",
    "......................................",
    "..................................##..",
    "..####.............................##.",
    "#########...........................#.",
    "##############......................#.",
    "#################................#..#.",
    "##############...................####.",
    "###########.....................#####.",
    "...#######....................######..",
    ".........................###########..",
    "....................####..#####..###..",
    "....................####..#####..####.",
    "....................#################.",
    "....................#################.",
    ".....................##...#.....##....",
};

pub const Patch = struct {
    seed: u32,
    /// a spot in it, px
    at: [2]f32,
};

/// the patches that reach into a box, px
pub const Patches = struct {
    first: [2]i32,
    end: [2]i32,
    next_at: [2]i32,

    pub fn over(top_left: [2]f32, last: [2]f32) Patches {
        const first = place(top_left);
        const until = place(last);
        return .{
            .first = first,
            .end = .{
                @min(until[0] + 1, @as(i32, patches[0].len)),
                @min(until[1] + 1, @as(i32, patches.len)),
            },
            .next_at = first,
        };
    }

    fn place(at: [2]f32) [2]i32 {
        var out: [2]i32 = undefined;
        for (&out, at, corner) |*one, px, from| {
            one.* = @max(0, @divFloor(@as(i32, @intFromFloat(@floor(px))) - from, patch_px));
        }
        return out;
    }

    pub fn next(self: *Patches) ?Patch {
        while (self.next_at[1] < self.end[1]) : (self.next_at = .{
            self.first[0], self.next_at[1] + 1,
        }) {
            while (self.next_at[0] < self.end[0]) {
                const x = self.next_at[0];
                const y = self.next_at[1];
                self.next_at[0] += 1;
                if (patches[@intCast(y)][@intCast(x)] != '#') continue;
                const seed = shader_hash.scramble(@intCast(x | y << 16));
                return .{ .seed = seed, .at = .{
                    @floatFromInt(corner[0] + x * patch_px + 8 + @as(i32, @intCast(seed % 48))),
                    @floatFromInt(corner[1] + y * patch_px + 14 +
                        @as(i32, @intCast(seed >> 8 & 31))),
                } };
            }
        }
        return null;
    }
};

pub fn is_near(at: [2]f32) bool {
    const wide: f32 = @floatFromInt(corner[0] + @as(i32, patches[0].len) * patch_px);
    const high: f32 = @floatFromInt(corner[1] + @as(i32, patches.len) * patch_px);
    return at[0] > @as(f32, corner[0]) - reach and at[0] < wide + reach and
        at[1] > @as(f32, corner[1]) - reach and at[1] < high + reach;
}

/// broom stands in some patches
pub fn has_broom(patch: Patch) bool {
    return patch.seed >> 24 & 15 < 4;
}

// a gust touches down on a stretch of the heath and runs over it faster than the wind itself
// rolls (engine shader/wind.zig, 40 px a second): it meets the wind in the middle, and at both
// ends it slows down and dies
const stretch = 560.0;
const stretch_middle = 11220.0;
/// the share of the wind's own px in the middle of a stretch: a front runs 1 / this as fast
pub const quickens = 0.4;

/// the spot whose wind blows here
fn runs_at(x: f32) f32 {
    const stretches = (x - stretch_middle) / stretch;
    const which = @round(stretches);
    const off = stretches - which;
    const end = ninth(2 * off);
    const share = quickens * off + (1 - quickens) * 0.5 * end;
    return stretch_middle + stretch * (which + share);
}

// how late in a stretch a front dies: hardly before its end
fn ninth(x: f32) f32 {
    const squared = x * x;
    const fourth = squared * squared;
    return fourth * fourth * x;
}

/// the wind over the heather `ago` ticks back, at a strength of 1
pub fn front(memo: *wind.Memo, tick: u32, at: [2]f32, ago: f32) f32 {
    return @abs(memo.blow(runs_at(at[0]) + rolled(tick, ago), at[1], 1));
}

/// when the front came by a spot
pub const Passed = struct {
    memo: *wind.Memo,
    tick: u32,
    x: f32,
    y: f32,

    pub fn of(memo: *wind.Memo, tick: u32, at: [2]f32) Passed {
        return .{ .memo = memo, .tick = tick, .x = runs_at(at[0]), .y = at[1] };
    }

    /// where the wind is asked that blows there now
    pub fn wind_x(self: Passed) f32 {
        return self.x + rolled(self.tick, 0);
    }

    /// whether it was `least` or stronger there `ago` ticks back
    pub fn blew(self: Passed, ago: f32, least: f32) bool {
        return self.memo.blows(self.x + rolled(self.tick, ago), self.y, least);
    }
};

// the wind holds for 6 ticks: between them the front runs on
fn rolled(tick: u32, ago: f32) f32 {
    const since_step: f32 = @floatFromInt(tick % wind.wind_ticks);
    return (since_step - ago) * wind_px;
}

// px the wind rolls a tick
const wind_px = 40.0 / @as(f32, second);

/// px to each side the pines are heard from: two seconds of the front's way
const ear = 200.0;
const calm = 0.36;

pub fn sounds(out: *Heard, where: Where, _: f32) void {
    if (!is_near(where.at)) return;
    const strength = where.weather.gusts();
    var memo: wind.Memo = .init(where.tick);
    var sides: [3]f32 = undefined;
    for (&sides, [_]f32{ ear, 0, -ear }) |*side, off| {
        const at = [2]f32{ where.at[0] + off, where.at[1] };
        side.* = over_calm(strength * front(&memo, where.tick, at, 0));
    }
    // it is heard coming, hardly going
    sides[2] *= 0.4;
    const all = sides[0] + sides[1] + sides[2];
    const drive = @max(sides[1], 0.8 * @max(sides[0], sides[2]));
    const pan = if (all > 0) (sides[0] - sides[2]) / all else 0;
    out.levels.set(.pines, .{
        .gain = Mixer.full,
        .pan = @intFromFloat(pan * audio_sfx.widest * panning.side),
        .drive = Mixer.gain_of(@sqrt(drive)),
    });
    // the dry bells ring only where he stands
    out.levels.set(.bells, .{ .gain = Mixer.full, .drive = Mixer.gain_of(sides[1]) });
}

fn over_calm(blow: f32) f32 {
    return std.math.clamp((blow - calm) / (1.1 - calm), 0, 1);
}

test "air: a front runs over a stretch without a jump, two to three times the wind's own pace" {
    const t = std.testing;
    const low = stretch_middle - 1.5 * stretch;
    var x: f32 = low;
    while (x < low + 3 * stretch) : (x += 1) {
        const moved = runs_at(x + 1) - runs_at(x);
        try t.expect(moved > 0 and moved < 6.5);
    }
    // 4 px a film frame of 3 ticks or more, at him and 150 px to both sides
    for ([_]f32{ -150, -80, 0, 80, 150 }) |off| {
        const share = runs_at(stretch_middle + off + 1) - runs_at(stretch_middle + off);
        try t.expect(3 * wind_px / share >= 4);
    }
}

test "air: a patch's spot lies in it, a box holds only the patches it touches" {
    const t = std.testing;
    var one: Patches = .over(.{ 11000, 11500 }, .{ 11300, 11700 });
    var n: u32 = 0;
    while (one.next()) |patch| : (n += 1) {
        try t.expect(patch.at[0] > 11000 - patch_px and patch.at[0] < 11300 + patch_px);
        try t.expect(patch.at[1] > 11500 - patch_px and patch.at[1] < 11700 + patch_px);
    }
    try t.expect(n > 3 and n <= 6 * 5);
    var none: Patches = .over(.{ 0, 0 }, .{ 300, 200 });
    try t.expectEqual(null, none.next());
}
