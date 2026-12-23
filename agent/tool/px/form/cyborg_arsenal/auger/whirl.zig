//! foes as bodies: pushed, whirling, bumping, handing their spin on; a strip says who is hit

const std = @import("std");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const frames = cyborg_ideas.frames;
pub const never = 999;
pub const away = 300;

pub const Body = struct {
    x: f64,
    // on the ground plane, toward the viewer
    y: f64 = 0,
    vx: f64 = 0,
    vy: f64 = 0,
    lift: f64 = 0,
    up: f64 = 0,
    // how it lies in the air, degrees
    tumble: f64 = 0,
    turn: f64 = std.math.pi,
    rate: f64 = 0,
    stacks: u8 = 0,
    stack_age: usize = 0,
    // frames since coils were laid on it
    wound: usize = never,
    struck: usize = never,
    bumped: usize = never,
    // frames it is dizzy after its last turn
    dizzy: usize = 0,
    // px its coils hold it off the ground: a top stands on what is left of its spin
    perch: f64 = 0,
    walks: bool = false,
};

/// foe `who` walks by itself toward `goal`, and again after each blow
pub const Walk = struct { who: usize, from: usize, till: usize, goal: f64, v: f64 = 0.7 };

/// a blow on foe `who` at frame `at`
pub const Blow = struct {
    at: usize,
    who: usize,
    v: [2]f64 = .{ 0, 0 },
    up: f64 = 0,
    stacks: u8 = 0,
};

/// `left`: the coils both go on with, so the one of that colour is the one that is lost
pub const Bump = struct { at: usize, x: f64, y: f64, spent: bool, left: u8 };

pub const Scene = struct {
    foes: []const [2]f64,
    blows: []const Blow,
    walks: []const Walk = &.{},
    // the tip while it bores on, it shoves whom it touches
    shove: *const [frames]?f64 = &@as([frames]?f64, @splat(null)),
    // where he stands, once he is a thing to run into
    him: *const [frames]?f64 = &@as([frames]?f64, @splat(null)),
};

const wide = 19;
// a shell and he
const broad = 25;
const depth = 1.7;
const bounce = 0.86;
// how hard the spin itself parts two shells, a stack
const spin_push = 0.22;
/// a coil is so high
pub const step = 4;
// a stack lasts two seconds
const stack_life = 60;

pub fn Reel(comptime n: usize) type {
    return struct {
        at: [frames][n]Body = undefined,
        bumps: [24]Bump = undefined,
        count: usize = 0,
    };
}

pub fn run(comptime n: usize, scene: Scene) Reel(n) {
    var out: Reel(n) = .{};
    var foes: [n]Body = undefined;
    for (&foes, scene.foes[0..n]) |*foe, at| foe.* = .{ .x = at[0], .y = at[1] };
    for (0..frames) |t| {
        for (&foes) |*foe| {
            foe.struck = @min(never, foe.struck + 1);
            foe.bumped = @min(never, foe.bumped + 1);
            foe.wound = @min(never, foe.wound + 1);
        }
        for (scene.blows) |blow| if (blow.at == t) {
            const foe = &foes[blow.who];
            foe.vx += blow.v[0];
            foe.vy += blow.v[1];
            foe.up += blow.up;
            if (blow.up > 0) foe.lift = @max(foe.lift, 0.1);
            wind(foe, blow.stacks);
            foe.struck = 0;
        };
        for (scene.walks) |walk| {
            const foe = &foes[walk.who];
            const left = walk.goal - foe.x;
            const goes = t >= walk.from and t < walk.till and foe.stacks == 0;
            foe.walks = goes and foe.struck > 4 and @abs(left) > walk.v;
            if (foe.walks) foe.x += std.math.copysign(walk.v, left);
        }
        for (&foes, 0..) |*foe, k| {
            move(foe, k);
            const high = if (foe.lift > 0) 0 else step * float(foe.stacks);
            foe.perch += (high - foe.perch) * 0.34;
        }
        if (scene.shove[t]) |tip| for (&foes) |*foe| {
            if (@abs(foe.y) > 7 or foe.lift > 4 or foe.x + 4 < tip - 12) continue;
            if (foe.x - 6 < tip) foe.x = tip + 6;
        };
        if (scene.him[t]) |x| for (&foes) |*foe| rebound(foe, x);
        for (0..n) |i| for (i + 1..n) |j| {
            if (meet(&foes[i], &foes[j])) |spent| if (out.count < out.bumps.len) {
                out.bumps[out.count] = .{
                    .at = t,
                    .x = (foes[i].x + foes[j].x) / 2,
                    .y = (foes[i].y + foes[j].y) / 2,
                    .spent = spent,
                    .left = foes[i].stacks,
                };
                out.count += 1;
            };
        };
        out.at[t] = foes;
    }
    return out;
}

fn move(foe: *Body, k: usize) void {
    // kept off the stage
    if (foe.x >= away) return;
    if (foe.lift > 0) {
        foe.x += foe.vx;
        foe.y += foe.vy;
        foe.lift += foe.up;
        foe.up -= 0.42;
        foe.tumble += if (foe.vx < 0) @as(f64, -17) else 17;
        if (foe.lift <= 0) {
            foe.lift = 0;
            // it lands, hops once more if it fell far and no spin catches it
            foe.up = if (foe.up < -4 and foe.stacks == 0) 1.5 else 0;
            if (foe.up > 0) foe.lift = 0.1;
            foe.tumble = 0;
            foe.vx *= 0.5;
            foe.dizzy = 12;
            // it comes down on its coils
            foe.wound = 0;
            foe.stack_age = 0;
        }
        return;
    }
    const speed = std.math.hypot(foe.vx, foe.vy * depth);
    if (foe.stacks > 0) {
        // the claws claw it on: it drifts, and its way bends as a top's does
        const wish = 0.95 + 0.2 * float(foe.stacks);
        const keep = if (speed < 0.01) 1 else 1 + (wish / speed - 1) * 0.09;
        const bend: f64 = if (k % 2 == 0) 0.02 else -0.015;
        const vx = foe.vx * keep - foe.vy * bend * depth;
        foe.vy = foe.vy * keep + foe.vx * bend / depth;
        foe.vx = vx;
        foe.rate += (0.62 + 0.2 * float(foe.stacks) - foe.rate) * 0.3;
        foe.stack_age += 1;
        if (foe.stack_age > stack_life) {
            foe.stacks -= 1;
            foe.stack_age = 0;
        }
        foe.dizzy = 26;
    } else {
        const drag: f64 = if (foe.rate > 0.1) 0.93 else 0.8;
        foe.vx *= drag;
        foe.vy *= drag;
        foe.rate *= 0.93;
        // it stops where it looks at him again
        if (foe.rate < 0.2 and foe.rate > 0) {
            const left = @mod(std.math.pi - foe.turn, std.math.tau);
            foe.rate = if (left < 0.25) 0 else @max(0.14, @min(0.2, left * 0.2));
            if (foe.rate == 0) foe.turn = std.math.pi;
        } else if (foe.rate == 0) foe.dizzy -|= 1;
    }
    foe.turn = @mod(foe.turn + foe.rate, std.math.tau);
    // the stage is narrow: the slope of the ground leads them back
    if (foe.stacks > 0) foe.vy -= 0.01 * (foe.y + 8);
    if (foe.stacks > 0 and foe.x < 28) foe.vx += 0.12;
    if (foe.stacks > 0 and foe.x > 150) foe.vx -= 0.12;
    foe.x += foe.vx;
    foe.y = std.math.clamp(foe.y + foe.vy, -22, 5);
}

fn float(v: anytype) f64 {
    return @floatFromInt(v);
}

// he stands firm: a shell that runs into him is thrown back, no coil is spent on him
fn rebound(foe: *Body, x: f64) void {
    if (foe.lift > 0 or foe.x >= away) return;
    const dx = foe.x - x;
    const dy = foe.y * depth;
    const far = std.math.hypot(dx, dy);
    if (far >= broad or far < 0.01) return;
    const nx = dx / far;
    const ny = dy / far;
    foe.x += nx * (broad - far);
    foe.y += ny * (broad - far) / depth;
    const closing = -(foe.vx * nx + foe.vy * depth * ny);
    if (closing > 0) kick(foe, nx * closing * (1 + bounce), ny * closing * (1 + bounce));
}

// two shells touch: they part by the push between them, a whirling one kicks aside as well
fn meet(a: *Body, b: *Body) ?bool {
    if (a.lift > 8 or b.lift > 8) return null;
    const dx = b.x - a.x;
    const dy = (b.y - a.y) * depth;
    const far = std.math.hypot(dx, dy);
    if (far >= wide or far < 0.01) return null;
    const nx = dx / far;
    const ny = dy / far;
    const inside = (wide - far) / 2;
    a.x -= nx * inside;
    b.x += nx * inside;
    a.y -= ny * inside / depth;
    b.y += ny * inside / depth;
    const closing = (a.vx - b.vx) * nx + (a.vy - b.vy) * depth * ny;
    if (closing <= 0) return null;
    const spun = float(@max(a.stacks, b.stacks));
    const push = closing * (1 + bounce) / 2 + spin_push * spun;
    const aside = 0.22 * (a.rate + b.rate) * @min(1, spun);
    kick(a, -nx * push + ny * aside, -ny * push - nx * aside);
    kick(b, nx * push - ny * aside, ny * push + nx * aside);
    if (@max(a.stacks, b.stacks) == 0) return if (closing > 0.6) false else null;
    if (a.bumped < 6 and b.bumped < 6) return null;
    a.bumped = 0;
    b.bumped = 0;
    // one stack is spent on the bump, both go on with what is left
    const left = @max(a.stacks, b.stacks) - 1;
    for ([_]*Body{ a, b }) |foe| {
        foe.stacks = @min(foe.stacks, left);
        wind(foe, left);
    }
    a.rate = @max(a.rate, 0.5);
    b.rate = @max(b.rate, 0.5);
    return true;
}

fn wind(foe: *Body, stacks: u8) void {
    foe.stack_age = 0;
    if (stacks <= foe.stacks) return;
    foe.stacks = stacks;
    foe.wound = 0;
}

fn kick(foe: *Body, x: f64, y: f64) void {
    foe.vx += x;
    foe.vy += y / depth;
}
