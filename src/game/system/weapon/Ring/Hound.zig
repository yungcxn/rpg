//! one of the pack: in the grass, never seen whole but in a leap, under it where none can stand

const std = @import("std");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const game_overworld = @import("../../../overworld.zig");
const layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../../world/grid.zig");
const world_ground = @import("../../../world/ground.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Hound = @This();

/// px on the ground, and off it
at: @Vector(2, f32) = .{ 0, 0 },
lift: f32 = 0,
/// px of it the ground hides
sink: f32 = under,
/// px a tick it came
speed: @Vector(2, f32) = .{ 0, 0 },
way: Way = .right,
/// pictures its legs have run
stride: f32 = 0,
act: Act = .free,
/// ticks in the act
ticks: u16 = 0,
/// ticks a run up waits, a leap to a foe takes
span: u16 = 0,
/// how far its jaws stand open: its leap's pictures
jaw: Jaw = .shut,
/// where a leap starts and ends, and how high it goes
from: @Vector(2, f32) = .{ 0, 0 },
to: @Vector(2, f32) = .{ 0, 0 },
off: f32 = 0,
high: f32 = 0,
/// the foe it goes for, a leap on a line of its own takes the first it meets
foe: ?u8 = null,
errand: Errand = .rim,
/// its place on the ring, and how far it has run in there, 0 to 1
arc: f32 = 0,
join: f32 = 0,
/// px since it last left a print
trod: f32 = 0,

pub const Way = enum(u3) { right, down_right, down, down_left, left, up_left, up, up_right };
pub const Jaw = enum(u2) { shut, half, wide, bites };
/// free: the pack moves it; springs: at the foe at the rim; hangs: its teeth in it; lands: back
/// into the grass; lines_up, sweeps: on a line of its own
pub const Act = enum { free, springs, hangs, lands, lines_up, sweeps };
/// what a bite is for: thrown back into the ring, over him, or torn beside him as he breaks out
const Errand = enum { rim, over, beside };
pub const News = enum { none, leaps, shuts, tears, landed };

/// px the ground hides of one that runs, that wades, and of one gone under
const deep = 6;
const deep_wading = 8;
const under = 34;
/// past this nothing of it is seen
const seen_until = 27;

pub const spring_ticks = 10;
const spring_heard = 4;
const hang_ticks = 6;
const land_ticks = 12;
const run_up_ticks = 10;
pub const sweep_ticks = 22;

pub const Ground = enum { grass, bare, water, none };

/// what is there to stand in; none: a wall, a cliff, the deep
pub fn ground_at(solid: *const world_grid.Tiles.Solid, wetness: Wet, at: @Vector(2, f32)) Ground {
    const px: @Vector(2, i32) = @intFromFloat(@floor(at));
    const tile = @divFloor(px, @as(@Vector(2, i32), @splat(layout.tile_px)));
    if (world_grid.Tiles.is_solid_in(solid, tile[0], tile[1])) return .none;
    if (wetness.is_water(px)) return .water;
    const surface: world_ground.Surface =
        game_overworld.grids.surface[game_overworld.tile_index(px)];
    return if (surface == .grass) .grass else .bare;
}

pub fn free(self: *const Hound) bool {
    return self.act == .free and self.sink < seen_until;
}

pub fn seen(self: *const Hound) bool {
    return self.sink < seen_until;
}

pub fn in_air(self: *const Hound) bool {
    return switch (self.act) {
        .springs, .hangs, .lands, .sweeps => true,
        .free, .lines_up => false,
    };
}

pub fn runs(self: *const Hound) bool {
    return pace(self) > 0.7;
}

pub fn pace(self: *const Hound) f32 {
    return length(self.speed);
}

pub fn length(v: @Vector(2, f32)) f32 {
    return @sqrt(@reduce(.Add, v * v));
}

fn point(x: f32) @Vector(2, f32) {
    return @splat(x);
}

fn lerp(a: @Vector(2, f32), b: @Vector(2, f32), share: f32) @Vector(2, f32) {
    return a + (b - a) * point(share);
}

/// it is there, to its knees in the grass
pub fn stands_there(self: *Hound) void {
    self.sink = deep;
}

pub fn goes_under(self: *Hound) void {
    self.sink = under;
    self.speed = .{ 0, 0 };
}

/// away from where it was, up out of the ground at `spot`
pub fn comes_up(self: *Hound, spot: @Vector(2, f32)) void {
    self.at = spot;
    self.speed = .{ 0, 0 };
    self.sink = under;
}

/// at the foe at `target`, down again at `home`
pub fn spring(self: *Hound, foe: usize, target: @Vector(2, f32), home: @Vector(2, f32)) void {
    self.act = .springs;
    self.errand = .rim;
    self.ticks = 0;
    self.foe = @intCast(foe);
    self.from = self.at;
    self.to = home;
    self.off = self.lift;
    self.jaw = .shut;
    // from further off it takes longer
    const far = @max(0, length(target - self.at) - 34);
    self.span = spring_ticks + @as(u16, @intFromFloat(far / 5));
}

/// along the line `from` to `to`, `high` px at its most, `wait` ticks from now
pub fn line_up(
    self: *Hound,
    errand: Errand,
    from: @Vector(2, f32),
    to: @Vector(2, f32),
    high: f32,
    wait: u16,
) void {
    self.act = .lines_up;
    self.errand = errand;
    self.ticks = 0;
    self.span = run_up_ticks + wait;
    self.foe = null;
    self.off = 0;
    self.high = high;
    self.from = from;
    self.to = to;
    self.jaw = .shut;
}

/// to where it goes: 1 right, -1 left
pub fn side(self: *const Hound) f32 {
    return if (self.way == .left) -1 else 1;
}

/// a tick of what it does by itself; `target`: where the foe it goes for stands now, the px from
/// that foe's middle its body keeps
pub fn step(self: *Hound, target: ?@Vector(2, f32), keeps: f32) News {
    const was = self.at;
    defer if (self.act != .free) {
        self.speed = self.at - was;
    };
    const news = self.go(target, keeps);
    self.ticks +%= 1;
    return news;
}

fn go(self: *Hound, target: ?@Vector(2, f32), keeps: f32) News {
    const tick: f32 = @floatFromInt(self.ticks);
    switch (self.act) {
        .free => {},
        .springs => {
            const share = (tick + 1) / @as(f32, @floatFromInt(self.span));
            if (target) |foe| {
                self.looks(foe[0] - self.from[0]);
                const beside: @Vector(2, f32) = .{ foe[0] - self.side() * keeps, foe[1] + 2 };
                self.at = lerp(self.from, beside, share);
            }
            self.lift = 3 * share + 24 * share * (1 - share);
            self.jaw = if (self.ticks + 6 < self.span) .half else .wide;
            if (self.ticks + 1 >= self.span) {
                self.enter(.hangs);
                self.jaw = .bites;
                return .shuts;
            }
            if (self.ticks + 1 + spring_heard + 2 == self.span) return .leaps;
        },
        .hangs => {
            // it is carried on toward where it comes down
            self.at[0] += (self.to[0] - self.at[0]) * 0.03;
            if (self.ticks + 1 < hang_ticks) return .none;
            self.enter(.lands);
            self.from = self.at;
            self.off = self.lift;
            return .tears;
        },
        .lands => {
            const share = (tick + 1) / land_ticks;
            self.at = lerp(self.from, self.to, share);
            self.lift = self.off * (1 - share) + 18 * share * (1 - share);
            if (self.ticks > 4) self.jaw = .shut;
            if (self.ticks + 1 < land_ticks) return .none;
            self.down();
            return .landed;
        },
        .lines_up => {
            // there in ten ticks, then it waits in the grass
            const by = (self.from - self.at) * point(1 / @max(1, run_up_ticks - tick));
            self.at += by;
            self.turns(by);
            if (self.ticks + 1 < self.span) return .none;
            self.enter(.sweeps);
            self.from = self.at;
            self.looks(self.to[0] - self.from[0]);
            return .leaps;
        },
        .sweeps => {
            const share = (tick + 1) / sweep_ticks;
            self.at = lerp(self.from, self.to, share);
            const arc = share * (1 - share);
            self.lift = if (self.high > 20) 4 * self.high * arc else @min(1, 5 * arc) * self.high;
            if (self.ticks + 1 < sweep_ticks) return .none;
            self.down();
            return .landed;
        },
    }
    return .none;
}

fn enter(self: *Hound, act: Act) void {
    self.act = act;
    // the step that enters it counts one on
    self.ticks = std.math.maxInt(u16);
}

// in the grass again, to its knees at first
fn down(self: *Hound) void {
    self.act = .free;
    self.lift = 0;
    self.sink = 2;
    self.jaw = .shut;
    self.foe = null;
    self.join = 0.35;
}

fn looks(self: *Hound, across: f32) void {
    self.way = if (across < 0) .left else .right;
}

/// `ground` where it stands and `ahead` of it; `goes`: it is called off
pub fn settles(self: *Hound, ground: Ground, ahead: Ground, goes: bool) void {
    const called = goes or ground == .none or ahead == .none;
    const stands: f32 = if (ground == .water) deep_wading else deep;
    const rests: f32 = if (called) under else stands;
    const wants = if (self.in_air()) 0 else rests;
    const share: f32 = if (wants < self.sink) (if (self.in_air()) 0.45 else 0.16) else 0.16;
    self.sink += (wants - self.sink) * share;
}

/// moved to `at` by the pack
pub fn moved(self: *Hound, at: @Vector(2, f32)) void {
    self.speed = at - self.at;
    self.at = at;
    self.turns(self.speed);
}

fn turns(self: *Hound, by: @Vector(2, f32)) void {
    const fast = length(by);
    self.stride += if (fast > 0.17) std.math.clamp(fast * 0.14, 0.12, 0.42) else 0;
    if (self.stride >= 12) self.stride -= 12;
    if (fast > 0.17) self.way = facing(self.way, by);
}

// one of eight, it keeps the one it has a little longer
fn facing(now: Way, by: @Vector(2, f32)) Way {
    const across = @abs(by[0]);
    const down_px = @abs(by[1]) * 1.25;
    const flat: f32 = if (now == .right or now == .left) 0.5 else 0.34;
    const steep: f32 = if (now == .up or now == .down) 0.5 else 0.34;
    if (down_px < across * flat) return if (by[0] > 0) .right else .left;
    if (across < down_px * steep) return if (by[1] > 0) .down else .up;
    if (by[1] > 0) return if (by[0] > 0) .down_right else .down_left;
    return if (by[0] > 0) .up_right else .up_left;
}

const Strips = wolf_pack.Of(.hound);
const sizes = wolf_pack.levels;

/// its picture; `nth` of the pack at `level`, `idle` ticks of its own clock
pub fn frame(self: *const Hound, nth: usize, level: u2, idle: u32) *const wolf_pack.Frame {
    const size = size_of[level - 1][nth];
    const facing_, const slant = switch (self.way) {
        .right, .left => .{ wolf_pack.Facing.right, false },
        .down_right, .down_left => .{ wolf_pack.Facing.down, true },
        .down => .{ wolf_pack.Facing.down, false },
        .up_right, .up_left => .{ wolf_pack.Facing.up, true },
        .up => .{ wolf_pack.Facing.up, false },
    };
    const fast = self.pace();
    const kind: Kind, const at: usize = of: {
        if (self.in_air()) break :of .{ .leap, leap_frame(self.jaw, self.ticks) };
        const stride = self.stride;
        if (fast > 0.7) break :of .{ if (slant) .run_slant else .run, wrapped(stride, 6) };
        if (fast > 0.17) break :of .{ if (slant) .walk_slant else .walk, wrapped(stride, 4) };
        break :of .{ .watch, watches(idle) };
    };
    const level_facing = if (kind == .leap or (kind == .watch and slant)) .right else facing_;
    const strip = Strips.strip(strips[size][@backingInt(kind)], level, level_facing);
    return &wolf_pack.frames[strip.first + at];
}

/// drawn mirrored
pub fn mirrored(self: *const Hound) bool {
    return switch (self.way) {
        .left, .down_left, .up_left => true,
        .right, .down_right, .up_right, .down, .up => false,
    };
}

fn wrapped(stride: f32, comptime count: usize) usize {
    return @as(usize, @intFromFloat(stride)) % count;
}

// the head up for a while, then down in the grass
fn watches(idle: u32) usize {
    const part = idle % 240;
    if (part < 100) return 0;
    return if (part < 112 or part > 228) 1 else 2;
}

fn leap_frame(jaw: Jaw, ticks: u16) usize {
    const other = @as(usize, ticks / 2) & 1;
    return switch (jaw) {
        .shut => other,
        .half => 2 + other,
        .wide => 4 + other,
        .bites => 6,
    };
}

const Kind = enum { run, run_slant, walk, walk_slant, watch, leap };
const strips = blk: {
    var out: [sizes][std.enums.values(Kind).len]Strips.Move = undefined;
    for (&out, 0..) |*row, size| for (row, 0..) |*move, kind| {
        const name = @tagName(@as(Kind, @fromBackingInt(@intCast(kind)))) ++ [1]u8{'0' + size};
        move.* = @field(Strips.Move, name);
    };
    break :blk out;
};
/// which of a level's sizes each is
const size_of = [wolf_pack.levels][most]u2{
    @splat(0),
    .{ 0, 1, 1, 1, 1, 1, 1 },
    .{ 0, 1, 2, 1, 2, 1, 1 },
};
pub const most = 7;
pub const count_of = [wolf_pack.levels]usize{ 1, 3, 7 };
/// px each of the third level's runs deeper
const deeper = [most]f32{ 0, 0, 0, 4, 0, 4, 5 };

/// px of it under the ground as it is drawn
pub fn hidden(self: *const Hound, nth: usize, level: u2) f32 {
    if (self.in_air()) return self.sink;
    const more: f32 = if (level == wolf_pack.levels) deeper[nth] else 0;
    return self.sink + more * @min(1, self.sink / deep);
}

test "it runs the way it goes, mirrored to the left, slant between" {
    const t = std.testing;
    var hound: Hound = .{};
    const ways = [_]struct { @Vector(2, f32), Way, bool }{
        .{ .{ 2, 0.1 }, .right, false },
        .{ .{ -2, 1.5 }, .down_left, true },
        .{ .{ 0.1, -2 }, .up, false },
        .{ .{ 1.5, -1.5 }, .up_right, false },
    };
    for (ways) |way| {
        hound.moved(hound.at + way[0]);
        try t.expectEqual(way[1], hound.way);
        try t.expectEqual(way[2], hound.mirrored());
    }
}

test "a spring shuts on the foe, tears and is in the grass again where it was told to" {
    const t = std.testing;
    var hound: Hound = .{ .at = .{ 100, 50 }, .sink = deep };
    hound.spring(3, .{ 125, 50 }, .{ 150, 60 });
    var seen_news: [5]u8 = @splat(0);
    while (hound.act != .free) {
        const news = hound.step(.{ 125, 50 }, 15);
        seen_news[@backingInt(news)] += 1;
        hound.settles(.grass, .grass, false);
        if (news == .shuts) try t.expect(@abs(hound.at[0] - 110) < 1);
    }
    try t.expectEqual([4]u8{ 1, 1, 1, 1 }, seen_news[1..5].*);
    try t.expectEqual(@Vector(2, f32){ 150, 60 }, hound.at);
    try t.expectEqual(0, hound.lift);
    try t.expect(hound.sink < deep);
}

test "every one of each level has a picture in every act and way" {
    const t = std.testing;
    for (count_of, 1..) |count, level| for (0..count) |nth| {
        for (std.enums.values(Way)) |way| for ([_]f32{ 0, 0.4, 2 }) |fast| {
            const hound: Hound = .{ .way = way, .speed = .{ fast, 0 }, .stride = 11.9 };
            try t.expect(hound.frame(nth, @intCast(level), 105).pieces > 0);
        };
        const leaper: Hound = .{ .act = .sweeps, .jaw = .bites };
        try t.expect(leaper.frame(nth, @intCast(level), 0).pieces > 0);
    };
}

test "at a wall it goes under and is not seen, past it it comes up again" {
    const t = std.testing;
    var hound: Hound = .{ .sink = deep };
    for (0..20) |_| hound.settles(.none, .none, false);
    try t.expect(!hound.seen());
    for (0..30) |_| hound.settles(.grass, .grass, false);
    try t.expect(@abs(hound.sink - deep) < 1);
}
