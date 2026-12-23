//! the thrower: a foe in the hand is the weapon; it cracks with every blow until it breaks

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");
const aftermath = @import("aftermath.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Key = cyborg_ideas.Key;
const start_of = cyborg_ideas.start_of;
const is = cyborg_ideas.is;
const tau = std.math.tau;
const club = "bare_hn_club";
const drag = "bare_hn_drag";
const sole = "bare_hn_sole";
const hurl = "bare_hn_hurl";
const heel = "bare_hn_heel";
const air = [4]palm_parts.Color{ .snow, .sand, .orange, .rust };
const gilt = [4]palm_parts.Color{ .snow, .sand, .pink, .purple };
const fire = [4]palm_parts.Color{ .snow, .sand, .orange, .red };
pub const accents = [3]*const [4]palm_parts.Color{ &air, &gilt, &fire };

/// the chain by level: the first starts out of reach, he swings himself round his own hand
fn chain(comptime level: usize) []const Key {
    const vaults = level == 1;
    const before: []const Key = if (vaults) &.{
        .{ .move = "idle", .frame = 0, .hold = 4 },
        .{ .move = club, .frame = 0, .hold = 5, .go = 5, .out = .cubic },
        .{ .move = heel, .frame = 0, .hold = 14 },
        .{ .move = club, .frame = 0, .hold = 5, .go = 7, .out = .cubic },
    } else &.{
        .{ .move = "idle", .frame = 0, .hold = 5 },
        .{ .move = club, .frame = 0, .hold = 5, .go = 16, .out = .quart },
    };
    const swings = [_]Key{
        .{ .move = club, .frame = 1, .hold = 9, .go = -2, .out = .cubic },
        .{ .move = club, .frame = 2, .hold = 3, .go = 9 },
        .{ .move = club, .frame = 2, .hold = 6, .go = 2 },
        .{ .move = club, .frame = 1, .hold = 6, .go = 1 },
        .{ .move = club, .frame = 4, .hold = 3, .go = 10 },
        .{ .move = club, .frame = 4, .hold = 6, .go = 3, .out = .cubic },
        .{ .move = club, .frame = 5, .hold = 6, .go = 2 },
        .{ .move = club, .frame = 6, .hold = 3, .go = 8 },
    } ++ if (level == 2) [_]Key{
        // the held one is gone: he leans back under the next as it falls, and takes it over him
        .{ .move = club, .frame = 6, .hold = 6, .go = -6, .out = .cubic },
        .{ .move = club, .frame = 1, .hold = 7, .go = -5, .out = .cubic },
        .{ .move = club, .frame = 0, .hold = 5, .go = -3 },
    } else [_]Key{
        .{ .move = club, .frame = 6, .hold = if (vaults) 6 else 11, .go = -14, .out = .cubic },
    };
    const steps: usize = if (vaults) 5 else 7;
    var dragged: [steps]Key = undefined;
    for (&dragged, 0..) |*key, k| key.* = .{ .move = drag, .frame = k % 4, .hold = 4, .go = 4 };
    const last = [_]Key{
        .{ .move = club, .frame = 1, .hold = 5, .go = -1 },
        .{ .move = club, .frame = 2, .hold = 3, .go = if (level == 2) 20 else 11 },
        .{ .move = club, .frame = 2, .hold = 9, .go = 2 },
        .{ .move = hurl, .frame = 1, .hold = if (level == 3) 8 else 5 },
        .{ .move = "idle", .frame = 0, .hold = 10 },
    };
    const all = before ++ swings ++ dragged ++ last;
    return all;
}

/// the frames the chain turns on
const Beat = struct {
    grab: usize,
    heave: usize,
    first: usize,
    coil: usize,
    second: usize,
    low: usize,
    third: usize,
    drag: usize,
    over: usize,
    last: usize,
    end: usize,

    fn of(keys: []const Key) Beat {
        const n: usize = if (is(keys[2].move, heel)) 4 else 2;
        const over = keys.len - 5;
        var dragged = n + 9;
        while (!is(keys[dragged].move, drag)) dragged += 1;
        return .{
            .grab = start_of(keys, n - 1) + 3,
            .heave = start_of(keys, n),
            .first = start_of(keys, n + 1),
            .coil = start_of(keys, n + 3),
            .second = start_of(keys, n + 4),
            .low = start_of(keys, n + 6),
            .third = start_of(keys, n + 7),
            .drag = start_of(keys, dragged),
            .over = start_of(keys, over),
            .last = start_of(keys, over + 1),
            .end = start_of(keys, over + 4),
        };
    }
};

pub fn light(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            const keys = comptime chain(level);
            swinging(cast, out, level, keys);
        }
    }.draw;
}

/// where the swung foe is round his shoulder: the turn, how flat the round is
fn turn_of(t: usize, beat: Beat) struct { a: f64, r: [2]f64 } {
    const tall = [2]f64{ 21, 21 };
    const flat = [2]f64{ 23, 7 };
    if (t < beat.first) {
        const thrown = 2.6 * palm_parts.eased(.cubic, t, beat.heave, 5);
        return .{ .a = -thrown - 0.2 * palm_parts.part(t, beat.heave + 4, 5), .r = tall };
    }
    if (t < beat.coil) return .{ .a = -2.75 + 2.95 * palm_parts.part(t, beat.first, 3), .r = tall };
    if (t < beat.second) {
        return .{ .a = 0.2 + 3 * palm_parts.eased(.cubic, t, beat.coil, 6), .r = flat };
    }
    if (t < beat.low) return .{ .a = 3.2 - 3.5 * palm_parts.part(t, beat.second, 3), .r = flat };
    if (t < beat.third) {
        return .{ .a = -0.3 + 0.6 * palm_parts.eased(.cubic, t, beat.low, 5), .r = tall };
    }
    if (t < beat.over) {
        // up from below, it tips back over him and comes down behind for the drag
        const tips = palm_parts.part(t, beat.third + 3, beat.drag - beat.third - 3);
        const down = palm_parts.part(t, beat.drag, 4);
        const up = 0.3 - 1.9 * palm_parts.part(t, beat.third, 3);
        return .{ .a = up - 0.7 * tips * tips - down, .r = .{ 21, 21 + 3 * down } };
    }
    if (t < beat.last) return .{ .a = -3.3 + 0.7 * palm_parts.part(t, beat.over, 5), .r = tall };
    return .{ .a = -2.6 + 2.8 * palm_parts.part(t, beat.last, 3), .r = tall };
}

const Blow = struct { t: usize = 999, at: [2]f64 = .{ 0, 0 }, size: f64 = 0 };

const vault_at = 9;
const heel_turn = 14;
/// from the blow from below to the grip on the one it struck
const falls = 13;
const grip_turn = -0.7;
/// where the turn over his head hands over to the drag
const now_at_drag = -2.3;
const heel_reach = [2]f64{ 25, 9 };
const vaulted_at = vault_at + heel_turn;
const rising = 2;

fn swinging(cast: cyborg_ideas.Cast, out: []Canvas, level: usize, keys: []const Key) void {
    const beat: Beat = .of(keys);
    const vaults = level == 1;
    const poses = cyborg_ideas.plan(if (vaults) 47 else 36, keys);
    const post = poses[vault_at].x + 15;
    var foes = [4]tossed.Foe{
        .{ .x = if (vaults) 97 else 66 },
        .{ .x = if (vaults) 114 else 97 },
        .{ .x = if (vaults) 138 else 124 },
        .{ .x = if (level == 2) 164 else 146, .gone = level < 2 },
    };
    var weapon: ?usize = null;
    // the last level: who is struck first pinches the held one and hangs on, the club is two long
    var hooked: ?struct { foe: usize, t: usize } = null;
    var blows: [8]Blow = @splat(.{});
    var count: usize = 0;
    var broke: Blow = .{};
    const take_at = beat.third + 1 + falls;
    var falling: ?usize = null;
    // the caught one tips onto the grass, the others lie at once
    const laid_at = if (level == 2) beat.drag + 3 else beat.drag;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const wheels = vaults and t >= vault_at and t < vaulted_at;
        const acting = t >= 5 and t < beat.end;
        const root = if (acting) cast.mark("paul", pose) else .{ pose.x, ground - 10 };
        var now = turn_of(t, beat);
        if (level == 2 and t >= take_at and t < beat.drag) {
            const over_him = palm_parts.part(t, take_at, beat.drag - take_at);
            now.a = palm_parts.mix(grip_turn, now_at_drag, over_him);
        }
        // over him the round goes with him, no matter how his shoulder turns
        const held_from = if (level == 2 and t > take_at and t < beat.drag + 2)
            kit.mix(
                cast.mark("paul", poses[take_at]),
                root,
                palm_parts.part(t, take_at, beat.drag + 2 - take_at),
            )
        else
            root;
        const at = [2]f64{
            held_from[0] + @cos(now.a) * now.r[0],
            held_from[1] + 2 + @sin(now.a) * now.r[1],
        };
        if (t == beat.grab) weapon = 0;
        if (falling) |next| if (t == take_at) {
            weapon = next;
            falling = null;
        };
        if (weapon) |w| {
            const u: f64 = pick: {
                if (t < beat.heave) break :pick palm_parts.part(t, beat.grab, 6);
                break :pick 1;
            };
            foes[w].hold(
                palm_parts.mix(foes[w].x, at[0], u),
                palm_parts.mix(foes[w].lift, @max(0, ground - at[1] - 8), u),
                if (t >= laid_at and t < beat.over) 3.14 else now.a,
            );
        }
        const longer: f64 = if (hooked) |own| 14 * palm_parts.part(t, own.t, 4) else 0;
        const tip = [2]f64{
            at[0] + @cos(now.a) * longer,
            at[1] + @sin(now.a) * longer * now.r[1] / now.r[0],
        };
        if (hooked) |own| {
            const foe = &foes[own.foe];
            const near = palm_parts.part(t, own.t, 4);
            foe.hold(
                palm_parts.mix(foe.x, tip[0], near),
                palm_parts.mix(foe.lift, @max(0, ground - tip[1] - 8), near),
                if (t >= beat.drag and t < beat.over) 3.14 else now.a,
            );
        }
        // his heels come round on the first one, it hops over his hand to him
        if (vaults and t == vault_at + 7) {
            foes[0].send(poses[vaulted_at + 3].x + 17, 3.1);
            blows[count] = .{ .t = t, .at = .{ foes[0].x - 7, ground - 11 }, .size = 15 };
            count += 1;
        }
        // whoever stands in the way of the drag is run down with his shoulder
        if (t >= beat.drag and t < beat.over) for (&foes, 0..) |*foe, k| {
            const gap = foe.x - root[0];
            if (weapon == k or foe.held or foe.gone or foe.lift > 14) continue;
            if (gap < 4 or gap > 15) continue;
            blows[count % 8] = .{ .t = t, .at = .{ foe.x - 7, ground - 10 }, .size = 11 };
            count += 1;
            foe.send(poses[beat.last + 2].x + 34, 2.7);
        };
        const strikes = [4]usize{ beat.first + 2, beat.second + 2, beat.third + 1, beat.last + 2 };
        for (strikes, 0..) |strike, n| if (t == strike) {
            const w = weapon orelse continue;
            const reach = ([4]f64{ 19, 32, 26, 19 })[n];
            for (&foes, 0..) |*foe, k| {
                const gap = foe.x - tip[0];
                if (k == w or foe.gone or gap < -16 - longer or gap > reach) continue;
                if (hooked) |own| if (own.foe == k) continue;
                blows[count % 8] = .{
                    .t = t,
                    .at = .{ foe.x - 5, ground - 11 - foe.lift },
                    .size = ([4]f64{ 13, 14, 17, 18 })[n],
                };
                count += 1;
                switch (n) {
                    0 => if (level == 3) {
                        foe.jolt();
                        hooked = .{ .foe = k, .t = t };
                        break;
                    } else foe.hit(1.5, 2.6),
                    // the first one goes up, there the blow from below finds it
                    1 => if (k == @max(1, level - 1)) {
                        foe.send(96, 3.9);
                    } else foe.hit(1.2, 2.4),
                    2 => if (level == 2 and falling == null) {
                        // it turns over once and comes down where his hand will be
                        const under = cast.mark("paul", poses[take_at]);
                        const goal = palm_parts.polar(.{ under[0], under[1] + 2 }, grip_turn, 21);
                        const drop = ground - goal[1] - 8 - foe.lift;
                        const pull = 0.34 * float(falls * (falls - 1) / 2);
                        foe.hit((goal[0] - foe.x) / float(falls), (drop + pull) / float(falls));
                        foe.turn = (tau + grip_turn) / float(falls);
                        falling = k;
                    } else foe.hit(0.2, 2.5),
                    else => foe.hit(4.4, 3.4 + 0.4 * float(k)),
                }
            }
            foes[w].jolt();
            if (hooked) |own| foes[own.foe].jolt();
            const spent = (n == 2 and level == 2) or n == 3;
            if (spent) {
                broke = .{ .t = t, .at = tip };
                if (hooked) |own| foes[own.foe].gone = true;
                hooked = null;
                if (level > 1) foes[w].gone = true else foes[w].hit(2.8, 2.6);
                weapon = null;
            }
        };
        for (&foes) |*foe| foe.step();
        if (t >= beat.drag and t < beat.last + 30) {
            const to = if (t < beat.over) root[0] - 24 else poses[beat.over].x - 24;
            tossed.furrows(c, poses[beat.drag].x - 26, to, 10 + (t -| beat.over), 2);
        }
        const heat = palm_parts.part(t, beat.drag, beat.over - beat.drag) * float(level) / 3;
        const flat = t >= beat.coil and t < beat.low + 3;
        // the round blow: he turns on one heel, the other leg out against the weight he swings
        const turns = t >= beat.coil + 1 and t < beat.low;
        const arc = arc_of(t, level, beat, longer);
        const about: [2]f64 = .{ root[0], root[1] + 2 };
        if (arc) |own| if (flat) tossed.swing(c, about, own.arc, own.age, .back);
        // the shells of the broken one fly behind the next, so that it is seen to fall
        const next_falls = level == 2 and t < beat.over;
        if (next_falls) {
            if (palm_parts.since(t, broke.t)) |age| broken(c, broke.at, age, level);
            const over_him: tossed.Arc = .{
                .r = .{ 21, 21 },
                .from = grip_turn + 0.4,
                .to = now.a,
                .wide = 13,
                .ramp = &air,
            };
            const hub: [2]f64 = .{ held_from[0], held_from[1] + 2 };
            if (t > take_at) tossed.swing(c, hub, over_him, t -| (beat.drag - 2), .all);
        }
        for (blows) |blow| if (palm_parts.since(t, blow.t)) |age|
            kit.burst(c, blow.at, age, blow.t, blow.size, accents[level - 1]);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age|
            dust_of(c, blow, age, k);
        if (level > 1) if (palm_parts.since(t, broke.t)) |age|
            kit.burst(c, broke.at, age, 11, 15 + 4 * float(level), accents[level - 1]);
        if (!wheels) for (foes, 0..) |foe, k| {
            const hangs = if (hooked) |own| own.foe == k else false;
            const swung = weapon == k or hangs;
            if (!swung or flat and @sin(now.a) < 0) foe.show(c, cast, t + k * 4);
        };
        const behind = weapon != null and @cos(now.a) < -0.2;
        var grip = palm_parts.polar(root, now.a, 13);
        if (weapon) |w| grip = .{
            foes[w].x - @cos(now.a) * 7,
            ground - 8 - foes[w].lift - @sin(now.a) * 5,
        };
        // the open hand goes out to the one that falls to him
        if (falling) |next| {
            const foe = foes[next];
            const to = std.math.atan2(ground - 8 - foe.lift - root[1], foe.x - root[0]);
            const out_to = palm_parts.eased(.cubic, t, take_at - 8, 5);
            grip = palm_parts.polar(root, palm_parts.mix(now.a, to, out_to), 13 + 2 * out_to);
        }
        if (wheels) {
            wheeling(c, cast, pose, post, t, vault_at, &foes);
        } else if (vaults and t >= vaulted_at and t < vaulted_at + rising) {
            rise(c, cast, pose, post, t - vaulted_at);
        } else if (acting) {
            if (behind and !turns) palm_parts.machine(c, root, grip, .{});
            if (behind) if (hooked) |own| {
                foes[own.foe].show(c, cast, t + 4);
                hot(c, foes[own.foe], heat, t + 5);
            };
            if (behind) if (weapon) |w| {
                foes[w].show(c, cast, t);
                hot(c, foes[w], heat, t);
            };
            if (turns) {
                whirled(c, cast, pose, now.a, grip);
            } else _ = palm_parts.man(c, cast, pose, .{});
            if (arc) |own| tossed.swing(c, about, own.arc, own.age, if (flat)
                .front
            else
                .all);
            if (!behind and !turns) palm_parts.machine(c, root, grip, .{
                .rows = if (weapon == null) palm_parts.palm else palm_parts.fist,
            });
            if (!behind) if (hooked) |own| {
                foes[own.foe].show(c, cast, t + 4);
                hot(c, foes[own.foe], heat, t + 5);
            };
            if (!behind) if (weapon) |w| {
                foes[w].show(c, cast, t);
                hot(c, foes[w], heat, t);
            };
        } else cyborg_ideas.body(c, cast, pose, null);
        if (weapon != null and t >= beat.drag and t < beat.over) for (0..2) |k| kit.sparks(
            c,
            .{ foes[weapon.?].x + 4, ground },
            (t + k * 4) % 8,
            t / 8 + k,
            .{ .n = 1 + level, .aim = -155, .fan = 24, .speed = 3 + float(level) },
        );
        if (vaults) if (palm_parts.since(t, vault_at)) |age| {
            tossed.furrows(c, post - 4, post + 5, age, 2);
        };
        if (palm_parts.since(t, beat.grab)) |age|
            palm_parts.rays(c, .{ poses[beat.grab].x + 10, ground - 9 }, age, 5, &air, 1);
        if (level == 2) if (palm_parts.since(t, take_at)) |age| {
            const under = cast.mark("paul", poses[take_at]);
            palm_parts.rays(c, palm_parts.polar(under, grip_turn, 14), age, 4, &air, 1);
        };
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age| {
            struck_dust(c, blow, age, k * 3 + 1, level);
        };
        if (level > 1) if (palm_parts.since(t, broke.t)) |age| {
            if (!next_falls) broken(c, broke.at, age, level);
            if (level == 3) burning(c, broke.at, age);
        };
    }
}

/// nobody in reach: his hand holds the grass, he is the club, his heels go once round it
fn wheeling(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    post: f64,
    t: usize,
    from: usize,
    foes: []const tossed.Foe,
) void {
    const step = t - from;
    const near = step * 2 >= heel_turn;
    if (near) for (foes, 0..) |foe, k| foe.show(c, cast, t + k * 4);
    const up = palm_parts.part(step, 0, 2) * (1 - 0.6 * palm_parts.part(step, 11, 3));
    wheel_at(c, cast, pose, post, float(step) / float(heel_turn), up);
    if (!near) for (foes, 0..) |foe, k| foe.show(c, cast, t + k * 4);
}

/// `u` turns round the hand that holds the grass
fn wheel_at(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    post: f64,
    u: f64,
    up: f64,
) void {
    const a = std.math.pi + tau * u;
    const about: [2]f64 = .{ post, ground - 9 };
    const reach = heel_reach;
    const sweep: tossed.Arc = .{
        .r = reach,
        .from = @max(std.math.pi, a - 1.9),
        .to = a,
        .wide = 6,
        .ramp = &air,
    };
    const near = @sin(a) >= 0;
    tossed.swing(c, about, sweep, 0, .back);
    tossed.swing(c, about, sweep, 0, .front);
    var own = pose;
    own.move = heel;
    own.frame = @intFromFloat(@mod(u * heel_turn + 0.01, heel_turn));
    own.x = @round(post + @cos(a) * 9);
    const lift = @round((5 - 3 * @sin(a)) * up);
    const hip: [2]f64 = .{ own.x + @cos(a) * 3, ground - lift - 5 };
    if (!near) legs(c, hip, about, reach, a);
    const root = palm_parts.man(c, cast, own, .{ .lift = lift });
    if (near) legs(c, hip, about, reach, a);
    palm_parts.machine(c, root, .{ post, ground - 1 }, .{});
}

/// the round is over: his knees come in under him while the hand still holds the grass
fn rise(c: Canvas, cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose, post: f64, step: usize) void {
    var own = pose;
    own.move = heel;
    own.frame = @intCast(heel_turn + step);
    own.x = post - 10;
    if (step == 0) {
        const hip: [2]f64 = .{ own.x - 3, ground - 7 };
        legs(c, hip, .{ post, ground - 5 }, .{ 20, 0 }, std.math.pi);
    }
    const root = palm_parts.man(c, cast, own, .{ .lift = if (step == 0) 2 else 0 });
    palm_parts.machine(c, root, .{ post, ground - 1 }, .{});
}

/// both straight out from the hip, the hind one a little behind
fn legs(c: Canvas, hip: [2]f64, about: [2]f64, reach: [2]f64, a: f64) void {
    for ([2]f64{ 0.3, 0 }, [2]f64{ 0.72, 1 }) |late, far| {
        const boot: [2]f64 = .{
            about[0] + @cos(a - late) * reach[0] * far,
            about[1] + @sin(a - late) * reach[1] * far,
        };
        c.line(hip[0], hip[1], boot[0], boot[1], &.{ .ink, .rust, .wine, .ink });
        c.disc(boot[0], boot[1], 2.6, .ink, 1);
        c.disc(boot[0], boot[1], 1.6, .rust, 1);
    }
}

/// the dust of a blow, when the foe is read; it lies behind them all
fn dust_of(c: Canvas, blow: Blow, age: usize, seed: usize) void {
    const settling = palm_parts.since(age, 6) orelse return;
    const foot: [2]f64 = .{ blow.at[0], ground + 1 };
    palm_parts.puff(c, settling, foot, seed, .{ .push = 2, .size = 3.4, .life = 14 });
}

/// the chips of a blow
fn struck_dust(c: Canvas, blow: Blow, age: usize, seed: usize, level: usize) void {
    if (level > 1) aftermath.bits(c, blow.at, age, seed, level, 0.6);
    palm_parts.scatter(c, age, blow.at, seed, .{
        .count = 2,
        .angle = -1,
        .speed = 3,
        .ramp = &tossed.shell,
    });
}

/// the dragged shell glows, at the last level it burns
fn hot(c: Canvas, foe: tossed.Foe, heat: f64, t: usize) void {
    if (heat < 0.25) return;
    const count: usize = @intFromFloat(3 + heat * 5);
    for (0..count) |k| {
        const x = foe.x - 8 + float(k) * 16 / float(count);
        const y = ground - 5 - foe.lift - 5 * palm_parts.noise(k, 2);
        const long = heat * (6 + 8 * palm_parts.noise(k, t / 3));
        palm_parts.blade(c, .{ x, y }, -2.4, long, 4.4 * heat + 1, .red);
        palm_parts.blade(c, .{ x, y }, -2.4, long * 0.75, 3 * heat + 0.6, .orange);
        if (heat > 0.5) palm_parts.blade(c, .{ x, y }, -2.4, long * 0.45, 1.8, .sand);
    }
}

const Swept = struct { arc: tossed.Arc, age: usize };

fn arc_of(t: usize, level: usize, beat: Beat, longer: f64) ?Swept {
    const ends = [4][3]f64{
        .{ -2.9, 0.2, 21 }, .{ 3.2, -0.3, 23 }, .{ 0.5, -1.6, 21 }, .{ -2.9, 0.2, 21 },
    };
    for ([4]usize{ beat.first, beat.second, beat.third, beat.last }, ends, 0..) |from, end, n| {
        const age = palm_parts.since(t, from) orelse continue;
        if (age > 11) continue;
        const done = @min(1, float(age + 1) / 3);
        const high: f64 = if (n == 1) 7 else end[2];
        return .{ .age = age -| 2, .arc = .{
            .r = .{ end[2] + longer / 2, high * (1 + longer / 2 / end[2]) },
            .from = end[0],
            .to = end[0] + (end[1] - end[0]) * done,
            .wide = if (n == 1) 10 + longer / 3 else 15 + longer / 2,
            .ramp = accents[level - 1],
            .seed = n + 1,
        } };
    }
    return null;
}

/// both burst: their shells fly out in a fan with fire behind them and burn out on the grass
fn burning(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 26) return;
    for (0..5) |k| {
        const aim = -0.2 - 0.27 * float(k);
        const speed = 3 + 1.4 * palm_parts.noise(k, 5);
        const down = down: {
            for (1..27) |n| if (palm_parts.fall(at, aim, speed, 0.34, float(n))[1] > ground)
                break :down n;
            break :down 27;
        };
        const p = palm_parts.fall(at, aim, speed, 0.34, float(@min(age, down)));
        const lying = age >= down;
        if (lying and age > down + 9) continue;
        const was = palm_parts.fall(at, aim, speed, 0.34, float(age) - 1);
        const back = if (lying) palm_parts.up else std.math.atan2(was[1] - p[1], was[0] - p[0]);
        const long = if (lying)
            (9 + 3 * palm_parts.noise(k, age / 2)) * (1 - float(age - down) / 10)
        else
            @min(15, 5 * float(age + 1));
        palm_parts.blade(c, p, back, long, 6, .red);
        palm_parts.blade(c, p, back, long * 0.75, 4, .orange);
        palm_parts.blade(c, p, back, long * 0.45, 2.4, .sand);
        c.disc(p[0], p[1], 2.8, .ink, 1);
        c.disc(p[0], p[1], 1.8, if (k % 2 == 0) .wine else .rust, 1);
    }
}

/// the held one is spent: it goes to pieces, plates first
pub fn broken(c: Canvas, at: [2]f64, age: usize, level: usize) void {
    palm_parts.scatter(c, age, at, 31, .{
        .count = 5 + 2 * level,
        .angle = -1,
        .spread = 2.6,
        .speed = 4.2,
        .life = 34,
        .ramp = &tossed.shell,
        .big = true,
    });
    palm_parts.scatter(c, age, at, 37, .{
        .count = 4,
        .angle = -1.2,
        .spread = 3,
        .speed = 3.4,
        .life = 30,
        .ramp = &palm_parts.iron,
    });
}

/// him turning with his catch on one heel: side, front, side, back
pub fn whirled(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    a: f64,
    grip: [2]f64,
) void {
    var turned = pose;
    var flip = false;
    turned.move = sole;
    const eighth = @mod(a, tau) / tau * 8;
    if (eighth > 1 and eighth < 2.6) turned.move = sole ++ "_down";
    if (eighth >= 2.6 and eighth < 5.4) flip = true;
    if (eighth >= 5.4 and eighth < 7) turned.move = sole ++ "_up";
    turned.x -= @round(@cos(a) * 3);
    turned.frame = @intCast((pose.age / 4) % 2);
    const root: [2]f64 = .{ turned.x + @cos(a) * 4, ground - 10 };
    const away = @sin(a) < -0.2;
    if (away) palm_parts.machine(c, root, grip, .{});
    _ = palm_parts.man(c, cast, turned, .{ .flip = flip });
    if (!away) palm_parts.machine(c, root, grip, .{});
}
