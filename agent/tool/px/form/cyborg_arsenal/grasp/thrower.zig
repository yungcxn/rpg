//! the thrower: a foe in the hand is the weapon; it cracks with every blow until it breaks

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const palm_parts = @import("palm_parts.zig");
const tossed = @import("tossed.zig");
const iron_foot = @import("iron_foot.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Key = cyborg_ideas.Key;
const start_of = cyborg_ideas.start_of;
const is = cyborg_ideas.is;
const tau = std.math.tau;
const club = "bare_hn_club";
const drag = "bare_hn_drag";
const sole = "bare_hn_sole";
const stamp = "bare_hn_stamp";
const hurl = "bare_hn_hurl";
const heel = "bare_hn_heel";
const air = [4]palm_parts.Color{ .snow, .sand, .orange, .rust };
const gilt = [4]palm_parts.Color{ .snow, .sand, .pink, .purple };
const fire = [4]palm_parts.Color{ .snow, .sand, .orange, .red };
const accents = [3]*const [4]palm_parts.Color{ &air, &gilt, &fire };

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
        // the round blow: the foot opens before the row, whoever it reaches reels
        if (t == beat.coil + 4) for (&foes, 0..) |*foe, k| {
            const sole_x = pose.x - @cos(now.a) * foot_reach(level);
            const own = weapon == k or foe.held or foe.gone or foe.lift > 6;
            if (own or @abs(foe.x - sole_x) > 18) continue;
            foe.jolt();
            blows[count % 8] = .{ .t = t, .at = .{ sole_x + 1, ground - 9 }, .size = 9 };
            count += 1;
        };
        for (&foes) |*foe| foe.step();
        if (t >= beat.drag and t < beat.last + 30) {
            const to = if (t < beat.over) root[0] - 24 else poses[beat.over].x - 24;
            tossed.furrows(c, poses[beat.drag].x - 26, to, 10 + (t -| beat.over), 2);
        }
        const heat = palm_parts.part(t, beat.drag, beat.over - beat.drag) * float(level) / 3;
        const flat = t >= beat.coil and t < beat.low + 3;
        // the round blow: he turns on one heel, the other boot unfolds against the weight he swings
        const turns = t >= beat.coil + 1 and t < beat.low;
        const foot: iron_foot.How = .{
            .stage = if (t < beat.coil + 4) @max(1, level - 1) else level,
            .level = level,
            .fresh = (t -| beat.coil) % 4 + if (t < beat.coil + 5) @as(usize, 0) else 9,
        };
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
            wheeling(c, cast, pose, post, t, vault_at, &foes, 1);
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
                whirled(c, cast, pose, now.a, grip, foot);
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
    level: usize,
) void {
    const step = t - from;
    const near = step * 2 >= heel_turn;
    if (near) for (foes, 0..) |foe, k| foe.show(c, cast, t + k * 4);
    wheel_at(c, cast, pose, post, float(step) / float(heel_turn), .{
        .stage = if (step < 4) 1 else 2,
        .level = level,
        .fresh = if (step < 4) step else step - 4,
    }, palm_parts.part(step, 0, 2) * (1 - 0.6 * palm_parts.part(step, 11, 3)));
    if (!near) for (foes, 0..) |foe, k| foe.show(c, cast, t + k * 4);
}

/// `u` turns round the hand that holds the grass
fn wheel_at(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    post: f64,
    u: f64,
    how: iron_foot.How,
    up: f64,
) void {
    const a = std.math.pi + tau * u;
    const about: [2]f64 = .{ post, ground - 9 };
    const wider = 3.5 * float(how.stage -| 2);
    const reach: [2]f64 = .{ heel_reach[0] + wider, heel_reach[1] };
    const sweep: tossed.Arc = .{
        .r = .{ reach[0] + wider, reach[1] },
        .from = @max(std.math.pi, a - 1.9),
        .to = a,
        .wide = 3 + 2 * float(how.stage),
        .ramp = accents[how.level - 1],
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
    var foot = how;
    foot.thin = @max(0.6, @abs(@cos(a)));
    if (!near) legs(c, hip, about, reach, a, foot);
    const root = palm_parts.man(c, cast, own, .{ .lift = lift });
    if (near) legs(c, hip, about, reach, a, foot);
    palm_parts.machine(c, root, .{ post, ground - 1 }, .{});
}

/// the hold's turns get shorter: the frame each begins, the last is the end
const fell_from = 38;
const fells = [_]usize{ fell_from, fell_from + 13, fell_from + 24, fell_from + 33, fell_from + 41 };
const felled = fells[4];
const trod = felled + 9;

const fell_keys = [_]Key{
    .{ .move = "idle", .frame = 0, .hold = 5 },
    .{ .move = club, .frame = 0, .hold = 4, .go = 14, .out = .cubic },
    .{ .move = heel, .frame = 0, .hold = heel_turn },
    .{ .move = heel, .frame = 14, .hold = 1 },
    .{ .move = heel, .frame = 15, .hold = 2 },
    .{ .move = club, .frame = 6, .hold = 4 },
    .{ .move = "idle", .frame = 1, .hold = 4 },
    .{ .move = club, .frame = 0, .hold = 4, .out = .cubic },
    .{ .move = heel, .frame = 0, .hold = felled - fell_from },
    .{ .move = heel, .frame = 15, .hold = 2, .go = 5 },
    // a long step in, the sole comes down on its foot
    .{ .move = stamp, .frame = 0, .hold = 3, .go = 9 },
    .{ .move = stamp, .frame = 1, .hold = 4, .go = 10 },
    .{ .move = stamp, .frame = 2, .hold = 9, .go = 1 },
    .{ .move = stamp, .frame = 3, .hold = 6, .go = -2 },
    .{ .move = club, .frame = 6, .hold = 6, .go = -8, .out = .cubic },
    .{ .move = "idle", .frame = 0, .hold = 14 },
};

/// a big foe is not lifted: his hand holds the grass, the foot grows turn by turn and sweeps its
/// legs until it kneels, then it comes down on its front
pub fn felling(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
    const level = 2;
    const poses = cyborg_ideas.plan(44, &fell_keys);
    var big: tossed.Big = .{ .x = 108 };
    var sink: f64 = 0;
    var goal: f64 = 0;
    var blows: [8]Blow = @splat(.{});
    var count: usize = 0;
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const post = poses[vault_at].x + 15;
        var u: f64 = 0;
        var turn: usize = 0;
        const wheels = is(pose.move, heel) and pose.frame == 0;
        if (t < fell_from) u = float(t -| vault_at) / heel_turn else if (wheels) {
            while (t >= fells[turn + 1]) turn += 1;
            u = float(t - fells[turn]) / float(fells[turn + 1] - fells[turn]);
        }
        const before = if (t < fell_from) 1.0 / 14.0 else 1 / float(fells[turn + 1] - fells[turn]);
        const last = t >= fell_from;
        const front = post + 26;
        if (wheels and u >= 0.5 and u - before < 0.5) {
            blows[count] = .{
                .t = t,
                .at = .{ front + 4, ground - 6 },
                .size = 13 + 3 * float(turn),
            };
            count += 1;
            big.hit(if (last) 0.5 else 1.4);
            goal = if (last) 2.2 * float(turn + 1) else 2;
        }
        if (t == trod) {
            big.hit(1.6);
            blows[count] = .{ .t = t, .at = .{ big.x - 4, ground - 12 }, .size = 21 };
            count += 1;
            goal = 11;
        }
        if (t == 28 or t == trod + 18) goal = 0;
        sink += (goal - sink) * if (goal < sink) @as(f64, 0.2) else 0.5;
        big.step();
        if (palm_parts.since(t, trod)) |age|
            iron_foot.stamp(c, poses[trod].x + sole_ahead + 4, age, level);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age|
            dust_of(c, blow, age, k);
        const near = wheels and u >= 0.5;
        if (near or !wheels) try iron_foot.kneeler(c, cast, big, sink);
        for (blows) |blow| if (palm_parts.since(t, blow.t)) |age|
            kit.burst(c, blow.at, age, blow.t, blow.size, &gilt);
        if (wheels) {
            const stage = if (last) @min(3, turn + 1) else 1;
            const fresh = if (last and turn < 3) t - fells[turn] else t -| vault_at;
            const foot: iron_foot.How = .{ .stage = stage, .level = level, .fresh = fresh };
            wheel_at(c, cast, pose, post, u, foot, 1);
            if (!near) try iron_foot.kneeler(c, cast, big, sink);
            if (last) tossed.furrows(c, post - 4, post + 5, 6, 2);
        } else if (is(pose.move, heel)) {
            if (last) falling_foot(c, pose, t + stamped_at - trod, level, false);
            rise(c, cast, pose, post, pose.frame - 14);
        } else if (t >= 5 and t < 122 and !is(pose.move, "idle")) {
            falling_foot(c, pose, t + stamped_at - trod, level, false);
            const root = palm_parts.man(c, cast, pose, .{});
            palm_parts.machine(c, root, cast.mark("fist", pose), .{ .rows = palm_parts.palm });
        } else cyborg_ideas.body(c, cast, pose, null);
        if (t >= felled) falling_foot(c, pose, t + stamped_at - trod, level, true);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age|
            struck_dust(c, blow, age, k * 5 + 2, level);
    }
}

/// the round is over: his knees come in under him while the hand still holds the grass
fn rise(c: Canvas, cast: cyborg_ideas.Cast, pose: cyborg_ideas.Pose, post: f64, step: usize) void {
    var own = pose;
    own.move = heel;
    own.frame = @intCast(heel_turn + step);
    own.x = post - 10;
    if (step == 0) {
        const hip: [2]f64 = .{ own.x - 3, ground - 7 };
        legs(c, hip, .{ post, ground - 5 }, .{ 20, 0 }, std.math.pi, .{
            .stage = 1,
            .level = 1,
        });
    }
    const root = palm_parts.man(c, cast, own, .{ .lift = if (step == 0) 2 else 0 });
    palm_parts.machine(c, root, .{ post, ground - 1 }, .{});
}

/// straight out from the hip: one boot tucked under, the other opens into the iron foot
fn legs(c: Canvas, hip: [2]f64, about: [2]f64, reach: [2]f64, a: f64, how: iron_foot.How) void {
    const tucked: [2]f64 = .{
        about[0] + @cos(a - 0.3) * reach[0] * 0.72,
        about[1] + @sin(a - 0.3) * reach[1] * 0.72,
    };
    c.line(hip[0], hip[1], tucked[0], tucked[1], &.{ .ink, .rust, .wine, .ink });
    c.disc(tucked[0], tucked[1], 2.6, .ink, 1);
    c.disc(tucked[0], tucked[1], 1.6, .rust, 1);
    const ankle: [2]f64 = .{
        about[0] + @cos(a) * (reach[0] - 3),
        about[1] + @sin(a) * reach[1],
    };
    iron_foot.draw(c, hip, ankle, how);
}

/// the dust of a blow, when the foe is read; it lies behind them all
fn dust_of(c: Canvas, blow: Blow, age: usize, seed: usize) void {
    const settling = palm_parts.since(age, 6) orelse return;
    const foot: [2]f64 = .{ blow.at[0], ground + 1 };
    palm_parts.puff(c, settling, foot, seed, .{ .push = 2, .size = 3.4, .life = 14 });
}

/// the chips of a blow
fn struck_dust(c: Canvas, blow: Blow, age: usize, seed: usize, level: usize) void {
    if (level > 1) iron_foot.bits(c, blow.at, age, seed, level, 0.6);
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
fn broken(c: Canvas, at: [2]f64, age: usize, level: usize) void {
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

const rounds_at = 46;
const turning = 42;
const loose = rounds_at + turning;
const stamped_at = loose + 9;

/// after the throw nobody is near: the first level shows the round on his heels
const heels_at = 106;
const up_at = heels_at + heel_turn;

fn thrown_keys(comptime level: usize) []const Key {
    const all = [_]Key{
        .{ .move = "idle", .frame = 0, .hold = 5 },
        .{ .move = club, .frame = 0, .hold = 5, .go = 16, .out = .quart },
        .{ .move = sole, .frame = 0, .hold = 12 },
        .{ .move = hurl, .frame = 0, .hold = 7, .go = 4, .out = .cubic },
        .{ .move = hurl, .frame = 1, .hold = 7, .go = 6 },
        .{ .move = club, .frame = 0, .hold = rounds_at - 36, .go = 14, .out = .quart },
        .{ .move = sole, .frame = 0, .hold = turning },
        .{ .move = hurl, .frame = 0, .hold = 2, .go = 4 },
        .{ .move = stamp, .frame = 0, .hold = 2, .go = 5 },
        .{ .move = stamp, .frame = 1, .hold = 5, .go = if (level == 1) 7 else 11 },
        .{ .move = stamp, .frame = 2, .hold = if (level == 1) 4 else 8, .go = 2 },
        .{ .move = stamp, .frame = 3, .hold = if (level == 1) 2 else 5 },
    } ++ if (level == 1) [_]Key{
        .{ .move = club, .frame = 0, .hold = 3, .go = -5, .out = .cubic },
        .{ .move = heel, .frame = 0, .hold = heel_turn },
        .{ .move = club, .frame = 0, .hold = 4, .go = 7, .out = .cubic },
        .{ .move = "idle", .frame = 0, .hold = 12 },
    } else [_]Key{
        .{ .move = hurl, .frame = 1, .hold = 6 },
        .{ .move = "idle", .frame = 0, .hold = 12 },
        .{ .move = "idle", .frame = 1, .hold = 12 },
    };
    return &all;
}

pub fn heavy(comptime level: usize) fn (cyborg_ideas.Cast, []Canvas) anyerror!void {
    return struct {
        const keys = thrown_keys(level);
        fn draw(cast: cyborg_ideas.Cast, out: []Canvas) anyerror!void {
            try throwing(cast, out, level, keys);
        }
    }.draw;
}

fn stamp_x(poses: [cyborg_ideas.frames]cyborg_ideas.Pose) f64 {
    return poses[stamped_at].x + sole_ahead + 4;
}

/// the throw's leg by frame, the ankle from where he stands, the tilt of the sole: it comes through
/// from behind, is thrown high as he leans back, hangs and falls
const Tread = struct { x: f64, up: f64, tilt: f64 };
const treads = [_]Tread{
    .{ .x = -19, .up = 15, .tilt = 0.5 },  .{ .x = -12, .up = 18, .tilt = 0.4 },
    .{ .x = 1, .up = 23, .tilt = 0.1 },    .{ .x = 12, .up = 29, .tilt = -0.35 },
    .{ .x = 17, .up = 33, .tilt = -0.6 },  .{ .x = 19, .up = 35, .tilt = -0.7 },
    .{ .x = 20, .up = 35, .tilt = -0.68 }, .{ .x = 21, .up = 31, .tilt = -0.5 },
    .{ .x = 22, .up = 22, .tilt = -0.2 },
};
const sole_ahead = 22;

fn falls_at(pose: cyborg_ideas.Pose, t: usize, level: usize) ?iron_foot.How {
    if (t < loose or t > stamped_at + 13 or is(pose.move, club)) return null;
    const full = @min(3, level + 1);
    const lies: usize = if (level == 1) 4 else 8;
    const folded = @min(full - 1, (t -| (stamped_at + lies)) / 3);
    return .{ .stage = full - folded, .level = level };
}

/// after the throw the foot comes down at its biggest, then folds back; `front` is what is drawn
/// before him: while it is behind his hip he covers it
fn falling_foot(c: Canvas, pose: cyborg_ideas.Pose, t: usize, level: usize, front: bool) void {
    const how = falls_at(pose, t, level) orelse return;
    const hip: [2]f64 = .{ pose.x - 1, ground - 6 };
    const high = iron_foot.heights[how.stage - 1] - 2;
    const planted: Tread = .{ .x = sole_ahead, .up = high, .tilt = 0 };
    const step = if (t < stamped_at) treads[t - loose] else planted;
    if ((step.x > 8) != front) return;
    if (t > loose and t < stamped_at + 3) wake(c, pose.x, t, level);
    iron_foot.tread(c, hip, .{ pose.x + step.x, ground - step.up }, step.tilt, how);
}

/// the air torn along the way the sole came, blunt at the sole, in strands at its start
fn wake(c: Canvas, x: f64, t: usize, level: usize) void {
    const planted = [2]f64{ x + sole_ahead + 4, ground };
    const late = t -| (stamped_at - 1);
    const ramp = iron_foot.ramps[level - 1];
    const long = 3 - late;
    for (0..long) |back| {
        const own = t - back - late;
        if (own <= loose) break;
        const to = if (own >= stamped_at) planted else sole_of(x, own);
        const from = sole_of(x, own - 1);
        const gap = std.math.hypot(to[0] - from[0], to[1] - from[1]);
        const nx = -(to[1] - from[1]) / @max(1, gap);
        const ny = (to[0] - from[0]) / @max(1, gap);
        var d: f64 = 0;
        while (d < gap) : (d += 0.5) {
            const u = (float(long - 1 - back) + d / @max(1, gap)) / float(long);
            var s: f64 = -8;
            while (s <= 8) : (s += 0.5) {
                const lane: usize = @intFromFloat(@floor((s + 8) / 2.4));
                if (0.25 + 0.6 * palm_parts.noise(lane, 6) > u) continue;
                const near = kit.mix(from, to, d / @max(1, gap));
                const tone: usize = @intFromFloat(@min(3, @abs(s) / 3 + (1 - u) * 2.4));
                c.put(near[0] + nx * s, near[1] + ny * s, ramp[tone]);
            }
        }
    }
}

fn sole_of(x: f64, t: usize) [2]f64 {
    const own = treads[t - loose];
    return .{ x + own.x + 4, ground - own.up + 9 };
}

/// one the burning ring took along: the frame, its place in the row behind the club
const Rider = struct { t: usize, place: f64 };

const Round = struct { from: usize, long: usize, turns: f64, far: f64 };

fn round_angle(own: Round, t: f64) f64 {
    const u = std.math.clamp((t - float(own.from)) / float(own.long), 0, 1);
    return tau * own.turns * std.math.pow(f64, u, 1.9);
}

fn throwing(
    cast: cyborg_ideas.Cast,
    out: []Canvas,
    level: usize,
    keys: []const Key,
) !void {
    const poses = cyborg_ideas.plan(if (level == 1) 24 else 36, keys);
    var foes: [4]tossed.Foe = switch (level) {
        1 => .{ .{ .x = 56 }, .{ .x = 88 }, .{ .x = 146 }, .{ .x = 0, .gone = true } },
        2 => .{ .{ .x = 68 }, .{ .x = 96 }, .{ .x = 158 }, .{ .x = 0, .gone = true } },
        else => .{ .{ .x = 68 }, .{ .x = 114 }, .{ .x = 153 }, .{ .x = 0, .gone = true } },
    };
    const take_at = 41;
    const short: Round = .{ .from = 10, .long = 12, .turns = if (level == 3) 2 else 1, .far = 20 };
    const full: Round = .{
        .from = rounds_at,
        .long = turning,
        .turns = ([3]f64{ 2, 4, 5 })[level - 1],
        .far = ([3]f64{ 23, 29, 33 })[level - 1],
    };
    const cx = poses[rounds_at].x;
    var flying: ?usize = null;
    var kicked: [4]bool = @splat(false);
    // the burning ring takes one along: more bodies would bury him and the foot
    var ringed: [4]?Rider = @splat(null);
    var riders: usize = 0;
    const calm: usize = if (level == 1) up_at + 4 else loose + 27;
    var unfolded: usize = 10;
    var stamped: ?usize = null;
    var caught: usize = 0;
    var blows: [8]Blow = @splat(.{});
    var count: usize = 0;
    const ramp: []const palm_parts.Color = accents[level - 1];
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const acting = t >= 5 and t < calm;
        const wheels = level == 1 and t >= heels_at and t < up_at;
        const round = if (t >= rounds_at) full else short;
        const spinning = (t >= rounds_at and t < loose) or (t >= 10 and t < 22);
        const angle = round_angle(round, float(t));
        const u = palm_parts.part(t, round.from, round.long);
        const r = [2]f64{ 17 + (round.far - 17) * u, 6 + 4 * u };
        const about = [2]f64{ pose.x, ground - 10 - 5 * u };
        const at = [2]f64{ about[0] + @cos(angle) * r[0], about[1] + @sin(angle) * r[1] };
        if (t == 34) for (foes, 0..) |foe, k| if (!foe.gone and foe.x < foes[caught].x) {
            caught = k;
        };
        const own = &foes[caught];
        if (spinning) own.hold(at[0], ground - at[1] - 6, angle);
        if (t >= 7 and t < 10) own.hold(own.x, 1, 0);
        if (t >= take_at and t < rounds_at) {
            const high = 3 * palm_parts.part(t, take_at, 5);
            own.hold(palm_parts.mix(own.x, cx + 17, 0.5), high, 0);
        }
        const freed = t == loose or t == 22;
        if (freed) {
            own.hit(if (t == loose) 7 + float(level) else 6, 1.1);
            own.lift = 7;
            own.flash = 0;
            own.turn = 0.8;
            flying = caught;
        }
        if (flying) |f| {
            for (&foes, 0..) |*foe, k| {
                const near = @abs(foe.x - foes[f].x) < 16 and foe.flash == 0;
                if (k == f or foe.gone or !near or ringed[k] != null) continue;
                if (foe.vx > 2) continue;
                blows[count % 8] = .{ .t = t, .at = .{ foe.x - 4, ground - 10 }, .size = 18 };
                count += 1;
                if (t < loose) {
                    foe.hit(1, 2.8);
                    foes[f].hit(-1.2, 2.4);
                    flying = null;
                    break;
                }
                foe.hit(4.6, 3 + 0.8 * float(k % 3));
                if (stamped != null) continue;
                // the thrown one bounces off the row and drops where the foot comes down
                const left = float(@max(3, stamped_at -| t));
                const drop = foes[f].lift / left;
                stamped = f;
                foes[f].hit((stamp_x(poses) + 3 - foes[f].x) / left, 0.17 * left - drop);
                flying = null;
                break;
            }
        }
        const before = round_angle(round, float(t -| 1));
        const most = float(@min(2, level));
        const grown = 1 + @min(most, 1.3 * u * most);
        const stage: usize = if (t < rounds_at) 1 else @intFromFloat(@floor(grown));
        const passes = @floor(angle / tau) > @floor(before / tau);
        // the wind of the last level draws them to the ring, the club strikes one a turn and the
        // ring takes it along
        if (level == 3 and t >= rounds_at + 10) for (&foes, 0..) |*foe, k| {
            if (k == caught) continue;
            const rider = ringed[k] orelse {
                if (t >= loose or foe.gone or kicked[k]) continue;
                const edge: f64 = if (k == 2) 54 else 34;
                if (foe.x > cx + edge and (k < 2 or riders > 0)) foe.x -= 0.7 + 1.5 * u;
                foe.hurt = 12;
                if (!passes or foe.x > cx + r[0] + 14 or riders > 0) continue;
                riders += 1;
                ringed[k] = .{ .t = t, .place = float(riders) };
                blows[count % 8] = .{ .t = t, .at = .{ foe.x - 4, ground - 10 }, .size = 16 };
                count += 1;
                foe.jolt();
                continue;
            };
            const lag = 1.05 * rider.place * palm_parts.part(t, rider.t, 8);
            const own_a = round_angle(full, float(@min(t, loose))) - lag +
                1.3 * float(t -| loose);
            if (t > loose and @cos(own_a) > 0.55 or t > loose + 5) {
                // it drops ahead of him, low, the foot comes down on it
                const left_to = float(@max(3, stamped_at -| t));
                stamped = k;
                const drop = foe.lift / left_to;
                foe.hit((stamp_x(poses) + 5 - foe.x) / left_to, 0.17 * left_to - drop);
                foe.flash = 0;
                ringed[k] = null;
                foe.held = false;
                continue;
            }
            if (t >= loose + 6) continue;
            const near = palm_parts.part(t, rider.t, 3);
            foe.hold(
                palm_parts.mix(foe.x, about[0] + @cos(own_a) * (r[0] + 3), near),
                palm_parts.mix(foe.lift, ground - about[1] - @sin(own_a) * r[1] - 6, near),
                own_a,
            );
        };
        // the iron foot is drawn over a foe: it is struck on that frame, harder by the foot's size
        if (t >= rounds_at + 6 and t < loose) for (&foes, 0..) |*foe, k| {
            if (k == caught or foe.gone or ringed[k] != null or foe.flash > 0) continue;
            const crossed = @floor(angle / tau + 0.5) > @floor(before / tau + 0.5);
            const ahead = -@cos(angle) * foot_reach(stage);
            const reach = if (crossed) @max(ahead, foot_reach(stage)) else ahead;
            if (reach < 20 or foe.x < cx or foe.x - 13 > cx + reach) continue;
            blows[count % 8] = .{
                .t = t,
                .at = .{ @min(foe.x - 6, cx + reach), ground - 9 },
                .size = 8 + 4 * float(stage),
            };
            count += 1;
            // the first one only reels, the burning club behind the foot takes it along
            if (level == 3 and riders == 0) {
                foe.jolt();
                continue;
            }
            const far = float(stage) * if (level == 3) @as(f64, 9) else 5;
            foe.send(foe.x + far, 1 + 0.6 * float(stage));
            kicked[k] = true;
        };
        if (level == 2 and t >= rounds_at + 12 and t < loose) for (&foes, 0..) |*foe, k| {
            if (k == caught or foe.gone) continue;
            // every turn that comes past shoves who stands in the ring
            if (passes and foe.x - cx < r[0] + 14) {
                foe.send(foe.x + 9, 1.4);
                blows[count % 8] = .{ .t = t, .at = .{ foe.x - 6, ground - 11 }, .size = 11 };
                count += 1;
            }
        };
        if (stamped) |k| if (t == stamped_at) {
            blows[count % 8] = .{ .t = t, .at = .{ foes[k].x + 9, ground - 6 }, .size = 15 };
            count += 1;
            for (&foes, 0..) |*foe, near| {
                const gap = foe.x - foes[k].x;
                if (near == k or gap < 0 or gap > 34 or foe.lift > 6) continue;
                foe.hit(3.4, 2.2);
            }
            foes[k].lift = 0;
            foes[k].hit(if (level == 1) 3.6 else 1.8, 3.4);
        };
        if (stamped) |k| if (t + 1 == stamped_at or t + 2 == stamped_at) {
            foes[k].hold(foes[k].x, foes[k].lift * 0.5, foes[k].angle);
        };
        for (&foes) |*foe| foe.step();
        if (palm_parts.since(t, stamped_at)) |age| iron_foot.stamp(c, stamp_x(poses), age, level);
        if (t >= rounds_at) ruts(c, cx, t, u, t -| loose);
        if (level == 3 and t >= rounds_at + 12 and t < loose) for (foes, 0..) |foe, k| {
            if (k != caught and ringed[k] == null) drawn_in(c, foe.x, t, k);
        };
        const u_was = palm_parts.part(t -| 1, round.from, round.long);
        const was = 1 + @min(most, 1.3 * u_was * most);
        if (t >= rounds_at and @floor(grown) > @floor(was)) unfolded = t;
        const foot: iron_foot.How = .{
            .stage = stage,
            .level = level,
            .fresh = t -| unfolded,
        };
        const trail: tossed.Arc = .{
            .r = .{ 17 + 6 * grown, 4.5 + grown },
            .from = @max(std.math.pi, angle + std.math.pi - 0.8 - 1.4 * u),
            .to = angle + std.math.pi,
            .wide = 3 + 2 * grown,
            .ramp = iron_foot.ramps[level - 1],
            .seed = t / 4,
        };
        if (spinning) tossed.swing(c, .{ about[0], ground - 8 }, trail, 0, .back);
        const sweep: tossed.Arc = .{
            .r = r,
            .from = @max(0, angle - 1 - 3.4 * u),
            .to = angle,
            .wide = 6 + 7 * u,
            .ramp = ramp,
            .seed = t / 5,
        };
        if (spinning) {
            if (level == 3 and t >= rounds_at) flames(c, about, r, u, angle, t, true);
            tossed.swing(c, about, sweep, 0, .back);
        }
        for (blows) |blow| if (palm_parts.since(t, blow.t)) |age|
            kit.burst(c, blow.at, age, blow.t, blow.size, ramp);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age|
            dust_of(c, blow, age, k);
        if (palm_parts.since(t, loose)) |age| {
            if (flying) |f| comet(c, foes[f], age, level, ramp);
            tossed.swing(c, .{ cx, ground - 15 }, .{
                .r = .{ full.far, 10 },
                .from = angle - 4.2,
                .to = angle,
                .wide = 13,
                .ramp = ramp,
            }, 2 * age + 1, .all);
        }
        for (foes, 0..) |foe, k| if (!spinning or k != caught) {
            if (ringed[k] == null or @sin(foe.angle) < 0) foe.show(c, cast, t + 5 * k);
        };
        if (spinning) {
            const away = @sin(angle) < -0.2;
            if (away) own.show(c, cast, t);
            tossed.swing(c, .{ about[0], ground - 8 }, trail, 0, .front);
            // nothing burns before him or the foot
            if (level == 3) tossed.swing(c, about, sweep, 0, .front);
            if (level == 3 and t >= rounds_at) flames(c, about, r, u, angle, t, false);
            whirled(c, cast, pose, angle, .{ at[0] - @cos(angle) * 8, at[1] - 1 }, foot);
            if (level < 3) tossed.swing(c, about, sweep, 0, .front);
            if (!away) own.show(c, cast, t);
        } else if (wheels) {
            const post = poses[heels_at].x + 15;
            tossed.furrows(c, post - 4, post + 5, t - heels_at, 2);
            wheeling(c, cast, pose, post, t, heels_at, &.{}, 1);
        } else if (level == 1 and t >= up_at and t < up_at + rising) {
            const post = poses[heels_at].x + 15;
            tossed.furrows(c, post - 4, post + 5, t - heels_at, 2);
            rise(c, cast, pose, post, t - up_at);
        } else if (acting) {
            falling_foot(c, pose, t, level, false);
            const root = palm_parts.man(c, cast, pose, .{});
            const holds = (t >= 7 and t < 10) or (t >= take_at and t < rounds_at);
            const free = if (is(pose.move, stamp))
                cast.mark("fist", pose)
            else
                palm_parts.polar(root, 0.1, 13);
            const grip: [2]f64 = if (holds) .{ own.x - 8, ground - 8 - own.lift } else free;
            palm_parts.machine(c, root, grip, .{
                .rows = if (holds) palm_parts.fist else palm_parts.palm,
            });
            falling_foot(c, pose, t, level, true);
        } else if (!acting) cyborg_ideas.body(c, cast, pose, null);
        for (foes, 0..) |foe, k| if (ringed[k] != null and @sin(foe.angle) >= 0)
            foe.show(c, cast, t + 5 * k);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age| {
            struck_dust(c, blow, age, k * 5 + 2, level);
        };
    }
}

/// how far from his middle the sole is when the foot is straight ahead of him
fn foot_reach(stage: usize) f64 {
    return 16 + 5 * float(stage) + iron_foot.heights[stage - 1];
}

/// him turning with his catch on one heel: side, front, side, back; the iron foot on the far side
fn whirled(
    c: Canvas,
    cast: cyborg_ideas.Cast,
    pose: cyborg_ideas.Pose,
    a: f64,
    grip: [2]f64,
    how: iron_foot.How,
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
    const far = 10 + 5 * float(how.stage);
    const hip: [2]f64 = .{ turned.x - @cos(a) * 3, ground - 7 };
    const ankle: [2]f64 = .{
        hip[0] - @cos(a) * far,
        hip[1] - 1 - @sin(a) * (4 + float(how.stage)),
    };
    var foot = how;
    foot.thin = @max(0.6, @abs(@cos(a)));
    if (away) palm_parts.machine(c, root, grip, .{}) else iron_foot.draw(c, hip, ankle, foot);
    _ = palm_parts.man(c, cast, turned, .{ .flip = flip });
    if (away) iron_foot.draw(c, hip, ankle, foot) else palm_parts.machine(c, root, grip, .{});
}

/// tongues of flame off the outside of the round
fn flames(c: Canvas, about: [2]f64, r: [2]f64, u: f64, head: f64, t: usize, back: bool) void {
    const grown = std.math.clamp((u - 0.2) * 1.8, 0, 1);
    for (0..18) |k| {
        const a = head - 0.2 - float(k) / 18 * @min(tau - 0.4, 1 + 3.4 * u);
        if ((@sin(a) < 0) != back) continue;
        const p = [2]f64{ about[0] + @cos(a) * r[0], about[1] + @sin(a) * r[1] };
        const long = (5 + 9 * palm_parts.noise(k, t / 3)) * grown;
        const aim = std.math.atan2(@sin(a) * 0.4 - 0.8, @cos(a)) - 0.5;
        palm_parts.blade(c, p, aim, long, 6 * grown, .red);
        palm_parts.blade(c, p, aim, long * 0.75, 4 * grown, .orange);
        palm_parts.blade(c, p, aim, long * 0.45, 2.4 * grown, .sand);
    }
}

/// grass and dust that run to the ring before the foe does
fn drawn_in(c: Canvas, x: f64, t: usize, seed: usize) void {
    for (0..3) |k| {
        const u = @mod(float(t + k * 5 + seed * 3) / 14, 1);
        const y = ground - 2 - float(k) * 6 - 5 * u;
        const long = 5 + 7 * u;
        c.line(x - 8 - 12 * u, y, x - 8 - 12 * u + long, y + 1, &.{.lime});
        c.put(x - 9 - 12 * u, y, .snow);
    }
}

/// the thrown one: strands behind it, at the last level a burning head
fn comet(
    c: Canvas,
    foe: tossed.Foe,
    age: usize,
    level: usize,
    ramp: []const palm_parts.Color,
) void {
    if (age > 14) return;
    const y = ground - 8 - foe.lift;
    for (0..4) |k| {
        const own = 0.7 + 0.4 * palm_parts.noise(k, age);
        const long = @min(20 + 10 * float(level), 8 * float(age + 1)) * own;
        for ([3]f64{ 1, 0.75, 0.45 }, 0..) |part, i| palm_parts.blade(
            c,
            .{ foe.x - 4, y - 6 + float(k) * 4 },
            palm_parts.left,
            long * part,
            (4 + float(level) * 0.7) * part,
            ramp[3 - i],
        );
    }
}

/// the ring his heels grind, the grass blown out of it
fn ruts(c: Canvas, cx: f64, t: usize, u: f64, after: usize) void {
    if (after == 0) palm_parts.blown(c, cx, 20 + 26 * u, 2 + 5 * u, t / 3);
    const keep = 1.8 - float(after) / 24;
    var a: f64 = 0;
    while (a < tau * u) : (a += 0.1) {
        const k: usize = @intFromFloat(a * 10);
        if (palm_parts.noise(k / 5, 2) > @min(0.6, keep)) continue;
        c.put(cx + @cos(a) * 9, ground + 2 + @sin(a) * 3, if (k % 3 == 0) .rust else .wine);
    }
}
