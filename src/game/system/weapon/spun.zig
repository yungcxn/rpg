//! spin at work, whoever gave it: small foes whirl, drift and bump, big ones stand turned away

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Spin = @import("../../entity/Status/Spin.zig");
const entity_mob = @import("../../entity/mob.zig");
const entity_mob_special = @import("../../entity/mob/special.zig");
const world_grid = @import("../../world/grid.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const foe = @import("foe.zig");
const humming = @import("spun/humming.zig");

// the ground is seen aslant: so much a px down counts against a px across
const depth: @Vector(2, f32) = .{ 1, 1.7 };
const bounce = 0.86;
/// px a tick one whirls along at, and more a stack
const drift = 0.475;
const drift_stack = 0.1;
// the share of the way to that speed it takes a tick, and how its way bends, every other one
const settles = 0.045;
const bends = [2]f32{ 0.01, -0.0075 };
// radians a tick it turns, and more a stack
const turns = 0.31;
const turns_stack = 0.1;
const turn_settles = 0.16;
const slows = 0.965;
/// px a coil is high: it stands on what is left of its spin
const coil_px = 4;
const perch_settles = 0.19;
// what the spin itself adds to a bump: px a tick a stack apart, and a share of the turning aside
const parts = 0.11;
const aside_share = 0.22;
// two that touch again so soon are still in the same bump
const same_bump = 12;
const bump_harm = 4;
const bump_sparks = 8;
/// px about him nobody whirls into
const broad = 15;
const fastest = 3;
const hold_ticks = 3;

/// a foe with no stance of its own that is light: any other one is turned by quarters
pub fn may_whirl(mobs: *const Mobs, i: usize) bool {
    return !foe.slips(mobs, i) and foe.light(mobs, i);
}

/// `stacks` on mob i, whirling off `way` px a tick; `waits` ticks until it is down again;
/// `shoves`: at first it shoves past who stands in its way, else it would be seen to whirl never
const Gift = struct {
    stacks: u8,
    way: @Vector(2, f32) = .{ 0, 0 },
    waits: u16 = 0,
    shoves: bool = false,
};

/// the one call a weapon makes
pub fn give(scene: Scene, i: usize, gift: Gift) void {
    if (!scene.mobs.alive(i)) return;
    const spin = &scene.statuses.spin;
    const small = may_whirl(scene.mobs, i);
    const waits = if (small) gift.waits else 0;
    spin.lay(.mob(i), gift.stacks, waits);
    if (!small) return;
    // none on one that whirls already: it goes the new way with those it has
    if (gift.stacks == 0) spin.hangs(.mob(i), waits);
    if (!spin.on(.mob(i))) return;
    const whirl = &spin.whirls[i + 1];
    whirl.way = gift.way;
    whirl.sent = null;
    whirl.fresh = Spin.fresh_ticks;
    whirl.shoves = gift.shoves;
}

/// once a tick before the mobs move
pub fn step(scene: Scene) void {
    const mobs = scene.mobs;
    const spin = &scene.statuses.spin;
    var whirling: Mobs.Set = .empty;
    var begun: Mobs.Set = .empty;
    var bounced: Mobs.Set = .empty;
    for (0..mobs.n) |i| {
        if (!spin.on(.mob(i))) continue;
        if (!mobs.alive(i)) {
            spin.clear(.mob(i));
        } else if (!may_whirl(mobs, i)) {
            stands_turned(scene, i);
        } else if (spin.waits[i + 1] > 0) {
            hangs(&spin.whirls[i + 1]);
        } else {
            const whirl = &spin.whirls[i + 1];
            // one set whirling by a bump has its push already: the bump is heard
            const begins = whirl.sent == null;
            if (!whirls_on(scene, i)) continue;
            whirling.set(i);
            if (begins) begun.set(i);
            scores(scene, i);
        }
    }
    var each = whirling.iterator(.{});
    while (each.next()) |i| for (0..mobs.n) |j| {
        // a pair of whirling ones meets once
        if (j == i or (whirling.isSet(j) and j < i)) continue;
        if (!mobs.alive(j) or mobs.aloft(j)) continue;
        if (!mobs.alive(i) or spin.waits[j + 1] > 0) continue;
        meet(scene, i, j);
    };
    for (0..mobs.n) |i| {
        const whirl = &spin.whirls[i + 1];
        const moves = whirling.isSet(i) or whirl.bumped == 0;
        if (!moves or !mobs.alive(i) or !may_whirl(mobs, i)) continue;
        const thrown_back = off_him(scene, i);
        if (off_walls(scene, i) or thrown_back) bounced.set(i);
        const most: @Vector(2, f32) = @splat(fastest);
        whirl.way = @max(-most, @min(most, whirl.way));
        const push = fixed.from_floats(whirl.way);
        mobs.aim[i] = push;
        whirl.sent = push;
    }
    humming.step(scene, begun, bounced);
}

// in the air or in a hand: off its coils, whoever has it turns it
fn hangs(whirl: *Spin.Whirl) void {
    whirl.scored = null;
    whirl.perch -= whirl.perch * perch_settles;
}

fn scores(scene: Scene, i: usize) void {
    const spin = &scene.statuses.spin;
    const whirl = &spin.whirls[i + 1];
    if (scene.tick % Spin.groove_every != 0 or spin.stacks[i + 1] == 0) return;
    const at = fixed.px_float(scene.mobs.feet(i));
    if (whirl.scored) |from| {
        spin.grooves[spin.next_groove] = .{
            .tick = scene.tick,
            .from = from,
            .to = at,
            .stacks = spin.stacks[i + 1],
        };
        spin.next_groove = (spin.next_groove + 1) % Spin.grooves_most;
    }
    whirl.scored = at;
}

// turns, drifts and stands on its coils; false: it is in a stance nothing takes it out of
fn whirls_on(scene: Scene, i: usize) bool {
    const mobs = scene.mobs;
    const spin = &scene.statuses.spin;
    const whirl = &spin.whirls[i + 1];
    const him = scene.player.feet_middle();
    const pushed = mobs.aim[i];
    // open or on its back only as long as every foe is, then it reels on
    const lies = mobs.state[i] == .open or mobs.state[i] == .flipped;
    if (lies and mobs.timer[i] <= 1) mobs.state[i] = .stagger;
    if (!lies or mobs.timer[i] <= 1) mobs.grab(i, him, hold_ticks);
    if (!foe.gripped(mobs, i)) {
        spin.clear(.mob(i));
        return false;
    }
    if (whirl.sent) |sent| {
        const kept = fixed.hundredths(sent, entity_mob_special.push_keep);
        const own = @reduce(.And, pushed == kept) or @reduce(.And, pushed == sent);
        if (!own) whirl.way = fixed.to_float(pushed);
    } else whirl.turn = angle(SheetStrip.facing(mobs.face[i]));

    const stacks: f32 = @floatFromInt(spin.stacks[i + 1]);
    whirl.perch += (stacks * coil_px - whirl.perch) * perch_settles;
    if (spin.stacks[i + 1] > 0) {
        const wish = drift + drift_stack * stacks;
        const speed = length(whirl.way);
        if (speed < 0.02) {
            const off = fixed.to_float(mobs.feet(i) - him);
            whirl.way = off * @as(@Vector(2, f32), @splat(wish / @max(1, length(off))));
        } else {
            const share = 1 + (wish / speed - 1) * settles;
            const bend = bends[i % bends.len];
            const way = whirl.way;
            whirl.way = way * @as(@Vector(2, f32), @splat(share)) +
                @Vector(2, f32){ -way[1] * bend * depth[1], way[0] * bend / depth[1] };
        }
        whirl.rate += (turns + turns_stack * stacks - whirl.rate) * turn_settles;
    } else {
        whirl.way *= @splat(slows);
        whirl.rate *= slows;
    }
    whirl.turn += whirl.rate;
    if (whirl.turn > std.math.tau) whirl.turn -= std.math.tau;
    // it stops where it looks at him again
    const over = spin.stacks[i + 1] == 0 and spin.coasts[i + 1] <= 1;
    const side = if (over) SheetStrip.facing(him - mobs.feet(i)) else side_of(whirl.turn);
    mobs.face[i] = side.way() * @as(@Vector(2, i32), @splat(fixed.one));
    return true;
}

const sides = [4]SheetStrip.Dir{ .right, .down, .left, .up };

fn side_of(turn: f32) SheetStrip.Dir {
    const quarter: u32 = @intFromFloat(turn * (4.0 / std.math.tau) + 0.5);
    return sides[quarter % sides.len];
}

fn angle(dir: SheetStrip.Dir) f32 {
    const quarter: f32 = @floatFromInt(std.mem.indexOfScalar(SheetStrip.Dir, &sides, dir).?);
    return quarter * (std.math.tau / 4.0);
}

fn scaled(way: @Vector(2, f32), by: f32) @Vector(2, f32) {
    return way * @as(@Vector(2, f32), @splat(by));
}

fn length(way: @Vector(2, f32)) f32 {
    const flat = way * depth;
    return @sqrt(@reduce(.Add, flat * flat));
}

/// how far apart the middles of two are as they touch
fn wide(mobs: *const Mobs, i: usize, j: usize) f32 {
    return @floatFromInt(@divTrunc(mobs.row(i).body[2] + mobs.row(j).body[2], 2) - 1);
}

// two touch: they part along the line between them, a stack is spent, both go on with the rest
fn meet(scene: Scene, i: usize, j: usize) void {
    const mobs = scene.mobs;
    const spin = &scene.statuses.spin;
    const between = fixed.to_float(mobs.feet(j) - mobs.feet(i)) * depth;
    const far = @sqrt(@reduce(.Add, between * between));
    const near = wide(mobs, i, j);
    if (far >= near or far < 0.01) return;
    const line = between / @as(@Vector(2, f32), @splat(far));
    const a = &spin.whirls[i + 1];
    const b = &spin.whirls[j + 1];
    const moves = may_whirl(mobs, j);
    if (!spin.on(.mob(j))) b.* = .{ .bumped = b.bumped };
    const there: @Vector(2, f32) = if (moves) b.way else .{ 0, 0 };
    const closing = @reduce(.Add, (a.way - there) * depth * line);
    const apart = fixed.from_floats(line / depth * @as(@Vector(2, f32), @splat((near - far) / 2)));
    mobs.move(i, -apart, scene.solid);
    if (moves) mobs.move(j, apart, scene.solid);
    const both = a.fresh > 0 and b.fresh > 0;
    const shoved = a.fresh > 0 and a.shoves or b.fresh > 0 and b.shoves;
    if (closing <= 0 or both or shoved) return;

    const most = @max(spin.stacks[i + 1], spin.stacks[j + 1]);
    const spun: f32 = @floatFromInt(most);
    if (moves) {
        const push = closing * (1 + bounce) / 2 + parts * spun;
        const aside = aside_share * (a.rate + b.rate) * @min(1, spun);
        const kick = scaled(line, push) + scaled(.{ -line[1], line[0] }, aside);
        a.way -= kick / depth;
        b.way += kick / depth;
    } else a.way -= scaled(line, closing * (1 + bounce)) / depth;
    if (most == 0) return;
    if (a.bumped < same_bump and b.bumped < same_bump) return;
    bumped(scene, i, j, most - 1, moves);
}

fn bumped(scene: Scene, i: usize, j: usize, left: u8, moves: bool) void {
    const mobs = scene.mobs;
    const spin = &scene.statuses.spin;
    const at = [2]@Vector(2, i32){ mobs.middle(i), mobs.middle(j) };
    const feet = [2]@Vector(2, i32){ mobs.feet(i), mobs.feet(j) };
    const both = scaled(fixed.px_float(feet[0]) + fixed.px_float(feet[1]), 0.5);
    spin.bumps[spin.next_bump] = .{ .live = true, .tick = scene.tick, .at = both, .left = left };
    spin.next_bump = (spin.next_bump + 1) % Spin.bumps_most;
    if (moves) mobs.grab(j, scene.player.feet_middle(), hold_ticks);
    for ([_]usize{ i, j }) |k| {
        const small = k == i or moves;
        spin.lay(.mob(k), left, 0);
        if (small) {
            spin.cut(.mob(k), left);
            spin.whirls[k + 1].rate = @max(spin.whirls[k + 1].rate, turns);
        }
        spin.whirls[k + 1].bumped = 0;
    }
    knocks_at(scene, i, at[1], 0);
    knocks_at(scene, j, at[0], bump_sparks);
}

// it takes its poise as a light blow does, but no bump lays a foe open
fn knocks_at(scene: Scene, i: usize, from: @Vector(2, i32), sparks: usize) void {
    fight_hit.mob_bump(scene, i, bump_harm, from, sparks);
    const mobs = scene.mobs;
    if (!mobs.alive(i) or mobs.poise[i] <= 1) return;
    mobs.poise[i] -= 1;
    mobs.poise_rest[i] = mobs.row(i).rest;
}

// he stands firm: one that runs into him is thrown back, no stack is spent on him
fn off_him(scene: Scene, i: usize) bool {
    const player = scene.player;
    if (player.mode == .roll or player.niche.gone or player.invulnerable()) return false;
    const whirl = &scene.statuses.spin.whirls[i + 1];
    const off = fixed.to_float(scene.mobs.feet(i) - player.feet_middle()) * depth;
    const far = @sqrt(@reduce(.Add, off * off));
    const half: f32 = @floatFromInt(@divTrunc(scene.mobs.row(i).body[2], 2));
    if (far >= half + broad or far < 0.01) return false;
    const line = off / @as(@Vector(2, f32), @splat(far));
    const closing = -@reduce(.Add, whirl.way * depth * line);
    if (closing > 0) whirl.way += scaled(line, closing * (1 + bounce)) / depth;
    return closing > 0;
}

fn off_walls(scene: Scene, i: usize) bool {
    const way = &scene.statuses.spin.whirls[i + 1].way;
    const base = scene.mobs.base_of(i);
    var bounced = false;
    inline for (0..2) |axis| {
        var next = base;
        next[axis] += if (way[axis] < 0) -2 else 2;
        if (world_grid.Tiles.first_solid_in(scene.solid, next) != null) {
            way[axis] *= -bounce;
            bounced = true;
        }
    }
    return bounced;
}

const mid_blow: std.EnumSet(entity_mob.State) = .initMany(&.{ .windup, .lunge, .again, .gap });
const about: std.EnumSet(entity_mob.State) = .initMany(&.{
    .patrol, .alert, .chase, .recover, .stagger, .open,
});

// a quarter a stack, one after the other; as they go it turns back to him
fn stands_turned(scene: Scene, i: usize) void {
    if (scene.statuses.is_stiff(.mob(i))) return;
    const mobs = scene.mobs;
    const spin = &scene.statuses.spin;
    const quarters = &spin.quarters[i + 1];
    const wanted = @min(spin.stacks[i + 1], Spin.quarters_most);
    if (quarters.* != wanted and spin.quartered[i + 1] >= Spin.quarter_ticks) {
        quarters.* = if (quarters.* < wanted) quarters.* + 1 else quarters.* - 1;
        spin.quartered[i + 1] = 0;
        // a blow under way goes where it looks now
        const to = looks(mobs, i, quarters.*, scene.player.feet_middle());
        if (mid_blow.contains(mobs.state[i])) mobs.aim[i] = to;
        faces(mobs, i, to);
        return;
    }
    if (quarters.* == 0) return;
    if (!about.contains(mobs.state[i])) return;
    faces(mobs, i, looks(mobs, i, quarters.*, scene.player.feet_middle()));
}

fn faces(mobs: *Mobs, i: usize, to: @Vector(2, i32)) void {
    if (mobs.state[i] == .own) return;
    mobs.face[i] = to;
    if (mobs.blasters.has(i)) mobs.blasters.face_toward(i, to);
}

fn looks(mobs: *const Mobs, i: usize, quarters: u8, at: @Vector(2, i32)) @Vector(2, i32) {
    return Spin.turned(fixed.unit_or(at - mobs.middle(i), .{ fixed.one, 0 }), quarters);
}

test {
    _ = @import("test_spun.zig");
}
