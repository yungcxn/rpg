//! scales a blow shakes loose: they tumble, lie a moment in the grass, then swim home to him

const Motes = @This();

const trig = @import("engine:trig.zig");
const number = @import("../../../art/base/number.zig");

/// more at once than these take the oldest one's place
pub const most = 24;

pub const Mote = struct {
    live: bool = false,
    /// px on the ground, px over it, degrees it points
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    angle: f32 = 0,
    way: [2]f32 = .{ 0, 0 },
    rises: f32 = 0,
    ticks: u16 = 0,
    /// ticks since it fell
    lies: u16 = 0,
    seed: u8 = 0,

    pub fn is_down(self: *const Mote) bool {
        return self.lies > 0 and self.up <= 0.5;
    }
};

all: [most]Mote = @splat(.{}),
next: u8 = 0,
shed: u32 = 0,

pub fn sheds(self: *Motes, at: [2]f32, up: f32, count: usize) void {
    for (0..count) |_| {
        self.shed +%= 1;
        const nth: i32 = @intCast(self.shed % 997);
        const turn: f32 = @floatCast(number.noise(nth, 1, 2) * 360);
        const speed: f32 = @floatCast(0.5 + number.noise(nth, 2, 2));
        self.all[self.next] = .{
            .live = true,
            .at = at,
            .up = up,
            .angle = turn,
            .way = .{
                @floatCast(trig.cos(turn * radians) * speed),
                @floatCast(trig.sin(turn * radians) * speed * 0.5),
            },
            .rises = 0.6 + speed * 0.5,
            .seed = @intCast(self.shed % 99),
        };
        self.next = (self.next + 1) % most;
    }
}

/// `home`: where his feet are
pub fn step(self: *Motes, home: [2]f32) void {
    for (&self.all) |*mote| if (mote.live) {
        mote.ticks += 1;
        if (mote.lies == 0) {
            mote.at[0] += mote.way[0];
            mote.at[1] += mote.way[1];
            mote.up += mote.rises;
            mote.rises = @max(-1.1, mote.rises - 0.06);
            mote.angle += 9;
            if (mote.up > 0) continue;
            mote.up = 0;
            mote.lies = 1;
            continue;
        }
        mote.lies += 1;
        if (mote.lies < 10 + mote.seed % 12) continue;
        const off = [2]f32{ home[0] - mote.at[0], home[1] - mote.at[1] };
        const long = @sqrt(off[0] * off[0] + off[1] * off[1]);
        if (long < 8 or mote.lies > lost) {
            mote.live = false;
            continue;
        }
        const pace = @min(2.75, @as(f32, @floatFromInt(mote.lies)) * 0.06);
        for (&mote.at, off) |*at, left| at.* += left / long * pace;
        mote.up += (12 - mote.up) * 0.06;
        mote.angle = @floatCast(trig.atan2(off[1], off[0]) * (1 / radians));
    };
}
const lost = 240;
const radians = 3.14159 / @as(f32, 180);
