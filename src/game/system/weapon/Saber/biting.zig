//! the saber's blade in a body: a cut's bites, who stays on it, how it throws them off

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../../fight/combat.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Shots = @import("../../../entity/Shots.zig");
const Player = @import("../../../Player.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const game_overworld = @import("../../../overworld.zig");
const Scene = @import("../../Scene.zig");
const fight_hit = @import("../../fight/hit.zig");
const Context = @import("../Context.zig");
const Staff = @import("../Staff.zig");
const foe = @import("../foe.zig");
const point = @import("../point.zig");
const Saber = @import("../Saber.zig");
const LiveWire = @import("LiveWire.zig");

/// poise that tears any guard open
pub const breaking = 12;
const side_px = 11;
/// a foe on the blade: px ahead of him, how fast it is drawn there
const nearest_px = 14;
const drawn_step = 2 * fixed.one;
/// px over the ground the blade lies in a small one, in a big one
const small_up = 8;
const big_up = 13;

/// `tip`: px ahead a bite reaches, as far as its light is seen
pub const Blow = struct {
    from: i32 = -2,
    tip: i32,
    side: i32 = side_px,
    harm: fight_form_cyborg_saber.Harm,
    poise: u8 = 3,
    weight: combat.Weight = .light,
};

const Bite = enum { none, small, last };

/// the tick's bite of a cut, if it has one. a blade that is in nobody is not held up: it goes on
/// to its last bite at once
pub fn cuts(saber: *Saber, context: Context, own: []const u16, slot: ?u16, blow: Blow) Bite {
    const player = context.scene.player;
    const end = own.len - 1;
    if (saber.nth > end) return .none;
    const last_at = slot orelse own[end];
    const at = if (saber.nth == end) last_at else own[saber.nth];
    if (player.mode_ticks < at) return .none;
    const free = !anybody(context.scene, blow);
    if (saber.nth < end and !free) {
        _ = bites(saber, context, blow, false);
        // a shorter cut of a move goes over the time of the bites it does not have
        if (saber.nth == end) player.mode_ticks += last_at - own[end];
        return .small;
    }
    player.mode_ticks = last_at;
    saber.nth = @intCast(end);
    _ = bites(saber, context, blow, true);
    return .last;
}

fn anybody(scene: Scene, blow: Blow) bool {
    const box = Staff.ahead_of(scene.player, blow.from, blow.tip, blow.side);
    return in_reach(scene, box, scene.player.dir, .empty) != null;
}

/// the nearest in the box past those in `passed` that no wall, ledge or water keeps from him
pub fn in_reach(
    scene: Scene,
    box: [4]i32,
    dir: SheetStrip.Dir,
    passed: Shots.Struck,
) ?point.Target {
    var out = passed;
    while (point.nearest(scene, box, dir, out)) |target| {
        if (open_way(scene, target)) return target;
        out.set(point.bit(target));
    }
    return null;
}

const way_parts = 16;

// a thing stands on a closed tile of its own
fn open_way(scene: Scene, target: point.Target) bool {
    if (target != .mob) return true;
    const from = scene.player.feet_middle();
    const off = point.ground(scene, target) - from;
    for (1..way_parts) |k| {
        const part: i32 = @intCast(k);
        const along = fixed.scale(off, @divExact(part * fixed.one, way_parts));
        if (point.walled(scene, fixed.px_float(from + along))) return false;
    }
    return true;
}

/// one bite into everybody the blade is in; how many
pub fn bites(saber: *Saber, context: Context, blow: Blow, last: bool) usize {
    const scene = context.scene;
    const player = scene.player;
    const box = Staff.ahead_of(player, blow.from, blow.tip, blow.side);
    var met: Shots.Struck = .empty;
    while (in_reach(scene, box, player.dir, met)) |target| {
        met.set(point.bit(target));
        strikes(saber, context, target, .{
            .harm = if (last) blow.harm.last else blow.harm.small,
            .poise = if (last) blow.poise else 1,
            .weight = if (last) blow.weight else .light,
            .kind = if (last) .last else .bite,
            .tip = blow.tip,
        });
        const i = switch (target) {
            .mob => |i| i,
            .dummy, .object => continue,
        };
        if (!last and foe.light(scene.mobs, i) and scene.mobs.alive(i)) saber.stuck.set(i);
    }
    saber.struck = met;
    if (last) {
        cuts_things(scene, box);
        // held a little longer than the ones before it
        if (blow.weight == .light and met.count() > 0) fight_hit.deepen(scene, .light, last_deeper);
    }
    const count = met.count();
    if (!last and count > 0) saber.wire.bites(saber.fed);
    saber.feeds(scene, count > 0, last);
    saber.fed +|= @intFromBool(count > 0);
    saber.nth +|= 1;
    return count;
}

const last_deeper = 2;

pub const Strike = struct {
    harm: u16,
    poise: u8,
    weight: combat.Weight,
    kind: Saber.Kind,
    tip: i32 = 99,
    from: ?@Vector(2, i32) = null,
};

/// one body struck, its mark where the blade is in it, never past the point
pub fn strikes(saber: *Saber, context: Context, target: point.Target, how: Strike) void {
    const scene = context.scene;
    const player = scene.player;
    const him = player.feet_middle();
    const off = fixed.px_float(point.ground(scene, target) - him);
    const way = player.dir.ahead();
    const across = [2]f32{ way[1], way[0] };
    const along = off[0] * way[0] + off[1] * way[1];
    const beside = off[0] * across[0] + off[1] * across[1];
    const tip: f32 = @floatFromInt(how.tip - 3);
    // one he has gone over, or at his back, is struck where it is
    const before = std.math.clamp(along - 3, @min(tip, 4), tip);
    const deep = if (along < 0) @min(along + 3, 4) else before;
    const aside = std.math.clamp(beside, -6, 6);
    const feet = fixed.px_float(him);
    const ground = feet[1] + way[1] * deep + across[1] * aside;
    const up: f32 = if (point.stops(scene, target)) big_up else small_up;
    const foot = fixed.px_float(point.ground(scene, target));
    // what flew there by itself is in the foe, wherever he looks by then
    const flew = how.kind == .spear;
    const at = [2]f32{
        if (flew) foot[0] else feet[0] + way[0] * deep + across[0] * aside,
        if (flew) foot[1] - up else ground - up - saber.lift,
    };
    saber.leave(scene, .{
        .kind = how.kind,
        .at = at,
        .ground = if (flew) foot[1] else ground,
        .foot = foot,
        .mob = switch (target) {
            .mob => |i| @intCast(i),
            .dummy, .object => null,
        },
        .nth = saber.nth,
        .size = @floatFromInt(how.harm),
    });
    hits(saber, context, target, .{
        .harm = how.harm,
        .poise = how.poise,
        .weight = how.weight,
        .from = how.from orelse him,
    });
}

/// a blow on one body; whom it fells flies apart
pub fn hits(saber: *Saber, context: Context, target: point.Target, blow: point.Blow) void {
    const scene = context.scene;
    point.strike(context, target, blow);
    if (target != .mob or scene.mobs.alive(target.mob)) return;
    saber.wire.soon(scene, .breaks, fixed.px_float(scene.mobs.feet(target.mob)));
}

fn cuts_things(scene: Scene, box: [4]i32) void {
    for (game_overworld.built.obj_pos, 0..) |spot, i| {
        if (scene.progress.gone.isSet(i)) continue;
        if (fixed.overlaps(box, fight_hit.object_box(spot))) _ = fight_hit.hit_object(scene, i);
    }
}

/// those of `stuck` that still are: drawn to the blade they reel before him, alive
pub fn kept(scene: Scene, stuck: Mobs.Set, sits: i32) Mobs.Set {
    var out = stuck;
    const way = scene.player.dir.way();
    var each = stuck.iterator(.{});
    while (each.next()) |i| {
        const off = fixed.px(scene.mobs.feet(i) - scene.player.feet_middle());
        const along = @reduce(.Add, off * way);
        if (i >= scene.mobs.n or along < 0 or along > sits + slips_px) {
            out.unset(i);
            continue;
        }
        const far = std.math.clamp(along, nearest_px, @max(nearest_px, sits));
        const beside = off - way * @as(@Vector(2, i32), @splat(along));
        const to = way * @as(@Vector(2, i32), @splat(far)) +
            @divTrunc(beside * @as(@Vector(2, i32), @splat(7)), @as(@Vector(2, i32), @splat(8)));
        holds_at(scene, i, scene.player.feet_middle() + fixed.from_px(to), drawn_step);
        if (!scene.mobs.reeling(i)) out.unset(i);
    }
    return out;
}

const slips_px = 16;

/// foe.hold takes the point its middle goes to, here its feet
pub fn holds_at(scene: Scene, i: usize, feet: @Vector(2, i32), px: i32) void {
    foe.hold(scene, i, feet + scene.mobs.middle(i) - scene.mobs.feet(i), px);
}

/// down where it is for at least so long, no blow of its own meanwhile
pub fn keeps_down(scene: Scene, i: usize, ticks: u16) void {
    if (!scene.mobs.alive(i)) return;
    foe.wind(scene, i, ticks);
    scene.mobs.pin(i, ticks);
}

/// torn open on its feet, no push left in it: one that would lie on its back (Mobs flip) reels
pub fn stands_open(scene: Scene, i: usize, ticks: u16) void {
    if (scene.mobs.state[i] == .flipped) scene.mobs.state[i] = .stagger;
    keeps_down(scene, i, ticks);
}

/// `from`: px off the ground it is let go at
pub const Throw = struct {
    px: f32,
    from: f32 = 0,
    up: f32,
    ticks: u16,
    harm: u16 = 0,
    behind: bool = false,
    // behind him over his head: up and down past his right side, or it hides him
    over_him: bool = false,
};

/// all it struck last fly off it, a big one slides; none harms him as it comes down
pub fn throws(saber: *Saber, context: Context, how: Throw) void {
    var each = saber.struck.iterator(.{});
    while (each.next()) |i| {
        if (i < context.scene.mobs.n) throw(saber, context, @intCast(i), how);
    }
    saber.stuck = .empty;
}

pub fn throw(saber: *Saber, context: Context, mob: u8, how: Throw) void {
    const scene = context.scene;
    if (!scene.mobs.alive(mob)) return;
    // a big one that stood the blow is not shoved out of its own
    const pierced = scene.player.move == .riposte;
    if (!foe.light(scene.mobs, mob) and !scene.mobs.reeling(mob) and !pierced) return;
    // what goes behind him is for small ones: a big one is never passed
    const ahead_of = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    const behind = (how.behind or how.over_him) and foe.light(scene.mobs, mob);
    var way = if (behind) -ahead_of else ahead_of;
    var px = how.px;
    if (behind and how.over_him and way[0] == 0) {
        const at = fixed.to_float(scene.mobs.feet(mob) - scene.player.feet_middle());
        const aside = @max(0, clear_px - at[0]);
        const far = px + passes_px;
        const off = fixed.from_floats(.{ aside, if (way[1] < 0) -far else far });
        px = fixed.float_of(fixed.len(off));
        way = fixed.unit(off);
    }
    saber.tosses.fling(context, mob, .{
        .way = way,
        .px = px,
        .from = how.from,
        .up = how.up,
        .ticks = how.ticks,
        .lies = lies_ticks,
        .harm = how.harm,
    });
    foe.wind(scene, mob, how.ticks + lies_ticks);
}

/// px to his right one that goes over him comes down at
const clear_px = 18;
/// and px farther behind him than from the side
const passes_px = 8;
/// ticks one that flew lies there, one that only slid has no breath to strike
const lies_ticks = 12;

/// his own way, px ahead of him in this tick
pub fn goes(scene: Scene, px: i32) void {
    if (px == 0) return;
    const way = scene.player.dir.way();
    scene.player.move_by(way * @as(@Vector(2, i32), @splat(px * fixed.one)), scene.solid);
}

/// a step into the blow, never nearer to a body than the blade needs
pub fn steps_in(scene: Scene, px: i32) void {
    const near = ahead(scene, px + nearest_px) orelse px + nearest_px;
    goes(scene, std.math.clamp(near - nearest_px, 0, px));
}

const leans_px = 2;

/// after the one the blade is in, back to where a body sits on it
pub fn leans_after(scene: Scene, sits: i32) void {
    const near = ahead(scene, sits + slips_px) orelse return;
    goes(scene, std.math.clamp(near - sits, 0, leans_px));
}

/// px from his middle to the nearest body's within `far`, null: nobody
pub fn ahead(scene: Scene, far: i32) ?i32 {
    const box = Staff.ahead_of(scene.player, -2, far, side_px);
    return distance(scene, in_reach(scene, box, scene.player.dir, .empty) orelse return null);
}

pub fn ahead_big(scene: Scene, far: i32) ?i32 {
    const box = Staff.ahead_of(scene.player, -2, far, side_px);
    var passed: Shots.Struck = .empty;
    while (in_reach(scene, box, scene.player.dir, passed)) |target| {
        if (point.stops(scene, target)) return distance(scene, target);
        passed.set(point.bit(target));
    }
    return null;
}

pub fn distance(scene: Scene, target: point.Target) i32 {
    const off = fixed.px(point.ground(scene, target) - scene.player.feet_middle());
    return @reduce(.Add, off * scene.player.dir.way());
}

pub fn harm_of(
    saber: *const Saber,
    own: *const fight_form_cyborg_saber.Heavy,
) fight_form_cyborg_saber.Harm {
    return if (saber.notch == bite_ticks.full_notch) own.full else own.tap;
}

/// px ahead the light goes as long as the blade has grown in this move
pub fn reach_of(saber: *const Saber, player: *const Player) i32 {
    return bite_ticks.reach(player.gain, long_of(saber, player));
}

/// px ahead a body sits on it
pub fn sits_of(saber: *const Saber, player: *const Player) i32 {
    return bite_ticks.sits(player.gain, long_of(saber, player));
}

/// how long the blade is in the running move, 1 its length in the light
pub fn long_of(saber: *const Saber, player: *const Player) f32 {
    return bite_ticks.grown(player.gain, pressed_of(player.move), saber.notch);
}

// how long a blade is in a heavy only pressed
fn pressed_of(move: combat.Move) f32 {
    if (move == fight_form_cyborg_saber.cleaves) return 1.25;
    if (move == fight_form_cyborg_saber.splits) return 1.25;
    if (move == fight_form_cyborg_saber.hews) return 1.35;
    if (move == fight_form_cyborg_saber.turns) return 1.35;
    if (move == fight_form_cyborg_saber.rises) return 1.1;
    if (move == fight_form_cyborg_saber.hammers) return 1.1;
    return 1;
}

/// the tick of the running move its blade begins to swing
pub fn swings_from(player: *const Player) u32 {
    return player.spec().windup -| bite_ticks.swings;
}

/// what his feet do to the grass as he leaps, lands, slides
pub fn marks_feet(saber: *Saber, scene: Scene, kind: Saber.Kind) void {
    const feet = fixed.px_float(scene.player.feet_middle());
    saber.leave(scene, .{ .kind = kind, .at = feet, .ground = feet[1] });
}

/// where the point goes into the earth, heard where no body is louder
pub fn marks_soil(saber: *Saber, scene: Scene, tip: i32) void {
    const way = scene.player.dir.ahead();
    const feet = fixed.px_float(scene.player.feet_middle());
    const far: f32 = @floatFromInt(tip);
    const at = [2]f32{ feet[0] + way[0] * far, feet[1] + way[1] * far };
    saber.leave(scene, .{ .kind = .soil, .at = at, .ground = at[1], .size = far });
    const splits = scene.player.move == fight_form_cyborg_saber.splits;
    if (splits or saber.struck.count() == 0) LiveWire.say(scene, "soil", 0);
}
