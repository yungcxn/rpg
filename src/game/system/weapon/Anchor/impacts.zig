//! whom the iron strikes and what that does: the hit, the flight, the links that light up

const fixed = @import("engine:fixed.zig");
const foe = @import("../foe.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("../Gun/Zone.zig");
const Tosses = @import("../Tosses.zig");
const Doomed = @import("../Doomed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const entity_mob = @import("../../../entity/mob.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");

/// what one press has met already, each foe and when: the next meets everyone anew
pub const Press = struct {
    met: Mobs.Set = .empty,
    met_at: [entity_mob.max]u32 = @splat(0),
    on_dummy: bool = false,

    pub fn anew(press: *Press) void {
        press.met = .empty;
        press.on_dummy = false;
    }

    fn may_meet(press: *const Press, i: usize, tick: u32, again: ?u32) bool {
        if (!press.met.isSet(i)) return true;
        return tick -| press.met_at[i] >= again orelse return false;
    }
};

/// his own ground round `at`, so far ahead and back, so far to each side
pub const Area = struct {
    at: [2]f32,
    ahead: f32,
    side: f32,
    /// else its corners belong to it
    round: bool = false,

    fn meets(area: Area, place: [2]f32, wider: f32) bool {
        const ahead = @abs(place[0] - area.at[0]);
        const side = @abs(place[1] - area.at[1]);
        const deep = area.ahead + wider;
        const wide = area.side + wider;
        if (!area.round) return ahead <= deep and side <= wide;
        const x = ahead * wide;
        const y = side * deep;
        return x * x + y * y <= deep * deep * wide * wide;
    }

    // the whole px round it, for what has no feet
    fn box(area: Area, frame: Frame) [4]i32 {
        const middle = frame.field(area.at[0], area.at[1]);
        const half = frame.way(area.ahead, area.side);
        const out = fixed.px(fixed.from_floats(.{ @abs(half[0]), @abs(half[1]) }));
        const at = fixed.px(fixed.from_floats(middle));
        return .{ at[0] - out[0], at[1] - out[1], 2 * out[0] + 1, 2 * out[1] + 1 };
    }
};

pub const Blow = struct {
    harm: u16,
    poise: u8 = 2,
    /// null: away from where the blow is
    way: ?[2]f32 = null,
    px: f32,
    up: f32,
    ticks: u16,
    /// ticks a small one reels on where it came down, null: free as it lands
    lies: ?u16 = null,
    turns: @FieldType(Tosses.Fling, "turns") = .plain,
    /// how large it shows
    size: f32 = 1,
    /// ticks until it may meet the same foe again, null: once a press
    again: ?u32 = null,
    /// a small one it fells flies first and breaks after so many ticks
    breaks: ?u16 = null,
    /// a big one is not touched by it
    small_only: bool = false,
};

/// every foe in `area` that `press` has not met yet, and what stands there: how many foes
pub fn strikes(
    anchor: *Anchor,
    context: Context,
    frame: Frame,
    press: *Press,
    area: Area,
    blow: Blow,
) u32 {
    const scene = context.scene;
    var count: u32 = 0;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (blow.small_only and !foe.light(scene.mobs, i)) continue;
        if (!press.may_meet(i, scene.tick, blow.again)) continue;
        const place = frame.own(fixed.px_float(scene.mobs.feet(i)));
        if (!area.meets(place, Zone.stout(scene.mobs, i))) continue;
        hits(anchor, context, press, i, blow, frame.field(area.at[0], area.at[1]));
        count += 1;
    }
    Gun.cuts(scene, area.box(frame), blow.harm, .light, &press.on_dummy);
    return count;
}

/// foe i struck out of `from`
pub fn hits(
    anchor: *Anchor,
    context: Context,
    press: *Press,
    i: usize,
    blow: Blow,
    from: [2]f32,
) void {
    const scene = context.scene;
    // a press is one blow, the whirl one each time it comes round
    if (press.met.count() == 0 or blow.again != null) anchor.lights_up(scene);
    press.met.set(i);
    press.met_at[i] = scene.tick;
    const source = fixed.from_floats(from);
    const ahead = fixed.from_floats(scene.player.dir.ahead());
    const way = if (blow.way) |given|
        fixed.unit_or(fixed.from_floats(given), ahead)
    else
        fixed.unit_or(scene.mobs.feet(i) - source, ahead);
    const at = fixed.px_float(scene.mobs.feet(i));
    const look = fixed.to_float(way);
    anchor.leaves(scene, 0, .{
        .kind = .strike,
        .at = at,
        .up = 9,
        .look = look,
        .size = blow.size,
    });
    anchor.leaves(scene, 0, .{
        .kind = .scrap,
        .at = .{ at[0] + look[0] * 8, at[1] + look[1] * 8 },
        .up = 9,
        .look = look,
        .count = 1 + (scene.player.gain + 1) / 2,
        .power = 2.6,
    });

    const was_open = scene.mobs.open(i);
    if (!foe.light(scene.mobs, i)) anchor.shaken = .{ .mob = @intCast(i), .tick = scene.tick };
    _ = Doomed.throws(&anchor.doomed, &anchor.tosses, context, i, .{
        .harm = blow.harm,
        .poise = blow.poise,
        .from = source,
        .sound = null,
        .breaks = blow.breaks,
    }, .{
        .way = way,
        .px = blow.px,
        .up = blow.up,
        .ticks = blow.ticks,
        .lies = blow.lies,
        .turns = blow.turns,
    });
    // turned by a guard or rolled off it: that has its own sound
    if (scene.mobs.jolted[i] == scene.tick) anchor.din.hits(scene, i, was_open);
}

/// only the iron's own heavy blows hold the world, each its ticks
pub fn stops(scene: Scene, ticks: u8) void {
    scene.juice.hit_stop = @max(scene.juice.hit_stop, ticks);
}

pub fn shakes(scene: Scene, ticks: u8) void {
    scene.juice.shake = @max(scene.juice.shake, ticks);
}
