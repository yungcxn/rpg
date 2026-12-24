//! a fixed pool of short lived particles in fixed point, generic over a game's kinds: motion only

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const fixed = @import("engine:fixed.zig");
const wind = @import("engine:shader/wind.zig");

// fixed point state, packed to what it must hold: ground x, y in 1/32 px over a map of any size,
// the height in 1/32 px (u16, up to 2048 px), speeds in 1/256 px a tick (i16, up to 128 px)
pub const pos_one = 32;
pub const vel_one = 256;
const vel_per_pos = vel_one / pos_one;
const sub_per_pos = fixed.one / pos_one;

// what the wind blows light things at, px a tick per unit of the wind: a calm day's breeze
// drifts them slowly west, a gust sweeps them along
const wind_px = 0.5;
const min_bounce = 0.4;
// a leaf's swing: 1/256 turn a tick (a swing in 64 ticks), and how far its sinking speeds
// up through the middle and turns to a rise at the ends (a share of `fall`)
const swing_step = 4;
const swing_lift = 1.2;
const turn_steps = 256;
// the sine table's amplitude
const sine_scale = 256;
const quarter_turn = 64;
// shares (drag, bounce, grip, wind, lift) are fixed point with 8 fractional bits
const share_bits = 8;
const share_one = 1 << share_bits;
// each leaf sinks at 7/8 to 9/8 of its kind's pace: a base plus the pick's top six bits / 4
const pace_base = 224;
const pace_pick_shift = 2;
// ground motion is squashed in y like the view
pub const view_squash = 0.6;
// what a ring spreads across: the screen's plane (a blow in the air) or the ground
pub const Plane = enum { screen, ground };
// a spray's picks are a third either side of what was asked
const spray_low = 0.67;
const spray_high = 1.33;
const range_steps = 1024;
// a fling's drops stray up to this far (radians) off its line, each by its place in it, so two
// flings alike lie one on the other
const fling_stray = 0.06;
const fling_stray_step = 2.4;
// a landed drop's flecks: sideways and up, px a tick
const fleck_speed = 0.3;
const fleck_up = 0.6;
const seed_salt = 0x5eed;
const rand_salt = 0x2545;

// the wind the grass and crowns sway in (`shader_wind.blow`) at a world spot, px a tick (+ right)
pub fn wind_speed_at(tick: u32, at: [2]f32, strength: f32) f32 {
    return wind.blow(tick, at[0], at[1], strength) * wind_px;
}

/// wind_speed_at for many spots of one tick (`memo` holds the tick)
pub fn wind_speed_in(memo: *wind.Memo, at: [2]f32, strength: f32) f32 {
    return memo.blow(at[0], at[1], strength) * wind_px;
}

// where a leaf is in its swing, a 1/256 turn: 0 the middle going right, 64 the right end
pub fn swing(age: u8, vary: u8) u8 {
    return vary +% age *% swing_step;
}

// sin of a 1/256 turn, times `sine_scale`
const sine = blk: {
    var table: [turn_steps]i32 = undefined;
    for (&table, 0..) |*entry, i| {
        const angle = @as(f64, @floatFromInt(i)) * std.math.tau / turn_steps;
        entry.* = @intFromFloat(@round(@sin(angle) * sine_scale));
    }
    break :blk table;
};

fn to_pos(px: f32) u16 {
    return @intFromFloat(std.math.clamp(@round(px * pos_one), 0, std.math.maxInt(u16)));
}

// subpixels to the pool's ground units, the nearest
fn pos_of(subpixels: i32) u32 {
    return @intCast(@max(0, @divFloor(subpixels + sub_per_pos / 2, sub_per_pos)));
}

fn to_vel(px_per_tick: f32) i16 {
    const limit: f32 = std.math.maxInt(i16);
    return @intFromFloat(std.math.clamp(@round(px_per_tick * vel_one), -limit, limit));
}

fn moved(pos: u32, speed: i32) u32 {
    return @intCast(@max(0, @as(i32, @intCast(pos)) + @divTrunc(speed, vel_per_pos)));
}

// `specs` is an EnumArray over Id whose specs hold, per kind: life [2]u8 (ticks, both ends
// in), gravity (z speed lost a tick), drag (speed kept a tick), bounce (the share of a fall
// faster than `min_bounce` it bounces back up with), grip (the ground speed kept landing),
// splash ?Id (it dies landing into two of those), wind (the share of the gap to the wind's
// speed it takes up a tick in the air), flutter and fall (a falling leaf swinging that many
// px side to side as it sinks `fall` px a tick, fastest through the swing's middle, rising a
// little at its ends)
pub fn Pool(comptime Id: type, comptime specs: anytype, comptime max: u8) type {
    // per kind, fixed point
    const Motion = struct {
        gravity: i32,
        drag: i32,
        bounce: i32,
        grip: i32,
        splash: ?Id,
        wind: i32,
        flutter: i32,
        fall: i32,
    };
    const motion = comptime blk: {
        var table: std.enums.EnumArray(Id, Motion) = undefined;
        const swing_rad = std.math.tau * swing_step / @as(f64, turn_steps);
        for (std.enums.values(Id)) |kind| {
            const spec = specs.get(kind);
            table.set(kind, .{
                .gravity = @round(spec.gravity * vel_one),
                .drag = @round(spec.drag * share_one),
                .bounce = @round(spec.bounce * share_one),
                .grip = @round(spec.grip * share_one),
                .splash = spec.splash,
                .wind = @round(spec.wind * share_one),
                .flutter = @round(spec.flutter * swing_rad * vel_one),
                .fall = @round(spec.fall * vel_one),
            });
        }
        break :blk table;
    };
    const min_bounce_q: i32 = @round(min_bounce * vel_one);
    const swing_lift_q: i32 = @round(swing_lift * share_one);

    // a compact struct of arrays: 16 bytes a particle
    return struct {
        const Self = @This();

        // a step's touchdowns: falls and bounces reaching the ground, at ground x, y
        pub const Touch = struct { x: u32, y: u32, kind: Id };
        pub const Touches = struct {
            at: [max]Touch = undefined,
            n: u8 = 0,

            pub fn slice(self: *const Touches) []const Touch {
                return self.at[0..self.n];
            }
        };

        x: [max]u32 = undefined,
        y: [max]u32 = undefined,
        z: [max]u16 = undefined,
        vx: [max]i16 = undefined,
        vy: [max]i16 = undefined,
        vz: [max]i16 = undefined,
        age: [max]u8 = undefined,
        life: [max]u8 = undefined,
        kind: [max]Id = undefined,
        // a per particle pick: its swing phase and pace; the game reads the rest of its bits
        vary: [max]u8 = undefined,
        n: u8 = 0,
        rng: u32 = 0,
        // the tick being stepped
        tick: u32 = 0,

        pub fn seed(self: *Self, tick: u32) void {
            self.rng = Rng.mix(tick, seed_salt);
            self.tick = tick;
        }

        // no wind memo here: a tick moves only a few riders, fewer than its setup pays for
        // (perf ab 2026-12-18: particles 7-12 % slower with it)
        fn wind_speed(self: *const Self, i: usize, gusts: f32) i32 {
            return to_vel(wind_speed_at(self.tick, self.ground(i), gusts));
        }

        pub fn rand(self: *Self) u32 {
            self.rng = Rng.mix(self.rng, rand_salt);
            return self.rng;
        }

        pub fn range(self: *Self, lo: f32, hi: f32) f32 {
            const pick: f32 = @floatFromInt(self.rand() % range_steps);
            return lo + (hi - lo) * pick / (range_steps - 1);
        }

        // true about once in `n` calls
        pub fn chance(self: *Self, n: u32) bool {
            return self.rand() % n == 0;
        }

        // one particle at ground point `at` (subpixels, engine/fixed.zig), `z` px up, speed
        // `vel` (x, y, up) px a tick; a full pool drops it
        pub fn emit(self: *Self, kind: Id, at: @Vector(2, i32), z: f32, vel: [3]f32) void {
            self.put(kind, pos_of(at[0]), pos_of(at[1]), to_pos(z), vel);
        }

        fn put(self: *Self, kind: Id, x: u32, y: u32, z: u16, vel: [3]f32) void {
            if (self.n == max) return;

            const spec = specs.getPtrConst(kind);
            const i = self.n;
            self.x[i] = x;
            self.y[i] = y;
            self.z[i] = z;
            self.vx[i] = to_vel(vel[0]);
            self.vy[i] = to_vel(vel[1]);
            self.vz[i] = to_vel(vel[2]);
            self.age[i] = 0;
            const life_span = spec.life[1] - spec.life[0] + 1;
            self.life[i] = spec.life[0] + @as(u8, @intCast(self.rand() % life_span));
            self.kind[i] = kind;
            self.vary[i] = @truncate(self.rand());
            self.n += 1;
        }

        // `n` particles from `at`, `z` up, flying along `dir` (radians, 0 = right, y down)
        // within `spread` either side, `speed` px per tick on the ground and `up` px per tick
        // up, each ± a third; the ground motion is squashed in y like the view
        // noinline: ~169 call sites would each carry its own sincosf loop
        pub noinline fn spray(
            self: *Self,
            kind: Id,
            at: @Vector(2, i32),
            z: f32,
            n: usize,
            dir: f32,
            spread: f32,
            speed: f32,
            up: f32,
        ) void {
            for (0..n) |_| {
                const angle = dir + self.range(-spread, spread);
                const along = speed * self.range(spray_low, spray_high);
                const vz = up * self.range(spray_low, spray_high);
                const ground_vel = [2]f32{ @cos(angle) * along, @sin(angle) * along * view_squash };
                self.emit(kind, at, z, .{ ground_vel[0], ground_vel[1], vz });
            }
        }

        /// `n` at even turns round `at`, `z` up, the first along `turn` (radians, 0 = right, y
        /// down), each starting `start` px out on its way, every other one at the `short` share
        /// of `speed` px a tick: across the screen (right and up) or along the ground, squashed
        /// in y like the view
        pub fn ring(
            self: *Self,
            kind: Id,
            at: @Vector(2, i32),
            z: f32,
            n: usize,
            turn: f32,
            start: f32,
            speed: f32,
            short: f32,
            plane: Plane,
        ) void {
            const turns: f32 = @floatFromInt(n);
            for (0..n) |k| {
                const angle = turn + std.math.tau * @as(f32, @floatFromInt(k)) / turns;
                const along = if (k % 2 == 1) speed * short else speed;
                const way = [2]f32{ @cos(angle), @sin(angle) };
                const vel: [3]f32 = switch (plane) {
                    .screen => .{ way[0] * along, 0, -way[1] * along },
                    .ground => .{ way[0] * along, way[1] * along * view_squash, 0 },
                };
                const out: [3]f32 = switch (plane) {
                    .screen => .{ way[0] * start, 0, -way[1] * start },
                    .ground => .{ way[0] * start, way[1] * start * view_squash, 0 },
                };
                const spot = at + fixed.from_floats(.{ out[0], out[1] });
                self.emit(kind, spot, @max(0, z + out[2]), vel);
            }
        }

        /// `n` flung along `dir` at once in one line: the lead at `speed`, each next one slower
        /// down to the `tail` share and rising less, so the jet stretches out as it flies and
        /// comes down drop by drop, the slowest first and nearest
        pub fn fling(
            self: *Self,
            kind: Id,
            at: @Vector(2, i32),
            z: f32,
            n: usize,
            dir: f32,
            speed: f32,
            tail: f32,
            up: f32,
        ) void {
            for (0..n) |k| {
                const along_line: f32 = if (n == 1) 0 else @as(f32, @floatFromInt(k)) /
                    @as(f32, @floatFromInt(n - 1));
                const share = 1 - (1 - tail) * along_line;
                const stray = @sin(@as(f32, @floatFromInt(k)) * fling_stray_step) * fling_stray;
                const angle = dir + stray;
                const along = speed * share;
                const ground_vel = [2]f32{ @cos(angle) * along, @sin(angle) * along * view_squash };
                self.emit(kind, at, z, .{ ground_vel[0], ground_vel[1], up * @sqrt(share) });
            }
        }

        // all around `at`
        pub fn burst(
            self: *Self,
            kind: Id,
            at: @Vector(2, i32),
            z: f32,
            n: usize,
            speed: f32,
            up: f32,
        ) void {
            self.spray(kind, at, z, n, 0, std.math.pi, speed, up);
        }

        pub fn count(self: *const Self, kind: Id) usize {
            var total: usize = 0;
            for (self.kind[0..self.n]) |other| total += @intFromBool(other == kind);
            return total;
        }

        // particle i's ground point and height, px
        pub fn ground(self: *const Self, i: usize) [2]f32 {
            const x: f32 = @floatFromInt(self.x[i]);
            const y: f32 = @floatFromInt(self.y[i]);
            return .{ x / pos_one, y / pos_one };
        }

        pub fn height(self: *const Self, i: usize) f32 {
            const z: f32 = @floatFromInt(self.z[i]);
            return z / pos_one;
        }

        // one tick in integers (the wind aside): move, ride the wind, swing, fall, bounce,
        // age; the dead leave (the rest keep their order), drops that landed burst into flecks;
        // what touched down this tick into `touches` (the caller's: a returned 962 B is a copy a
        // tick); `gusts` the weather's wind strength
        pub fn step(self: *Self, gusts: f32, touches: *Touches) void {
            touches.n = 0;
            var keep: u8 = 0;

            for (0..self.n) |i| {
                const moves = motion.getPtrConst(self.kind[i]);
                const airborne = self.z[i] > 0;

                var vx = @as(i32, self.vx[i]) * moves.drag >> share_bits;
                var vy = @as(i32, self.vy[i]) * moves.drag >> share_bits;
                var vz = (@as(i32, self.vz[i]) * moves.drag >> share_bits) - moves.gravity;

                if (moves.wind > 0 and airborne) {
                    vx += (self.wind_speed(i, gusts) - vx) * moves.wind >> share_bits;
                }

                var sideways: i32 = 0;
                if (moves.flutter > 0 and airborne) {
                    const phase = swing(self.age[i], self.vary[i]);
                    sideways = @divTrunc(moves.flutter * sine[phase +% quarter_turn], sine_scale);
                    const pace = pace_base + @as(i32, self.vary[i] >> pace_pick_shift);
                    const fall = moves.fall * pace >> share_bits;
                    const lift = swing_lift_q * sine[phase *% 2 +% quarter_turn] >> share_bits;
                    vz = -(fall * (share_one + lift) >> share_bits);
                }

                self.x[i] = moved(self.x[i], vx + sideways);
                self.y[i] = moved(self.y[i], vy);
                const z = @as(i32, self.z[i]) + @divTrunc(vz, vel_per_pos);
                self.age[i] += 1;
                var alive = self.age[i] < self.life[i];

                const falls = moves.gravity > 0 or moves.flutter > 0;
                if (z <= 0 and falls) {
                    if (airborne) {
                        const at: Touch = .{ .x = self.x[i], .y = self.y[i], .kind = self.kind[i] };
                        touches.at[touches.n] = at;
                        touches.n += 1;
                    }
                    if (moves.splash != null) alive = false;
                    const bounces = moves.bounce > 0 and vz < -min_bounce_q;
                    vx = vx * moves.grip >> share_bits;
                    vy = vy * moves.grip >> share_bits;
                    vz = if (bounces) -vz * moves.bounce >> share_bits else 0;
                }

                self.z[i] = @intCast(std.math.clamp(z, 0, std.math.maxInt(u16)));
                self.vx[i] = @intCast(vx);
                self.vy[i] = @intCast(vy);
                const vz_max = std.math.maxInt(i16);
                self.vz[i] = @intCast(std.math.clamp(vz, -vz_max, vz_max));

                if (!alive) continue;
                self.move(keep, i);
                keep += 1;
            }
            self.n = keep;

            for (touches.slice()) |touch| {
                const splash_kind = motion.getPtrConst(touch.kind).splash orelse continue;
                self.put(splash_kind, touch.x, touch.y, 0, .{ -fleck_speed, 0, fleck_up });
                self.put(splash_kind, touch.x, touch.y, 0, .{ fleck_speed, 0, fleck_up });
            }
        }

        // a test's tick: the touchdowns by value
        pub fn stepped(self: *Self, gusts: f32) Touches {
            var touches: Touches = undefined;
            self.step(gusts, &touches);
            return touches;
        }

        fn move(self: *Self, to: usize, from: usize) void {
            if (to == from) return;
            const fields = .{ "x", "y", "z", "vx", "vy", "vz", "age", "life", "kind", "vary" };
            inline for (fields) |field| @field(self, field)[to] = @field(self, field)[from];
        }
    };
}

const TestId = enum { spark, drop, fleck, ember, mote, speck };
const TestSpec = struct {
    life: [2]u8,
    gravity: f32 = 0.16,
    drag: f32 = 1,
    bounce: f32 = 0,
    grip: f32 = 0.5,
    splash: ?TestId = null,
    wind: f32 = 0,
    flutter: f32 = 0,
    fall: f32 = 0,
};
const test_specs = std.enums.EnumArray(TestId, TestSpec).init(.{
    .spark = .{ .life = .{ 14, 22 }, .gravity = 0.12, .drag = 0.96, .bounce = 0.45, .grip = 0.6 },
    .drop = .{ .life = .{ 12, 18 }, .gravity = 0.18, .grip = 0, .splash = .fleck },
    .fleck = .{ .life = .{ 5, 8 }, .grip = 0 },
    .ember = .{ .life = .{ 80, 110 }, .gravity = -0.012, .drag = 0.96, .wind = 0.015 },
    .mote = .{ .life = .{ 160, 230 }, .gravity = 0 },
    .speck = .{ .life = .{ 150, 230 }, .gravity = 0, .wind = 0.06 },
});
const test_max = 160;
const TestPool = Pool(TestId, test_specs, test_max);

test "the pool: no more than max, same seed same particles, the dead leave in order" {
    const t = std.testing;
    var a: TestPool = .{};
    var b: TestPool = .{};
    a.seed(77);
    b.seed(77);
    a.burst(.spark, fixed.from_px(.{ 100, 100 }), 4, 200, 1.5, 1);
    b.burst(.spark, fixed.from_px(.{ 100, 100 }), 4, 200, 1.5, 1);
    try t.expectEqual(@as(usize, test_max), a.n);
    for (0..40) |_| {
        _ = a.stepped(1);
        _ = b.stepped(1);
        try t.expectEqual(a.n, b.n);
        for (0..a.n) |i| try t.expectEqual(a.ground(i), b.ground(i));
    }
    try t.expectEqual(@as(usize, 0), a.n);
    // another seed, other picks
    var other: TestPool = .{};
    other.seed(78);
    other.burst(.spark, fixed.from_px(.{ 100, 100 }), 4, 4, 1.5, 1);
    a.seed(77);
    a.burst(.spark, fixed.from_px(.{ 100, 100 }), 4, 4, 1.5, 1);
    try t.expect(a.vx[0] != other.vx[0] or a.vy[0] != other.vy[0]);
    // short lives leave first, the rest keep their order
    var pool: TestPool = .{};
    pool.emit(.fleck, fixed.from_px(.{ 0, 0 }), 9, .{ 0, 0, 0 });
    pool.emit(.mote, fixed.from_px(.{ 1, 0 }), 9, .{ 0, 0, 0 });
    pool.emit(.fleck, fixed.from_px(.{ 2, 0 }), 9, .{ 0, 0, 0 });
    pool.emit(.ember, fixed.from_px(.{ 3, 0 }), 9, .{ 0, 0, 0 });
    for (0..10) |_| _ = pool.stepped(1);
    try t.expectEqual(@as(usize, 2), pool.n);
    try t.expectEqual(TestId.mote, pool.kind[0]);
    try t.expectEqual(TestId.ember, pool.kind[1]);
    // the packed pool: 20 bytes a particle beside the count, the rng and the tick
    try t.expectEqual(20, (@sizeOf(TestPool) - 12) / test_max);
}

test "light things ride the one wind: west on the breeze, faster in a gust" {
    const t = std.testing;
    var slow: usize = 0;
    var swept: usize = 0;
    var tick: u32 = 0;
    while (tick < 3600) : (tick += 7) {
        var pool: TestPool = .{};
        pool.seed(tick);
        const at = fixed.from_px(.{ 300 + @as(i32, @intCast(tick % 400)), 200 });
        pool.emit(.speck, at, 10, .{ 0, 0, 0 });
        _ = pool.stepped(1);
        const want = wind_speed_at(tick, pool.ground(0), 1);
        try t.expect(want < 0);
        if (want < -0.1) try t.expect(pool.vx[0] < 0);
        slow += @intFromBool(want > -0.2);
        swept += @intFromBool(want < -0.35);
    }
    // mostly a slow drift, now and then swept along by a gust
    try t.expect(slow > swept * 3 and swept > 0);
    const spot = [2]f32{ 300, 200 };
    try t.expect(@abs(wind_speed_at(100, spot, 2)) > @abs(wind_speed_at(100, spot, 1)));
}

test "a fling lines its drops up fastest first, and they come down the slowest first" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.fling(.drop, fixed.from_px(.{ 100, 100 }), 10, 6, 0, 2, 0.3, 1);
    for (1..6) |k| try t.expect(pool.vx[k] < pool.vx[k - 1] and pool.vz[k] < pool.vz[k - 1]);
    // a drop bursts as it lands (its flecks are no drops): the slowest leaves first
    var slowest_before: i32 = 0;
    for (0..200) |_| {
        _ = pool.stepped(1);
        var slowest_flying: i32 = std.math.maxInt(i32);
        var drops: usize = 0;
        for (0..pool.n) |i| if (pool.kind[i] == .drop) {
            drops += 1;
            slowest_flying = @min(slowest_flying, pool.vx[i]);
        };
        if (drops == 0) break;
        try t.expect(slowest_flying >= slowest_before);
        slowest_before = slowest_flying;
    }
    try t.expectEqual(@as(usize, 0), pool.count(.drop));
}

test "a particle far down a big map stays where it was put and moves on" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.seed(1);
    pool.emit(.mote, fixed.from_px(.{ 16_000, 15_000 }), 0, .{ 1, -1, 0 });
    try t.expectEqual([2]f32{ 16_000, 15_000 }, pool.ground(0));
    _ = pool.stepped(0);
    const at = pool.ground(0);
    try t.expect(at[0] > 16_000 and at[0] < 16_002 and at[1] < 15_000 and at[1] > 14_998);
}

test "a ring spreads at even turns, every other one short, across the screen or the ground" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.ring(.mote, fixed.from_px(.{ 100, 100 }), 8, 8, 0, 0, 4, 0.5, .screen);
    try t.expectEqual(@as(usize, 8), pool.n);
    // right, then down right short, down (the screen's plane: z falls), ...
    try t.expectEqual(@as(i16, 4 * vel_one), pool.vx[0]);
    try t.expectEqual(@as(i16, 0), pool.vz[0]);
    try t.expectEqual(@as(i16, -4 * vel_one), pool.vz[2]);
    try t.expectEqual(@as(i16, 0), pool.vy[2]);
    const short_x: f32 = @floatFromInt(pool.vx[1]);
    const short = std.math.hypot(short_x, @as(f32, @floatFromInt(pool.vz[1])));
    try t.expectApproxEqAbs(2 * vel_one, short, 2);
    // a start out on the way: the right one begins 6 px right
    var out: TestPool = .{};
    out.ring(.mote, fixed.from_px(.{ 100, 100 }), 8, 4, 0, 6, 4, 1, .screen);
    try t.expectEqual(@as(f32, 106), out.ground(0)[0]);
    var ground: TestPool = .{};
    ground.ring(.mote, fixed.from_px(.{ 100, 100 }), 0, 4, 0, 0, 4, 1, .ground);
    try t.expectEqual(@as(i16, 0), ground.vz[1]);
    try t.expectApproxEqAbs(4 * vel_one * view_squash, @as(f32, @floatFromInt(ground.vy[1])), 2);
}

test "particles fall, bounce smaller, settle; drops burst into flecks; embers rise" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.seed(1);
    pool.emit(.spark, fixed.from_px(.{ 0, 0 }), 10, .{ 0, 0, 0 });
    pool.life[0] = 200;
    var bounced = false;
    var peak_after: f32 = 0;
    var falls: u8 = 0;
    var touches: u8 = 0;
    for (0..40) |_| {
        const before = pool.vz[0];
        const up = pool.height(0) > 0;
        const touched = pool.stepped(1).n;
        if (before < 0 and pool.vz[0] > 0) bounced = true;
        if (bounced) peak_after = @max(peak_after, pool.height(0));
        falls += @intFromBool(up and pool.height(0) == 0);
        touches += touched;
    }
    try t.expect(bounced and peak_after > 0 and peak_after < 10);
    try t.expect(falls >= 2);
    try t.expectEqual(falls, touches);
    try t.expectEqual(@as(u8, 0), pool.stepped(1).n);
    var drop_pool: TestPool = .{};
    drop_pool.emit(.drop, fixed.from_px(.{ 5, 5 }), 2, .{ 0, 0, 0 });
    touches = 0;
    for (0..6) |_| {
        const landed = drop_pool.stepped(1);
        touches += landed.n;
        if (landed.n > 0) try t.expectEqual(TestId.drop, landed.at[0].kind);
    }
    try t.expectEqual(@as(u8, 1), touches);
    try t.expectEqual(@as(usize, 2), drop_pool.count(.fleck));
    try t.expectEqual(@as(usize, 0), drop_pool.count(.drop));
    var embers: TestPool = .{};
    embers.emit(.ember, fixed.from_px(.{ 5, 5 }), 2, .{ 0, 0, 0.1 });
    for (0..20) |_| {
        try t.expectEqual(@as(u8, 0), embers.stepped(1).n);
    }
    try t.expect(embers.height(0) > 2);
}
