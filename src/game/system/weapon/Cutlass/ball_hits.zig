//! what a cut or a ball does to whom it meets: the push, the part of the x, the x torn open

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const Rng = @import("engine:Rng.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const firearm = @import("../../../art/form/pirate/pistol/firearm.zig");
const mark = @import("../../../art/form/pirate/pistol/mark.zig");
const quarters = @import("../../../art/form/pirate/pistol/quarters.zig");
const Status = @import("../../../entity/Status.zig");
const Dummy = @import("../../../entity/Dummy.zig");
const game_overworld = @import("../../../overworld.zig");
const world_grid = @import("../../../world/grid.zig");
const fight_hit = @import("../../fight/hit.zig");
const system_fx_particle = @import("../../fx/particle.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const foe = @import("../foe.zig");
const Doomed = @import("../Doomed.zig");
const Zone = @import("../Gun/Zone.zig");
const Cutlass = @import("../Cutlass.zig");
const BladeInHands = @import("BladeInHands.zig");
const Flip = @import("Flip.zig");

const whole_x = Status.rules.get(.x_mark).max;

/// he strikes on this side of him, `ahead` one long
pub const Aim = struct {
    feet: [2]f32,
    ahead: [2]f32,

    pub fn of(scene: Scene) Aim {
        const player = scene.player;
        return .{ .feet = fixed.px_float(player.feet_middle()), .ahead = player.dir.ahead() };
    }

    /// px ahead of him and across
    pub fn own(aim: Aim, at: [2]f32) [2]f32 {
        return Zone.along(aim.ahead, .{ at[0] - aim.feet[0], at[1] - aim.feet[1] });
    }

    pub fn field(aim: Aim, far: f32) [2]f32 {
        return .{ aim.feet[0] + aim.ahead[0] * far, aim.feet[1] + aim.ahead[1] * far };
    }
};

// who stands nearer is under his feet
const least_px = 4;

pub const Lined = struct {
    foes: [3]u8 = @splat(0),
    count: u8 = 0,

    pub fn all(self: *const Lined) []const u8 {
        return self.foes[0..self.count];
    }
};

/// the first `most` ahead within `side` px of his line, nearest first; nobody if the first is
/// farther than `reach` or a wall is between; the ball that goes on ends at the next wall
pub fn lined(scene: Scene, aim: Aim, most: usize, side: f32, reach: f32) Lined {
    const mobs = scene.mobs;
    var out: Lined = .{};
    var far: [3]f32 = undefined;
    var nearest: f32 = std.math.inf(f32);
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.aloft(i) or mobs.asleep(i)) continue;
        const wider = Zone.stout(mobs, i);
        const at = aim.own(fixed.px_float(mobs.feet(i)));
        if (at[0] <= least_px - wider or @abs(at[1]) > side + wider) continue;
        nearest = @min(nearest, at[0] - wider);
        var place: usize = out.count;
        while (place > 0 and far[place - 1] > at[0]) place -= 1;
        if (place >= most) continue;
        out.count = @intCast(@min(most, out.count + 1));
        var last: usize = out.count - 1;
        while (last > place) : (last -= 1) {
            out.foes[last] = out.foes[last - 1];
            far[last] = far[last - 1];
        }
        out.foes[place] = @intCast(i);
        far[place] = at[0];
    }
    if (nearest > reach) return .{};
    var from = aim.feet;
    for (out.all(), 0..) |i, nth| {
        const to = fixed.px_float(mobs.feet(i));
        if (wall_between(scene, from, to) != null) {
            out.count = @intCast(nth);
            break;
        }
        from = to;
    }
    return out;
}

/// where a ball from one spot on the field to another ends at a wall or a rock, null: it gets
/// there, through a pot too
pub fn wall_between(scene: Scene, from: [2]f32, to: [2]f32) ?[2]f32 {
    const each = 4;
    const off = [2]f32{ to[0] - from[0], to[1] - from[1] };
    const long = @max(@abs(off[0]), @abs(off[1]));
    const steps: u32 = @intFromFloat(@ceil(long / each));
    for (1..steps + 1) |nth| {
        const share = @as(f32, @floatFromInt(nth)) / @as(f32, @floatFromInt(steps));
        const at = [2]f32{ from[0] + off[0] * share, from[1] + off[1] * share };
        const x: i32 = @intFromFloat(at[0]);
        const y: i32 = @intFromFloat(at[1]);
        const box = [4]i32{ x - 2, y - 2, 4, 3 };
        const walled = world_grid.Tiles.first_solid_in(scene.solid, box) != null;
        if (walled and !fight_hit.gives_way(scene, box)) return at;
    }
    return null;
}

/// the middle of foe i, as high as it is thrown
pub fn spot_of(state: *const Cutlass, scene: Scene, i: usize) Flip.Spot {
    const at = fixed.px_float(scene.mobs.feet(i));
    const middle = at[1] - fixed.px_float(scene.mobs.middle(i))[1];
    return .{ .at = at, .up = middle + state.tosses.height(i, scene.tick) };
}

pub const Shot = struct {
    to: Flip.Spot,
    /// strip frames to its end
    takes: u8 = 3,
    /// how large it barks
    size: f32 = 1,
    half: ?f32 = null,
    /// the barrel is turned to it, else it is as the body holds it
    aims: bool = false,
};

// px over the ground a pistol is held
const carried_px = 14;

// the ground a ball flies over, px
fn way_of(from: @Vector(2, f32), to: @Vector(2, f32)) [4]i32 {
    const wide: @Vector(2, i32) = @splat(3);
    const near: @Vector(2, i32) = @intFromFloat(@min(from, to));
    const far: @Vector(2, i32) = @intFromFloat(@max(from, to));
    const corner = near - wide;
    const size = far - near + wide + wide;
    return .{ corner[0], corner[1], size[0], size[1] };
}

/// the pistol in that hand goes off
pub fn fires(state: *Cutlass, scene: Scene, hand: u1, shot: Shot) void {
    const tick = scene.tick;
    state.fired_at[hand] = tick;
    const from: [2]f32 = fixed.px_float(scene.player.feet_middle());
    fight_hit.hit_objects(scene, way_of(from, shot.to.at), .flown);
    if (shot.aims) state.aims[hand] = aimed(state, scene, hand, shot.to);
    // turned to its foe it does not kick
    const hands = (if (shot.aims)
        BladeInHands.of(scene.player, state, tick)
    else
        BladeInHands.before(scene.player, state, tick)) orelse return;
    const gun = hands.pistols[hand];
    var mouth = Cutlass.spot(&hands, if (gun) |held| firearm.mouth(held) else hands.hands[hand]);
    // up and down the field the ground under it is not his own line
    if (scene.player.dir == .up or scene.player.dir == .down) {
        mouth.at[1] += carried_px - mouth.up;
        mouth.up = carried_px;
    }
    state.leaves(scene, 0, .{
        .what = .{ .bark = .{
            .degrees = if (gun) |held| @floatCast(held.degrees) else 0,
            .size = shot.size,
            .left = hands.left,
        } },
        .at = mouth.at,
        .up = mouth.up,
    });
    state.leaves(scene, 0, .{
        .what = .{ .bolt = .{
            .to = shot.to.at,
            .to_up = shot.to.up,
            .takes = shot.takes,
            .size = shot.size,
            .half = shot.half,
        } },
        .at = mouth.at,
        .up = mouth.up,
    });
    fight_hit.jar(scene, .flown);
}

// degrees on the screen from that hand to the spot
fn aimed(state: *const Cutlass, scene: Scene, hand: u1, to: Flip.Spot) f32 {
    const hands = BladeInHands.of(scene.player, state, scene.tick) orelse return 0;
    const from = hands.hands[hand];
    const down = to.at[1] + BladeInHands.soles_px - to.up - from[1];
    return @floatCast(std.math.radiansToDegrees(trig.atan2(down, to.at[0] - from[0])));
}

pub const Push = struct {
    way: [2]f32,
    /// px a small one goes, a big one .28 of it
    px: f32,
    up: f32 = 0,
    /// ticks until it stands down again, ticks it reels on then
    ticks: u16 = 12,
    lies: u16,
};

/// true: it went in and it lives
pub fn strikes(
    state: *Cutlass,
    context: Context,
    i: usize,
    harm: u16,
    poise: u8,
    push: Push,
) bool {
    const scene = context.scene;
    scene.player.landed = true;
    const from = scene.player.feet_middle();
    if (!fight_hit.goes_in(scene, i, .flown, harm, poise, from, null)) return false;
    if (!scene.mobs.alive(i)) return false;
    pushes(state, context, i, push);
    return true;
}

fn pushes(state: *Cutlass, context: Context, i: usize, push: Push) void {
    const mobs = context.scene.mobs;
    const small = foe.light(mobs, i);
    // a big one is only slid, a quarter of its px (Tosses.fling)
    const big_share = 0.28 * 4;
    state.tosses.fling(context, @intCast(i), .{
        .way = fixed.unit(fixed.from_floats(push.way)),
        .px = if (small) push.px else push.px * big_share,
        .from = state.tosses.height(i, context.scene.tick),
        .up = push.up,
        .ticks = push.ticks,
        .lies = push.lies,
    });
}

/// a cut or a ball of a light went in: a part more; on the whole x none, it only beats
pub fn takes_part(state: *Cutlass, scene: Scene, i: usize) void {
    const parts = scene.statuses.stacks(.mob(i), .x_mark);
    const brand = &state.brands.of[i];
    if (parts == 0) brand.* = .{};
    _ = scene.statuses.inflict(i, .x_mark, whole_x, 1);
    if (parts >= whole_x) {
        brand.beaten_at = scene.tick;
        return;
    }
    brand.struck_at = scene.tick;
    const at = spot_of(state, scene, i);
    state.din.part_falls(scene, parts + 1 == whole_x, at.at);
    state.leaves(scene, 2 * mark.bites_after, .{
        .what = .{ .part = @intCast(parts + 1) },
        .at = at.at,
        .up = at.up,
    });
}

pub fn wears_x(scene: Scene, i: usize) bool {
    return scene.statuses.stacks(.mob(i), .x_mark) >= whole_x;
}

/// how a foe that falls to a ball of the volley goes
pub const Falls = struct { harm: u16, poise: u8, coins: u8, sinks: bool = false };

/// ticks a small one flies whole before it breaks, at the first level
const breaks_after = 20;
const thrown: Push = .{ .way = .{ 0, 0 }, .px = 22, .up = 12, .ticks = 26, .lies = 12 };

/// a ball of the volley goes into foe i; false: it is felled
pub fn shot_into(state: *Cutlass, context: Context, i: usize, how: Falls, push: Push) bool {
    const scene = context.scene;
    const mobs = scene.mobs;
    const at = spot_of(state, scene, i);
    const big = !foe.light(mobs, i);
    const kind = mobs.kind[i];
    const dir = SheetStrip.facing(mobs.face[i]);
    const lifted = state.tosses.height(i, scene.tick);
    state.leaves(scene, 0, .{
        .what = .{ .bite = .{ .marked = true } },
        .at = at.at,
        .up = at.up,
    });
    const flies = scene.player.gain == 0 and !big and mobs.shield[i].hot();
    if (flies) if (Doomed.room(&state.doomed, @intCast(i))) |doom| {
        var far = thrown;
        far.way = push.way;
        if (!strikes(state, context, i, 0, how.poise, far)) return true;
        doom.* = .{
            .live = true,
            .mob = @intCast(i),
            .due = scene.tick + breaks_after,
            .harm = how.harm,
        };
        state.din.later(scene, .breaks, breaks_after, at.at);
        opens(state, scene, i, at, big, how.coins);
        return false;
    };
    if (strikes(state, context, i, how.harm, how.poise, push) or mobs.alive(i)) return true;
    opens(state, scene, i, at, big, how.coins);
    // a big one falls as it always does
    if (scene.player.gain == 0 or big) return false;
    const drops = fight_hit.bled(scene, i);
    system_fx_particle.burst_off(scene.parts, drops, mobs.middle(i), mobs.foot_y(i), 7, 1.1);
    mobs.loses_body(i);
    state.leaves(scene, 0, .{
        .what = .{ .broken = .{ .mob = kind, .dir = dir, .sinks = how.sinks } },
        .at = at.at,
        .up = lifted,
    });
    state.din.breaks(scene, how.sinks, at.at);
    if (!how.sinks) return false;
    const digs = 2 * quarters.sinks_after;
    state.leaves(scene, digs, .{ .what = .grave, .at = at.at });
    state.rim = .{ .at = at.at, .way = push.way, .due = scene.tick + digs + Rim.after };
    return false;
}

/// the edge of a grave as it opens: who stands on it is shoved off
pub const Rim = struct {
    at: [2]f32,
    /// the way of the ball that dug it
    way: [2]f32,
    due: u32,

    const after = 4;
    const half = [2]f32{ 26, 16 };
    const shove: Push = .{ .way = .{ 0, 0 }, .px = 23, .up = 3, .ticks = 15, .lies = 33 };
};

pub fn shoves(state: *Cutlass, context: Context) void {
    const scene = context.scene;
    const rim = state.rim orelse return;
    if (scene.tick < rim.due) return;
    state.rim = null;
    var push = Rim.shove;
    push.way = rim.way;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !foe.light(scene.mobs, i) or is_doomed(state, i)) continue;
        const at = fixed.px_float(scene.mobs.feet(i));
        if (@abs(at[0] - rim.at[0]) >= Rim.half[0]) continue;
        if (@abs(at[1] - rim.at[1]) < Rim.half[1]) pushes(state, context, i, push);
    }
}

/// the banger's plates fly off it, `way` the ball's
pub fn sheds(state: *Cutlass, scene: Scene, i: usize, at: Flip.Spot, way: [2]f32, count: u2) void {
    if (scene.mobs.kind[i] != .banger) return;
    state.leaves(scene, 0, .{
        .what = .{ .plates = count },
        .at = at.at,
        .up = at.up,
        .look = SheetStrip.facing(way),
    });
}

/// the x tears open and pays
pub fn opens(
    state: *Cutlass,
    scene: Scene,
    i: usize,
    at: Flip.Spot,
    big: bool,
    coins: u8,
) void {
    state.leaves(scene, 0, .{ .what = .{ .split = .{ .big = big } }, .at = at.at, .up = at.up });
    state.leaves(scene, 0, .{ .what = .{ .pay = coins }, .at = at.at, .up = at.up });
    scene.statuses.drop(.mob(i), .x_mark);
    state.brands.of[i] = .{};
}

/// the one the volley threw is dead already, it only flies yet
pub fn is_doomed(state: *const Cutlass, i: usize) bool {
    for (&state.doomed) |*one| if (one.live and one.mob == i) return true;
    return false;
}

/// what of the lead goes past him into the turf
pub fn rips(state: *Cutlass, scene: Scene, at: [2]f32, nth: u32) void {
    const off: f32 = @floatFromInt(Rng.hash(scene.tick, nth) % 19);
    state.leaves(scene, 0, .{
        .what = .{ .scar = .stray },
        .at = .{ at[0] + off - 9, at[1] + 3 },
    });
}

/// the dummy ahead of him in this lane, once a press
pub fn strikes_dummy(scene: Scene, aim: Aim, zone: Zone, harm: u16) bool {
    const dummy = game_overworld.built.dummy;
    if (!fixed.overlaps(zone.box(aim.feet), Dummy.body(dummy))) return false;
    const to = fixed.px_float(Dummy.feet(dummy));
    if (wall_between(scene, aim.feet, to) != null) {
        // it stands on its own solid ground: a wall before that is one
        const short = Zone.along(aim.ahead, .{ to[0] - aim.feet[0], to[1] - aim.feet[1] })[0];
        const near = aim.field(short - dummy_stands);
        if (wall_between(scene, aim.feet, near) != null) return false;
    }
    const side: i8 = if (to[0] < aim.feet[0]) -1 else 1;
    fight_hit.hit_dummy(scene, side, harm, .flown);
    scene.player.landed = true;
    return true;
}
const dummy_stands = 14;

/// the world holds for so many ticks at least
pub fn stops(scene: Scene, ticks: u8) void {
    scene.juice.hit_stop = @max(scene.juice.hit_stop, ticks);
}

comptime {
    std.debug.assert(whole_x == 2);
}
