//! the furrow the iron tears: short gouges one after the other, the grass closes them again

cuts: [most]Cut = @splat(.{}),
next: u16 = 0,
lanes: [lanes_most]Lane = @splat(.{}),
/// where it tore last, px as seen
at: [2]f64 = .{ 0, 0 },
/// ticks since then
since: u8 = parted,
/// px to the next clod beside it
clod: i16 = 3,
rolls: number.Rolls = .init(7),

const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");

// the rule is gouge in agent/workfiles/art/zombie/irons.py
const Furrow = @This();
pub const most = 448;
/// ticks a px of it stays at most
pub const stays = 84;
const lanes_most = 2;
const open_most = 3;
/// ticks without a cut till the next one begins anew
const parted = 5;

/// a px of its way: so many px across it are torn
pub const Cut = struct {
    at: [2]f32 = .{ 0, 0 },
    /// across it
    side: [2]f32 = .{ 0, 0 },
    /// px, below 0: a clod beside it
    wide: f32 = 0,
    age: u8 = gone,
    seed: u8 = 0,
    hot: bool = false,
    const gone = 255;

    pub fn live(self: *const Cut) bool {
        return self.age < stays;
    }
};

const Gouge = struct { px: u8 = 0, long: u8 = 0, off: f64 = 0, wide: f64 = 0, drifts: f64 = 0 };
const Lane = struct {
    open: [open_most]Gouge = @splat(.{}),
    /// px till the next one begins
    due: f64 = 0,
    last_off: f64 = 0,
};

pub fn step(self: *Furrow) void {
    for (&self.cuts) |*cut| cut.age +|= 1;
    self.since +|= 1;
}

const Tear = struct { wide: f64, hot: bool, lanes: []const f64 };

/// the iron tore its way to `to`, px as seen
pub fn tears(self: *Furrow, to: [2]f64, how: Tear) void {
    const from = self.at;
    const off = [2]f64{ to[0] - from[0], to[1] - from[1] };
    const far = trig.hypot(off[0], off[1]);
    if (self.since > parted or far > 16) {
        self.at = to;
        self.since = 0;
        self.clod = 3;
        self.lanes = @splat(.{});
        return;
    }
    self.since = 0;
    if (far < 1) return;
    self.at = to;
    const right: f64 = if (off[0] >= 0) 1 else -1;
    const side = [2]f64{ -off[1] / far * right, @abs(off[0]) / far };
    const steps = number.count_of(far);
    for (1..steps + 1) |nth| {
        const share = @as(f64, @floatFromInt(nth)) / @as(f64, @floatFromInt(steps));
        const spot = [2]f64{
            number.mix(from[0], to[0], share),
            number.mix(from[1], to[1], share),
        };
        self.clod -= 1;
        for (how.lanes, self.lanes[0..how.lanes.len]) |base, *lane| {
            if (lane.due <= 0) self.begins(lane, how.wide);
            lane.due -= 1;
            for (&lane.open) |*gouge| if (gouge.long > 0) {
                const px: f64 = @floatFromInt(gouge.px);
                const long: f64 = @floatFromInt(gouge.long);
                const swells = trig.sin((px + 0.7) / (long + 1.4) * std.math.pi);
                self.put(spot, side, .{
                    .off = base + gouge.off + px * gouge.drifts,
                    .wide = gouge.wide * swells,
                    .hot = how.hot,
                });
                gouge.px += 1;
                if (gouge.px > gouge.long) gouge.long = 0;
            };
        }
        if (self.clod <= 0) self.beside(spot, side, how.lanes);
    }
}

// a new one, never at the height of the last
fn begins(self: *Furrow, lane: *Lane, wide: f64) void {
    const long = self.rolls.whole(7, 15);
    var off: f64 = @floatFromInt(self.rolls.whole(-1, 2));
    while (@abs(off - lane.last_off) <= 1) off = if (off >= 2) -1 else off + 1;
    lane.last_off = off;
    lane.due = @round(@as(f64, @floatFromInt(long)) * self.rolls.between(0.6, 1.15));
    const shares = [_]f64{ 0.6, 0.85, 1.15 };
    const free = for (&lane.open) |*gouge| {
        if (gouge.long == 0) break gouge;
    } else &lane.open[0];
    free.* = .{
        .long = @intCast(long),
        .off = off,
        .wide = wide * shares[self.rolls.below(shares.len)],
        .drifts = self.rolls.between(-0.2, 0.2),
    };
}

fn beside(self: *Furrow, spot: [2]f64, side: [2]f64, lanes: []const f64) void {
    self.clod = @intCast(self.rolls.whole(13, 30));
    const over = if (self.rolls.unit() < 0.5) lanes[0] - 4 else lanes[lanes.len - 1] + 5;
    self.put(spot, side, .{ .off = over + self.rolls.between(-1, 1), .wide = -1, .hot = false });
}

const Put = struct { off: f64, wide: f64, hot: bool };

fn put(self: *Furrow, spot: [2]f64, side: [2]f64, own: Put) void {
    self.cuts[self.next] = .{
        .at = .{
            @floatCast(spot[0] + side[0] * own.off),
            @floatCast(spot[1] + side[1] * own.off),
        },
        .side = .{ @floatCast(side[0]), @floatCast(side[1]) },
        .wide = @floatCast(own.wide),
        .age = 0,
        .seed = self.rolls.below(99),
        .hot = own.hot,
    };
    self.next = (self.next + 1) % most;
}

test "irons: a furrow is cut px for px where it goes, a jump begins a new one, it closes" {
    const t = std.testing;
    var furrow: Furrow = .{};
    const how: Tear = .{ .wide = 3, .hot = false, .lanes = &.{ -2, 3 } };
    for (0..40) |nth| {
        furrow.step();
        furrow.tears(.{ @floatFromInt(2 * nth), 50 }, how);
    }
    var count: usize = 0;
    for (&furrow.cuts) |*cut| {
        if (!cut.live()) continue;
        count += 1;
        try t.expect(@abs(cut.at[1] - 50) < 14 and cut.at[0] >= 0 and cut.at[0] <= 80);
    }
    try t.expect(count > 78);
    const before = furrow.next;
    furrow.tears(.{ 200, 50 }, how);
    try t.expectEqual(before, furrow.next);
    for (0..stays) |_| furrow.step();
    for (&furrow.cuts) |*cut| try t.expect(!cut.live());
}
