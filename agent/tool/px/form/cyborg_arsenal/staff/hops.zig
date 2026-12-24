//! the vaulter's heavy: every press one leap more, each lights a piece of the staff, one slam

const std = @import("std");
const ease = @import("engine:ease.zig");
const shaft_fit = @import("shaft_fit.zig");
const kit = @import("../kit.zig");
const form_fx = @import("../../fx.zig");
const leap = @import("leap.zig");
const staff_pole = @import("pole.zig");
const bent_guard = @import("bent_guard.zig");
const Canvas = @import("../../Canvas.zig");
const float = shaft_fit.float;
const since = shaft_fit.since;
const ground = shaft_fit.ground;

const Draw = fn (shaft_fit.Cast, []Canvas) anyerror!void;
const frames = 132;
const view = 176;
const field = 660;
const caught = -128;
const let_go = -52;
const highest = 32;
// after a slam the leaves of the staff burn on so long, or until he plants it again
pub const burns = 30;

const Way = enum { held, planted, bent, wheeled };
const Shot = struct { way: Way = .held, foot: [2]f64 = .{ 0, 0 }, turn: f64 = 0, sum: usize = 0 };
const Plant = struct { at: usize, foot: [2]f64 };
const Slam = struct {
    at: usize,
    mark: f64,
    count: usize,
    x: f64,
    // the light goes out of the staff here, a leaf for every leap
    pays: bool = true,
    // where the first leaf stands and how far apart they are
    row: [2]f64 = .{ 9, 11 },
};

const Go = struct {
    move: []const u8 = "sf_hop",
    frame: u8 = 0,
    hold: usize,
    x: f64 = 0,
    lift: ?f64 = null,
    hop: f64 = 0,
    deg: ?f64 = null,
    slide: ?f64 = null,
    out: ?ease.Curve = null,
};

/// what he does, frame after frame, written down once and then drawn
pub const Track = struct {
    cast: shaft_fit.Cast,
    poses: [frames]shaft_fit.Pose = undefined,
    shots: [frames]Shot = undefined,
    t: usize = 0,
    x: f64,
    lift: f64 = 0,
    deg: f64 = -63,
    slide: f64 = -9,
    // px over the foot
    grip: f64 = 27,
    sum: usize = 0,
    plants: [8]Plant = undefined,
    planted: usize = 0,
    slams: [6]Slam = undefined,
    slammed: usize = 0,

    fn add(track: *Track, pose: shaft_fit.Pose, shot: Shot) void {
        if (track.t >= frames) return;
        track.poses[track.t] = pose;
        track.shots[track.t] = shot;
        track.t += 1;
    }

    fn pose_of(track: Track, move: []const u8, frame: u8) shaft_fit.Pose {
        return .{
            .move = move,
            .frame = frame,
            .x = @round(track.x),
            .y = ground,
            .lift = @round(track.lift),
            .deg = track.deg,
            .slide = track.slide,
            .flip = false,
            .quarter = 0,
            .key = 0,
            .age = 0,
        };
    }

    pub fn go(track: *Track, to: Go) void {
        const x = track.x;
        const lift = track.lift;
        const deg = track.deg;
        const slide = track.slide;
        for (0..to.hold) |age| {
            const part = float(age + 1) / float(to.hold);
            const u = if (to.out) |curve| ease.out(curve, part) else part;
            track.x = x + to.x * u;
            track.lift = lift + ((to.lift orelse lift) - lift) * u + 4 * to.hop * part * (1 - part);
            track.deg = deg + ((to.deg orelse deg) - deg) * u;
            track.slide = slide + ((to.slide orelse slide) - slide) * u;
            track.add(track.pose_of(to.move, to.frame), .{ .sum = track.sum });
        }
    }

    fn rest(track: *Track, hold: usize) void {
        for (0..hold) |age| {
            const u = @min(1, float(age + 1) / 8);
            const calm = 1 - (1 - u) * (1 - u);
            track.deg = -20 - 43 * calm;
            track.slide = -8 - calm;
            track.add(track.pose_of("sf_rest", if (age % 16 > 7) 1 else 0), .{ .sum = track.sum });
        }
    }

    /// his body so that his fist lies at a point
    fn hang(track: *Track, move: []const u8, frame: u8, at: [2]f64) shaft_fit.Pose {
        const hand = shaft_fit.hand(track.cast, track.pose_of(move, frame), "fist");
        track.x += at[0] - hand[0];
        track.lift -= at[1] - hand[1];
        return track.pose_of(move, frame);
    }

    /// on the pole: thrown up at first, slow over its top; it has one piece of light more now
    pub fn swing(track: *Track, foot: [2]f64, hold: usize, end: f64) void {
        track.plants[track.planted] = .{ .at = track.t, .foot = foot };
        track.planted += 1;
        track.sum += 1;
        for (0..hold) |age| {
            const u = float(age) / float(hold - 1);
            track.deg = caught + (end - caught) * (0.55 * u + 0.45 * u * (2 - u));
            track.slide = track.grip - staff_pole.half;
            // before a wall he stays upright on it
            const over: u8 = if (end < -80) 7 else 2;
            const frame = if (u < 0.35) 1 else over;
            const pose = track.hang("sf_hop", frame, shaft_fit.tip(foot, track.deg, track.grip));
            track.add(pose, .{ .way = .planted, .foot = foot, .sum = track.sum });
        }
    }

    /// free: the pole drawn up behind him, brought round, thrust down before him at `foot`
    pub fn fly(track: *Track, foot: [2]f64, hold: usize, apex: f64, wheel: bool) void {
        const from: [2]f64 = .{ track.x, track.lift };
        const left = track.deg;
        const held = track.slide;
        const next_held = track.grip - staff_pole.half;
        var next = track.*;
        _ = next.hang("sf_hop", 1, shaft_fit.tip(foot, caught, track.grip));
        for (0..hold) |age| {
            const u = float(age + 1) / float(hold + 1);
            track.x = from[0] + (next.x - from[0]) * u;
            track.lift = from[1] + (next.lift - from[1]) * u + 4 * apex * u * (1 - u);
            const drawn = @min(1, float(age + 1) / 2);
            const thrust = @max(0, 1 - float(hold - age) / 3);
            const short = -9.5;
            track.slide = if (thrust > 0)
                short + (next_held - short) * thrust
            else
                held + (short - held) * drawn;
            const turned = std.math.clamp((u - 0.2) / 0.55, 0, 1);
            const round: f64 = if (wheel) 360 else 0;
            track.deg = left + (caught - round - left) * turned;
            const frame: u8 = if (u < 0.55) 3 else 0;
            const whirls = wheel and turned > 0 and turned < 1;
            if (whirls) track.slide = 0;
            const way: Way = if (whirls) .wheeled else .held;
            track.add(track.pose_of("sf_hop", frame), .{ .way = way, .sum = track.sum });
        }
        track.deg = caught;
    }

    /// up once more, the staff drawn far behind his head, a hang, down straight ahead
    pub fn slam(
        track: *Track,
        how: struct {
            x: f64,
            // how high over the grass he hangs
            top: f64 = highest,
            rise: usize,
            hang: usize = 2,
        },
    ) void {
        // upright once, so that the eye follows it over
        track.go(.{
            .frame = 4,
            .hold = 1,
            .x = how.x * 0.2,
            .lift = track.lift + (how.top - track.lift) * 0.4,
            .deg = -96,
            .slide = -1,
        });
        track.go(.{
            .frame = 4,
            .hold = how.rise - 1,
            .x = how.x * 0.4,
            .lift = how.top,
            .deg = -205,
            .slide = -12,
            .out = .cubic,
        });
        track.go(.{ .frame = 4, .hold = how.hang, .x = how.x * 0.1, .deg = -214 });
        track.go(.{
            .frame = 5,
            .hold = 2,
            .x = how.x * 0.3,
            .lift = 0,
            .deg = 0,
            .slide = -9,
        });
        const count = track.sum;
        track.slams[track.slammed] = .{
            .at = track.t - 1,
            .mark = track.x + 26,
            .count = count,
            .x = track.x,
        };
        track.slammed += 1;
    }

    /// he holds the slam while it pays: a piece goes dark for every leaf that stands up
    pub fn pay(track: *Track, hold: usize) void {
        const count = track.sum;
        for (0..hold) |age| {
            const spent = if (age < 1) 0 else (age - 1) / 2 + 1;
            track.sum = count -| spent;
            // struck, sunk into it, up from the knees again
            const rises = age > 7;
            if (rises) track.deg = -3 * float(age - 7);
            const pose = if (rises)
                track.pose_of("sf_vault", 6)
            else
                track.pose_of("sf_hop", if (age < 2) 5 else 6);
            track.add(pose, .{ .sum = track.sum });
        }
        track.sum = 0;
    }

    /// he leans his weight back on the planted staff, it lights piece by piece and throws him
    fn draw_bow(track: *Track, load: usize, full: usize) void {
        track.go(.{ .move = "sf_vault", .frame = 0, .hold = 3, .x = 9, .deg = -80, .slide = 2 });
        const foot: [2]f64 = .{ @round(track.x + 13), ground - 1 };
        track.plants[track.planted] = .{ .at = track.t, .foot = foot };
        track.planted += 1;
        // hand over hand up the pole
        for ([_]f64{ 16, 22 }) |high| {
            const pose = track.hang("sf_vault", 1, shaft_fit.tip(foot, -106, high));
            track.add(pose, .{ .way = .planted, .foot = foot });
        }
        for (0..load) |age| {
            const u = float(age + 1) / float(load);
            const turn = -86 * (1 - (1 - u) * (1 - u));
            track.sum = @min(full, @as(usize, @intFromFloat(u * float(full) + 0.4)));
            track.bow(foot, turn, if (u < 0.3) 1 else 2);
        }
        track.bow(foot, -30, 2);
        track.bow(foot, 34, 3);
        track.deg = -56;
        track.slide = track.grip - staff_pole.half;
    }

    fn bow(track: *Track, foot: [2]f64, turn: f64, frame: u8) void {
        const curve: staff_pole.Bow = .{ .foot = foot, .turn = turn };
        const move = if (frame == 3) "sf_hop" else "sf_vault";
        const pose = track.hang(move, frame, curve.point(curve.grip));
        track.add(pose, .{ .way = .bent, .foot = foot, .turn = turn, .sum = track.sum });
    }
};

pub const Scene = struct {
    track: Track,
    level: usize,

    fn staff(scene: *const Scene, c: Canvas, t: usize) !void {
        const track = &scene.track;
        const cast = track.cast;
        const pose = track.poses[t];
        const shot = track.shots[t];
        const fresh = t > 0 and shot.sum > track.shots[t - 1].sum;
        const look: staff_pole.Look = .{ .level = scene.level, .sum = shot.sum, .hot = fresh };
        const hand = shaft_fit.hand(cast, pose, "fist");
        switch (shot.way) {
            .held => {
                var over = look;
                // the leaf that comes down goes into the earth, not before it
                if (pose.lift > 0) over.floor = ground + 2;
                const roots = try staff_pole.locked(c, cast, hand, pose.deg, pose.slide, over);
                if (scene.burning(t)) |age| leap.burning(c, roots, t, .{
                    .part = @min(1, float(burns - age) / 8),
                    .level = scene.level,
                });
            },
            .planted => {
                var stuck = look;
                stuck.stuck = true;
                stuck.floor = shot.foot[1] + 1;
                _ = try staff_pole.locked(
                    c,
                    cast,
                    shot.foot,
                    staff_pole.angle(shot.foot, hand),
                    -staff_pole.half,
                    stuck,
                );
            },
            .bent => try staff_pole.bent(c, cast, .{ .foot = shot.foot, .turn = shot.turn }, look),
            .wheeled => try leap.wheel(c, cast, .{
                .at = hand,
                .deg = pose.deg,
                .span = -120,
                .fat = 6,
            }, look),
        }
        staff_pole.close(c, cast, pose, "fist");
        if (t > 1 and shot.sum > 0 and shot.way == .planted) {
            for (0..2) |back| if (track.shots[t - back].sum > track.shots[t - back - 1].sum) {
                const at = shaft_fit.tip(shot.foot, staff_pole.angle(shot.foot, hand), 9 *
                    float(@min(4, shot.sum)) - 4);
                kit.click(c, at, back, .snow);
            };
        }
    }

    fn plant(scene: *const Scene, c: Canvas, p: Plant, t: usize) void {
        const age = since(t, p.at) orelse return;
        if (p.foot[1] < ground - 4) {
            leap.blow(c, p.foot, age, .{
                .seed = p.at,
                .big = 0.9,
                .dir = -110,
                .level = scene.level,
            });
            return;
        }
        shaft_fit.dust(c, p.foot[0] - 4, ground, age, 2.4, -8, p.at);
        kit.clods(c, p.foot, age, p.at, .{ .n = 4, .up = 2.4, .lean = -0.8, .grass = true });
        leap.shed(c, .{ p.foot[0], ground - 2 }, age, .{
            .n = 2,
            .seed = p.at,
            .dir = -120,
            .far = 14,
            .level = scene.level,
        });
    }

    fn slam(scene: *const Scene, c: Canvas, s: Slam, t: usize) !void {
        const cast = scene.track.cast;
        const age = since(t, s.at) orelse return;
        const big = 1 + 0.16 * float(s.count);
        leap.earth(c, s.mark, age, s.at, big);
        if (s.pays) {
            const far = s.row[0] + s.row[1] * float(s.count - 1);
            leap.split(c, s.mark, age, &.{ .{ far, 1 }, .{ far * 0.7, 3 } }, scene.level);
        }
        // a leaf for every leap, one behind the other, each higher
        if (s.pays) for (0..s.count) |k| if (since(age, 1 + 2 * k)) |up| {
            const x = s.mark + s.row[0] + s.row[1] * float(k);
            // none falls before the last one was seen among them, then from his end on
            const falls = 2 * s.count + 6 + k - (1 + 2 * k);
            try leap.stands_up(c, cast, .{ x, ground + 1 }, up, .{
                .long = 17 + 5 * float(k),
                .falls = falls,
                .level = scene.level,
            });
        };
        leap.blow(c, .{ s.mark, ground - 5 }, age, .{
            .seed = s.at,
            .big = big,
            .level = scene.level,
        });
    }

    // the leaf comes down on a half circle, whole at once, blunt at its end
    fn arc(scene: *const Scene, c: Canvas, s: Slam, t: usize) void {
        const age = since(t + 1, s.at) orelse return;
        if (age > 4) return;
        const accent = staff_pole.accents[scene.level];
        const wide = 30 + float(s.count);
        shaft_fit.sweep(c, .{
            .at = .{ s.mark - wide + 4, ground - 8 },
            .rx = wide,
            .ry = 34 + 2 * float(s.count),
            .a0 = -165,
            .a1 = if (age == 0) -50 else 12,
            .thick = 10 + 1.6 * float(s.count) - float(age) * 1.4,
            .bands = if (age < 3) accent.bands else accent.dying,
            .blunt = true,
            .eat = ([_]f64{ 0, 0, 0.22, 0.52, 0.78 })[age],
            .strands = true,
            .floor = ground + 1,
        });
    }

    pub fn draw(scene: *const Scene, c: Canvas, t: usize) !void {
        const track = &scene.track;
        const pose = track.poses[t];
        const shot = track.shots[t];
        if (shot.sum > 0 and pose.lift < 14) {
            shaft_fit.glow(c, pose.x + 8, ground, 8 + 4 * float(shot.sum));
        }
        if (pose.lift > 6) leap.ghosts(c, track.cast, &track.poses, t, scene.level);
        for (track.slams[0..track.slammed]) |s| scene.arc(c, s, t);
        // in the slam its own light shows the way
        var free = t > 0 and shot.way == .held and
            (track.shots[t - 1].way == .held or track.shots[t - 1].way == .planted);
        for (track.slams[0..track.slammed]) |s| free = free and t + 1 != s.at and t != s.at;
        if (free) leap.wake(c, track.cast, &track.poses, t, scene.level);
        shaft_fit.body(c, track.cast, pose, null);
        try scene.staff(c, t);
        try scene.left_behind(c, t);
    }

    /// what plants and slams leave on the field
    pub fn left_behind(scene: *const Scene, c: Canvas, t: usize) !void {
        const track = &scene.track;
        for (track.plants[0..track.planted]) |p| scene.plant(c, p, t);
        for (track.slams[0..track.slammed]) |s| try scene.slam(c, s, t);
    }

    fn burning(scene: *const Scene, t: usize) ?usize {
        const track = &scene.track;
        var found: ?usize = null;
        for (track.slams[0..track.slammed]) |s| if (s.pays and t >= s.at + 2) {
            found = t - s.at;
        };
        const age = found orelse return null;
        for (track.plants[0..track.planted]) |p| if (p.at <= t and p.at > t - age) return null;
        return if (age < burns) age else null;
    }

    // what the view shows of the field: he stays left of its middle, it never jerks
    pub fn camera(scene: *const Scene, t: usize, left: f64, end: f64) f64 {
        var sum: f64 = 0;
        const wide = 9;
        for (0..2 * wide + 1) |k| {
            const at = std.math.clamp(@as(i64, @intCast(t + k)) - wide, 0, frames - 1);
            sum += scene.track.poses[@intCast(at)].x - left;
        }
        return @round(std.math.clamp(sum / (2 * wide + 1), 0, end));
    }
};

pub fn wide_cast(cast: shaft_fit.Cast, wide: usize) shaft_fit.Cast {
    var out = cast;
    out.env.width = wide;
    return out;
}

pub fn cut_out(from: Canvas, to: Canvas, left: f64) void {
    const x: usize = @intFromFloat(left);
    for (0..to.h) |y| {
        @memcpy(to.px[y * to.w ..][0..to.w], from.px[y * from.w + x ..][0..to.w]);
    }
}

// the grass repeats after so many px: the strip ends on the grass it began on
pub const repeat = 87;

const Plan = struct {
    // the feet of the pole, a leap each; the ones that stand on a back
    feet: []const f64,
    backs: []const usize = &.{},
    on: []const usize,
    // his fist on the pole and how far each flight bows, so that every leap tops the one before
    grips: []const f64,
    bows: []const f64,
    free: usize,
    load: usize,
    far: f64,
    rests: usize,
    end: f64,
};
const plans = [3]Plan{
    .{
        .feet = &.{ 62, 116, 172 },
        .on = &.{ 6, 6, 7 },
        .grips = &.{ 18, 22, 27 },
        .bows = &.{ 2, 8, 11 },
        .free = 7,
        .load = 15,
        .far = 64,
        .rests = 7,
        .end = 3 * repeat,
    },
    .{
        .feet = &.{ 62, 114, 168, 224 },
        .backs = &.{2},
        .on = &.{ 5, 6, 6, 6 },
        .grips = &.{ 18, 21, 20, 27 },
        .bows = &.{ 2, 8, 7, 4 },
        .free = 6,
        .load = 12,
        .far = 70,
        .rests = 0,
        .end = 4 * repeat,
    },
    .{
        .feet = &.{ 60, 110, 162, 216, 272 },
        .backs = &.{ 1, 3 },
        .on = &.{ 5, 5, 5, 5, 6 },
        .grips = &.{ 18, 14, 22, 18, 27 },
        .bows = &.{ 2, 6, 7, 9, 9 },
        .free = 6,
        .load = 9,
        .far = 74,
        .rests = 0,
        .end = 4 * repeat,
    },
};
const back_high = 12;

pub fn heavy(comptime level: usize) Draw {
    const how = plans[level - 1];
    // the twin leaves need grass between them
    const apart = if (level == 2) 15 else 11;
    const Made = struct {
        fn draw(small: shaft_fit.Cast, out: []Canvas) !void {
            const cast = wide_cast(small, field);
            var scene: Scene = .{ .track = .{ .cast = cast, .x = 30 }, .level = level - 1 };
            const track = &scene.track;
            track.go(.{ .move = "sf_rest", .hold = if (level == 3) 3 else 4 });
            track.go(.{ .move = "dash", .frame = 1, .hold = 3, .x = 8, .deg = -100, .slide = 4 });
            for (how.feet, how.on, 0..) |x, on, k| {
                const back = std.mem.indexOfScalar(usize, how.backs, k) != null;
                const foot: [2]f64 = .{ x, if (back) ground - back_high else ground - 1 };
                track.grip = how.grips[k];
                const free = if (k == 0) 3 else how.free;
                track.fly(foot, free, how.bows[k], level == 3 and k > 0);
                track.swing(foot, on, let_go);
            }
            track.slam(.{ .x = 28, .rise = if (level == 3) 4 else 5 });
            track.slams[0].row[1] = apart;
            const first = track.slams[0];
            track.pay(if (level == 3) 9 else 2 * how.feet.len + 4);
            track.rest(how.rests);
            track.draw_bow(how.load, level + 2);
            track.go(.{
                .frame = 3,
                .hold = 5,
                .x = how.far * 0.55,
                .lift = 30,
                .deg = -70,
                .slide = -4,
                .out = .cubic,
            });
            track.slam(.{ .x = how.far * 0.45, .rise = if (level == 3) 3 else 4 });
            track.slams[1].row[1] = apart;
            const last = track.slams[1];
            track.pay(2 * how.feet.len + 4);
            track.rest(40);
            for (out, 0..) |to, t| {
                const c = try cast.env.canvas(9);
                try foes(c, cast, t, track, .{ first, last });
                try scene.draw(c, t);
                cut_out(c, to, scene.camera(t, 56, how.end));
            }
        }

        fn foes(
            c: Canvas,
            cast: shaft_fit.Cast,
            t: usize,
            track: *const Track,
            slams: [2]Slam,
        ) !void {
            for (track.plants[0..how.feet.len], 0..) |p, k| {
                const back = std.mem.indexOfScalar(usize, how.backs, k) != null;
                if (!back and k % 2 == 1) continue;
                const x = if (back) p.foot[0] else p.foot[0] + 14;
                // the turning staff cuts what he passes; so low, its foot rakes the first one
                const rakes = level == 3 or k == 0;
                const cut_at = if (rakes) p.at + how.on[k] + 1 else shaft_fit.never;
                if (since(t, cut_at)) |age| leap.blow(c, .{ x + 2, ground - 15 }, age, .{
                    .seed = k,
                    .big = 0.7,
                    .level = level - 1,
                });
                _ = shaft_fit.crab(c, cast, t, .{
                    .x = x,
                    .tall = if (back) pressed(since(t, p.at)) else 1,
                }, &.{
                    .{ .at = if (back) p.at - 1 else p.at + 1, .push = if (back) 0 else 6 },
                    .{ .at = cut_at, .push = -5, .hop = 3 },
                });
            }
            const m = slams[0];
            // the near one is leapt over in the long leap, the far one lies where that ends
            const to = [2]f64{ slams[1].x - 26, slams[1].mark + 6 };
            for (to, 0..) |end, k| {
                const x = m.mark + 8 + 22 * float(k);
                const wide = float(level);
                _ = shaft_fit.crab(c, cast, t, .{ .x = x }, &.{
                    .{ .at = m.at, .push = 2 },
                    .{
                        .at = m.at + 2 + 2 * k,
                        .push = end - x - 2,
                        .hop = 14 + 4 * wide + 3 * float(k),
                        .quarters = 4,
                        .time = 15 + wide + 2 * float(k),
                    },
                    .{ .at = if (k == 1) slams[1].at else shaft_fit.never, .push = 2 },
                    .{
                        .at = if (k == 1) slams[1].at + 2 else shaft_fit.never,
                        .push = 30 + 4 * wide,
                        .hop = 14 + 5 * wide,
                        .quarters = 4,
                        .time = 17,
                    },
                });
            }
        }
    };
    return Made.draw;
}

/// a big foe is a wall: the pole stands before it, every press goes up on the spot and comes down
/// harder on its front: it bends, its guard rips, it goes to a knee, the last shoves it off
pub fn against_a_wall(small: shaft_fit.Cast, out: []Canvas) !void {
    const cast = wide_cast(small, view + repeat);
    var scene: Scene = .{ .track = .{ .cast = cast, .x = 39 }, .level = 1 };
    const track = &scene.track;
    const foot: [2]f64 = .{ 89, ground - 1 };
    track.go(.{ .move = "sf_rest", .hold = 3 });
    track.go(.{ .move = "dash", .frame = 1, .hold = 4, .x = 20, .deg = -100, .slide = 4 });
    for (0..4) |press| {
        track.grip = 18 + 3 * float(press);
        track.fly(foot, 3, 3, false);
        track.swing(foot, 5, -100);
        track.slam(.{
            .x = 77 - track.x,
            .top = 14 + 6 * float(press),
            .rise = 4,
            .hang = 1,
        });
        if (press == 3) break;
        track.slams[press].pays = false;
        track.go(.{ .frame = 6, .hold = 2 });
    }
    // under its feet, each a step farther with it
    const row = [2]f64{ -4, shoved };
    track.slams[3].row = row;
    track.pay(10);
    track.draw_bow(8, 4);
    track.go(.{
        .frame = 3,
        .hold = 4,
        .x = 16,
        .lift = 30,
        .deg = -70,
        .slide = 8,
        .out = .cubic,
    });
    track.slam(.{ .x = 127 - track.x, .rise = 3, .hang = 2 });
    track.slams[4].row = row;
    track.pay(12);
    track.rest(40);
    for (out, 0..) |to, t| {
        const c = try cast.env.canvas(9);
        try wall(c, cast, t, track.slams[0..track.slammed]);
        try scene.draw(c, t);
        cut_out(c, to, scene.camera(t, 40, repeat));
    }
}

const shoved = 13;

const Low = struct { sink: f64 = 0, back: f64 = 0 };

/// the big foe; what each drop did to it stays: bent for a moment, bareheaded for good, down on a
/// knee until the leaves have shoved it
fn wall(c: Canvas, cast: shaft_fit.Cast, t: usize, slams: []const Slam) !void {
    var x: f64 = 115;
    var struck: usize = 99;
    var flash = false;
    for (slams) |s| {
        // every leaf that stands up under it shoves it on
        const shoves = if (s.pays) s.count + 1 else 1;
        for (0..shoves) |k| if (since(t, s.at + 2 * k)) |age| {
            // the blow itself but a little, the leaf it stands on throws it on to the next
            const far: f64 = if (k == 0) 1 else shoved - 2;
            x += far * ease.out(.cubic, @min(1, float(age + 1) / 5));
            struck = age;
            flash = age == 0 and (k == 0 or k + 1 == shoves);
        };
    }
    var low: Low = .{};
    if (since(t, slams[0].at)) |age| {
        const held = [_]f64{ 0, 0.5, 1, 1, 1, 0.9, 0.7, 0.4, 0.2 };
        const u = if (age < held.len) held[age] else 0;
        low = .{ .sink = 5 * u, .back = 5 * u };
    }
    // down on its knee, up again once the leaves are gone
    for ([_][2]usize{
        .{ slams[2].at, slams[3].at + 16 },
        .{ slams[4].at, frames },
    }) |down| if (since(t, down[0])) |age| {
        const falls = @min(1, float(age) / 4);
        const rises = 1 - @min(1, float(t -| down[1]) / 7);
        low.sink = @max(low.sink, 6 * falls * falls * rises);
    };
    const desk = 88;
    const layer = try kit.fresh(cast);
    const torn = since(t, slams[1].at + 1);
    // once hurt so it does not stand straight again
    const stoops: ?usize = if (torn != null) 2 else null;
    try kit.banger(layer, cast, t, desk, .{
        .flash = flash,
        .hurt = if (struck < 9) @min(2, struck / 3) else stoops,
    });
    if (torn) |age| bent_guard.bend(layer, .{ desk, ground }, age);
    const ink = @backingInt(shaft_fit.Color.ink);
    if (flash) for (layer.px) |*index| if (index.* != 0 and index.* != ink) {
        index.* = @backingInt(shaft_fit.Color.snow);
    };
    form_fx.shade(c, x, ground + 1, 11);
    for (0..layer.h) |j| for (0..layer.w) |i| {
        const index = layer.px[j * layer.w + i];
        if (index == 0) continue;
        const high = ground - float(j);
        // its shins fold under it, the head goes the farthest
        const y = float(j) + @round(low.sink);
        if (high > 3 and y > ground - 3) continue;
        const down = if (high > 3) y else float(j);
        const lean = @round(low.back * @max(0, high - 6) / 20);
        c.put_raw(@round(x) + float(i) - desk + lean, down, index);
    };
    @memset(layer.px, 0);
    if (torn) |age| bent_guard.plate(c, x, age);
}

fn pressed(since_plant: ?usize) f64 {
    const age = since_plant orelse return 1;
    return ([_]f64{ 0.8, 0.62, 0.62, 0.62, 0.62, 0.7, 0.85, 1.08, 1 })[@min(age, 8)];
}
