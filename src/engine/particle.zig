//! a fixed pool of short lived particles in fixed point, generic over a game's kinds: motion only

const std = @import("std");
const Rng = @import("engine:Rng.zig");
const shader_wind = @import("engine:shader/wind.zig");

// fixed point state, packed to what it must hold: ground x, y and the height in 1/32 px
// (u16 holds a 2048 x 2048 px map), speeds in 1/256 px a tick (i16, up to 128 px)
pub const pos_one = 32;
pub const vel_one = 256;
const vel_per_pos = vel_one / pos_one;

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
    return shader_wind.blow(tick, at[0], at[1], strength) * wind_px;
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

fn to_vel(px_per_tick: f32) i16 {
    const limit: f32 = std.math.maxInt(i16);
    return @intFromFloat(std.math.clamp(@round(px_per_tick * vel_one), -limit, limit));
}

fn moved(pos: u16, speed: i32) u16 {
    const target = @as(i32, pos) + @divTrunc(speed, vel_per_pos);
    return @intCast(std.math.clamp(target, 0, std.math.maxInt(u16)));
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
        pub const Touch = struct { x: u16, y: u16, kind: Id };
        const Touches = struct {
            at: [max]Touch = undefined,
            n: u8 = 0,

            pub fn slice(self: *const Touches) []const Touch {
                return self.at[0..self.n];
            }
        };

        x: [max]u16 = undefined,
        y: [max]u16 = undefined,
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
        // the tick being stepped and the weather's wind strength for `blown`
        tick: u32 = 0,
        gusts: f32 = 1,

        pub fn seed(self: *Self, tick: u32) void {
            self.rng = Rng.mix(tick, seed_salt);
            self.tick = tick;
        }

        // FIXME perf: shader_wind.blow costs 26-28 ns a call release (82 debug): ~36 float
        //   divisions (unit() by 15, 255, 3, four gust slots rehashed and rederived each call); it
        //   runs for every airborne wind riding particle every tick: pool step with 160 particles
        //   0.43 us without wind, 4.37 us all windy (wind is 90 % of the step); Clouds.step calls
        //   it per live cell on every wind beat (200 cells 7.6 us, 600 cells 17 us: the kb's 0.133
        //   ms cloud max sits on a beat tick)
        //   fix: a per tick memo in engine/shader/wind.zig: Memo.init(tick) precomputes the gust
        //   records (on, start, up, down, top, band middle, half; ~40 slot indices) and the knots
        //   once (~90 ns); particles and Clouds.step call memo.calm_blow(x, y); steps changes only
        //   every 6 ticks; the shader keeps its own copy; probe/sim/wind/memo.zig: 0 bit mismatches
        //   over 2048x1024 x 200 ticks, 26 -> 13 ns a call
        //   gain: ~1-2 us a windy leafy tick, up to ~8 us on a cloud heavy beat; bit exact
        fn wind_speed(self: *const Self, i: usize) i32 {
            return to_vel(wind_speed_at(self.tick, self.ground(i), self.gusts));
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

        // one particle at ground point `at`, `z` px up, speed `vel` (x, y, up) px a tick; a
        // full pool drops it
        pub fn emit(self: *Self, kind: Id, at: [2]f32, z: f32, vel: [3]f32) void {
            if (self.n == max) return;

            const spec = specs.get(kind);
            const i = self.n;
            self.x[i] = to_pos(at[0]);
            self.y[i] = to_pos(at[1]);
            self.z[i] = to_pos(z);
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
        // FIXME perf: a sincosf per sprayed particle (+21 tsc a particle: ~0.6 us a 100 particle
        //   burst on its tick), and spray is inlined at ~169 call sites (169 sincosf sites: code
        //   size and icache in step_tick)
        //   fix: noinline (one copy, no output change); the 256 entry sine table for the angle
        //   changes the sim: only with a golden re-bless
        //   gain: code size; ~0.5 us on big burst ticks with the table
        pub fn spray(
            self: *Self,
            kind: Id,
            at: [2]f32,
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
            at: [2]f32,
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
                self.emit(kind, .{ at[0] + out[0], at[1] + out[1] }, @max(0, z + out[2]), vel);
            }
        }

        /// `n` flung along `dir` at once in one line: the lead at `speed`, each next one slower
        /// down to the `tail` share and rising less, so the jet stretches out as it flies and
        /// comes down drop by drop, the slowest first and nearest
        pub fn fling(
            self: *Self,
            kind: Id,
            at: [2]f32,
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
            at: [2]f32,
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
        // what touched down this tick
        pub fn step(self: *Self) Touches {
            // FIXME perf: `.{}` of a struct whose array field defaults to undefined still memsets
            //   the whole struct in release fast (probe/micro-core/undef: `jmp memset`; `undefined`
            //   plus `n = 0` stores only n): Touches (962 B) is zeroed every tick and copied out
            //   again on return (fastMemset 0x3c2, then memcpy 0x3c2 into Game.step_props); the
            //   same pattern: Game.zig `self.sounds = .empty` and `self.calls = .{}` every tick
            //   (194 + 52 B), system/menus.zig the same two on menu ticks, engine/audio/Sounds.zig
            //   iterator `.{ .n = self.len }` zeroing order (192 B) in every Game.hear,
            //   Sounds.without, system/world/cloud.zig Bodies (FIXME there)
            //   fix: step(self, touches: *Touches) with touches.n = 0 (the caller owns it, no
            //   return copy); elsewhere `undefined` plus a len store; record the pattern in
            //   kb/perf.txt by value
            //   gain: ~1.9 KB a tick, 50-100 ns release, 2x in debug; the rest a few ns each;
            //   simpler
            var touches: Touches = .{};
            var keep: u8 = 0;

            for (0..self.n) |i| {
                // FIXME perf: debug copies the whole 45 kind Motion table (1440 B) at the call and
                //   again inside get: ~2.9 KB per particle per tick (~460 KB a tick at 160); emit's
                //   specs.get copies the 2880 B Spec table on every emit and again per touch;
                //   release folds all of it; in release the step loop re-stores 5 fields to the
                //   stack per particle and reloads them after wind.blow (36-37 stack accesses a
                //   particle)
                //   fix: motion.getPtrConst(k) and specs.getPtrConst(k); the wind memo (FIXME
                //   above) leaves no call inside the loop to spill around
                //   gain: ~5 us a debug tick at 160 particles (probe/micro-engine/enumget.zig: 5.8
                //   -> 0.47 us)
                const moves = motion.get(self.kind[i]);
                const airborne = self.z[i] > 0;

                var vx = @as(i32, self.vx[i]) * moves.drag >> share_bits;
                var vy = @as(i32, self.vy[i]) * moves.drag >> share_bits;
                var vz = (@as(i32, self.vz[i]) * moves.drag >> share_bits) - moves.gravity;

                if (moves.wind > 0 and airborne) {
                    vx += (self.wind_speed(i) - vx) * moves.wind >> share_bits;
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
                const splash_kind = motion.get(touch.kind).splash orelse continue;
                const spot = [2]f32{
                    @as(f32, @floatFromInt(touch.x)) / pos_one,
                    @as(f32, @floatFromInt(touch.y)) / pos_one,
                };
                self.emit(splash_kind, spot, 0, .{ -fleck_speed, 0, fleck_up });
                self.emit(splash_kind, spot, 0, .{ fleck_speed, 0, fleck_up });
            }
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
    a.burst(.spark, .{ 100, 100 }, 4, 200, 1.5, 1);
    b.burst(.spark, .{ 100, 100 }, 4, 200, 1.5, 1);
    try t.expectEqual(@as(usize, test_max), a.n);
    for (0..40) |_| {
        _ = a.step();
        _ = b.step();
        try t.expectEqual(a.n, b.n);
        for (0..a.n) |i| try t.expectEqual(a.ground(i), b.ground(i));
    }
    try t.expectEqual(@as(usize, 0), a.n);
    // another seed, other picks
    var other: TestPool = .{};
    other.seed(78);
    other.burst(.spark, .{ 100, 100 }, 4, 4, 1.5, 1);
    a.seed(77);
    a.burst(.spark, .{ 100, 100 }, 4, 4, 1.5, 1);
    try t.expect(a.vx[0] != other.vx[0] or a.vy[0] != other.vy[0]);
    // short lives leave first, the rest keep their order
    var pool: TestPool = .{};
    pool.emit(.fleck, .{ 0, 0 }, 9, .{ 0, 0, 0 });
    pool.emit(.mote, .{ 1, 0 }, 9, .{ 0, 0, 0 });
    pool.emit(.fleck, .{ 2, 0 }, 9, .{ 0, 0, 0 });
    pool.emit(.ember, .{ 3, 0 }, 9, .{ 0, 0, 0 });
    for (0..10) |_| _ = pool.step();
    try t.expectEqual(@as(usize, 2), pool.n);
    try t.expectEqual(TestId.mote, pool.kind[0]);
    try t.expectEqual(TestId.ember, pool.kind[1]);
    // the packed pool: 16 bytes a particle
    try t.expectEqual(16, (@sizeOf(TestPool) - 16) / test_max);
}

test "light things ride the one wind: west on the breeze, faster in a gust" {
    const t = std.testing;
    var slow: usize = 0;
    var swept: usize = 0;
    var tick: u32 = 0;
    while (tick < 3600) : (tick += 7) {
        var pool: TestPool = .{};
        pool.seed(tick);
        const at = [2]f32{ 300 + @as(f32, @floatFromInt(tick % 400)), 200 };
        pool.emit(.speck, at, 10, .{ 0, 0, 0 });
        _ = pool.step();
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
    pool.fling(.drop, .{ 100, 100 }, 10, 6, 0, 2, 0.3, 1);
    for (1..6) |k| try t.expect(pool.vx[k] < pool.vx[k - 1] and pool.vz[k] < pool.vz[k - 1]);
    // a drop bursts as it lands (its flecks are no drops): the slowest leaves first
    var slowest_before: i32 = 0;
    for (0..200) |_| {
        _ = pool.step();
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

test "a ring spreads at even turns, every other one short, across the screen or the ground" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.ring(.mote, .{ 100, 100 }, 8, 8, 0, 0, 4, 0.5, .screen);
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
    out.ring(.mote, .{ 100, 100 }, 8, 4, 0, 6, 4, 1, .screen);
    try t.expectEqual(@as(f32, 106), out.ground(0)[0]);
    var ground: TestPool = .{};
    ground.ring(.mote, .{ 100, 100 }, 0, 4, 0, 0, 4, 1, .ground);
    try t.expectEqual(@as(i16, 0), ground.vz[1]);
    try t.expectApproxEqAbs(4 * vel_one * view_squash, @as(f32, @floatFromInt(ground.vy[1])), 2);
}

test "particles fall, bounce smaller, settle; drops burst into flecks; embers rise" {
    const t = std.testing;
    var pool: TestPool = .{};
    pool.seed(1);
    pool.emit(.spark, .{ 0, 0 }, 10, .{ 0, 0, 0 });
    pool.life[0] = 200;
    var bounced = false;
    var peak_after: f32 = 0;
    var falls: u8 = 0;
    var touches: u8 = 0;
    for (0..40) |_| {
        const before = pool.vz[0];
        const up = pool.height(0) > 0;
        const touched = pool.step().n;
        if (before < 0 and pool.vz[0] > 0) bounced = true;
        if (bounced) peak_after = @max(peak_after, pool.height(0));
        falls += @intFromBool(up and pool.height(0) == 0);
        touches += touched;
    }
    try t.expect(bounced and peak_after > 0 and peak_after < 10);
    try t.expect(falls >= 2);
    try t.expectEqual(falls, touches);
    try t.expectEqual(@as(u8, 0), pool.step().n);
    var drop_pool: TestPool = .{};
    drop_pool.emit(.drop, .{ 5, 5 }, 2, .{ 0, 0, 0 });
    touches = 0;
    for (0..6) |_| {
        const landed = drop_pool.step();
        touches += landed.n;
        if (landed.n > 0) try t.expectEqual(TestId.drop, landed.at[0].kind);
    }
    try t.expectEqual(@as(u8, 1), touches);
    try t.expectEqual(@as(usize, 2), drop_pool.count(.fleck));
    try t.expectEqual(@as(usize, 0), drop_pool.count(.drop));
    var embers: TestPool = .{};
    embers.emit(.ember, .{ 5, 5 }, 2, .{ 0, 0, 0.1 });
    for (0..20) |_| {
        try t.expectEqual(@as(u8, 0), embers.step().n);
    }
    try t.expect(embers.height(0) > 2);
}
