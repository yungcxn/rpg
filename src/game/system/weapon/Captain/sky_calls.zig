//! the balls of the sky he calls: where each falls, whom it strikes, what it leaves

const fixed = @import("engine:fixed.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const fight_form_pirate_captain = @import("../../../fight/form/pirate/captain.zig");
const flare = @import("../../../art/form/pirate/captain/flare.zig");
const coals = @import("../../../art/form/pirate/captain/coals.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("../Gun/Zone.zig");
const Captain = @import("../Captain.zig");
const CaptainDin = @import("Din.zig");
const Falls = @import("Falls.zig");
const arm_calls = @import("arm_calls.zig");
const foe_strikes = @import("foe_strikes.zig");

const harm = fight_form_pirate_captain.harm;
const levels = fight_form_pirate_captain.levels;

/// px ahead his pole points at
const points_at = 46;
/// a ball meets who will stand so near to where he points
const leads_px = 18;
/// ticks of the leading: how long a foe's last steps are looked at, how long the ball takes
pub const watched = 8;
const flies = 18;
/// a ball's round on the ground by level
const wide = [levels]f32{ 16, 20, 24 };
const deep = 12;
/// the spyglass's is larger
const glass_share = 1.25;
/// the third butt's ball falls so long after its foot, into arms or on the grass so far ahead
const comet_waits = 26;
const comet_px = 78;

/// the stab's: one where he points, or where one walks near it, and the small ones after it
pub fn stabs(captain: *Captain, scene: Scene) void {
    const gain = scene.player.gain;
    const nearest = arm_calls.far(scene, 42 + 3 * @as(f32, @floatFromInt(gain + 1)));
    const spot = led(captain, scene, nearest);
    falls(captain, scene, .stab, 0, 2, spot, 9);
    const small = [2]struct { px: f32, across: f32 }{
        .{ .px = 24, .across = 6 },
        .{ .px = 46, .across = -6 },
    };
    var waits: u32 = 12;
    for (small[0..gain], 1..) |one, nth| {
        const at = arm_calls.ahead(scene, points_at + one.px, one.across - 1);
        falls(captain, scene, .small, @intCast(nth), waits, at, 9);
        waits += 10;
    }
}

// where he points, or where the foe nearest to it will stand as the ball is down
fn led(captain: *const Captain, scene: Scene, nearest: f32) [2]f32 {
    const mobs = scene.mobs;
    const him = fixed.px_float(scene.player.feet_middle());
    const look = scene.player.dir.ahead();
    const points = arm_calls.far(scene, points_at);
    var best: f32 = leads_px;
    var goes: f32 = points;
    for (0..mobs.n) |i| {
        if (!mobs.alive(i) or mobs.asleep(i) or mobs.aloft(i)) continue;
        const at = fixed.px_float(mobs.feet(i));
        const steps = fixed.to_float(mobs.pos[i] - captain.watched_at[i]);
        const share: f32 = @as(f32, flies) / watched;
        const then = Zone.along(look, .{
            at[0] + steps[0] * share - him[0],
            at[1] + steps[1] * share - him[1],
        });
        if (@abs(then[0] - points) >= best or @abs(then[1]) >= 14) continue;
        best = @abs(then[0] - points);
        goes = then[0];
    }
    const px = @max(goes, nearest);
    return .{ him[0] + look[0] * px, him[1] + look[1] * px - 1 };
}

pub fn on_spot(captain: *Captain, scene: Scene, spot: [2]f32) void {
    falls(captain, scene, .glass, 0, 0, spot, 10);
}

pub fn comet(captain: *Captain, scene: Scene) void {
    falls(captain, scene, .comet, 0, comet_waits, arm_calls.ahead(scene, comet_px, 0), 9);
}

fn falls(
    captain: *Captain,
    scene: Scene,
    kind: Falls.Kind,
    nth: u8,
    waits: u32,
    at: [2]f32,
    frames: u8,
) void {
    const one = captain.falls.room() orelse return;
    one.* = .{
        .live = true,
        .kind = kind,
        .nth = nth,
        .level = scene.player.gain + 1,
        .tick = scene.tick + waits,
        .frames = frames,
        .at = at,
        .left = captain.to_left,
    };
}

pub fn step(captain: *Captain, context: Context) void {
    const tick = context.scene.tick;
    for (&captain.falls.list) |*one| {
        if (!one.live) continue;
        if (one.kind == .comet and tick == one.tick) into_arms(captain, one);
        if (tick == one.tick) CaptainDin.falls(context.scene, one);
        if (tick < one.lands_at()) continue;
        one.live = false;
        lands(captain, context, one);
    }
}

// between those the arms hold up; nobody there: where it was called to
fn into_arms(captain: *const Captain, one: *Falls.Fall) void {
    var sum: [2]f32 = .{ 0, 0 };
    var count: f32 = 0;
    for (&captain.arms.list) |*arm| {
        if (!arm.live or arm.deed != .holds_up or arm.by != .butt or arm.closed == null) continue;
        sum[0] += arm.hangs[0];
        sum[1] += arm.hangs[1];
        count += 1;
    }
    if (count > 0) one.at = .{ sum[0] / count, sum[1] / count };
}

fn lands(captain: *Captain, context: Context, one: *const Falls.Fall) void {
    const scene = context.scene;
    const gain = one.level - 1;
    const at = one.at;
    const share: f32 = switch (one.kind) {
        .stab, .comet => 1,
        .small => 0.5,
        .glass => glass_share,
    };
    const strong = 0.85 + 0.15 * @as(f32, @floatFromInt(one.level));
    const blow: foe_strikes.Blow = switch (one.kind) {
        .stab, .glass => .{
            .harm = (if (one.kind == .stab) harm.ball else harm.glass_ball)[gain],
            .px = 32 * strong,
            .big_px = 8.5,
            .up = 16 * strong * strong,
            .ticks = 37,
            .lies = 23,
        },
        .small => .{
            .harm = harm.small_ball(gain),
            .poise = 1,
            .px = 7.6,
            .big_px = 2,
            .up = 3.9,
            .ticks = 17,
            .lies = 15,
        },
        .comet => .{
            .harm = harm.beaten[gain],
            .poise = 3,
            .px = 20,
            .big_px = 8.5,
            .up = 7,
            .ticks = 23,
            .lies = 17,
        },
    };
    var met: Mobs.Set = .empty;
    if (one.kind == .comet) {
        var held: Mobs.Set = .empty;
        arm_calls.gives_up(captain, scene, .butt, &held);
        met = held;
        if (held.count() > 0) captain.din.slams(scene, .butt, one.level, at[0]);
        var each = held.iterator(.{});
        while (each.next()) |i| foe_strikes.hits(captain, context, i, at, blow);
    }
    var struck: Gun.Struck = .{};
    const zone: Zone = .round(.{ 0, 0 }, wide[gain] * share, deep * share);
    _ = foe_strikes.strikes(captain, context, at, zone, &met, &struck, blow);
    captain.strikes_power(scene, .ball);
    const sinks = captain.sinks(scene, at, switch (one.kind) {
        .stab, .small => .{ .size = 0.5, .heard = 0 },
        .glass, .comet => .{ .heard = one.level },
    });
    if (!sinks) leaves(captain, scene, one);
    switch (one.kind) {
        .stab, .small => {},
        .glass, .comet => foe_strikes.stops(scene, 4),
    }
    if (!sinks) CaptainDin.lands(scene, one);
}

fn leaves(captain: *Captain, scene: Scene, one: *const Falls.Fall) void {
    const gain = one.level - 1;
    const at = one.at;
    const level: f32 = @floatFromInt(one.level);
    const crowns = [levels]f32{ 0.8, 1.05, 1.35 };
    const flares = [levels]f32{ 0.6, 0.85, 1.25 };
    const hot = one.level > 1;
    // 1.25 to the power 1.6 and .5
    const glass_flare = 1.43;
    const glass_crown = 1.118;
    const size: f32, const broad: f32, const black: f32 = switch (one.kind) {
        .stab => .{ @floatCast(flare.of_ball[gain]), 0.9, 7 + 2 * level },
        .small => .{ 0.55, 0.9, 5 },
        .glass => .{ flares[gain] * glass_flare, 0.9, 7 + 2 * level },
        .comet => .{ 1.35, 0.8, 11 },
    };
    captain.leaves(scene, 0, .{
        .kind = .flare,
        .power = .ball,
        .at = at,
        .up = 3,
        .size = size,
        .wide = broad,
        .high = switch (one.kind) {
            .stab, .glass => 14 + 10 * level,
            .small, .comet => 0,
        },
    });
    captain.leaves(scene, 0, .{ .kind = .scorch, .at = at, .size = black });
    switch (one.kind) {
        .small => captain.leaves(scene, 0, .{ .kind = .thud, .at = at, .count = 6 }),
        .stab, .glass => {
            const crown = crowns[gain] * if (one.kind == .glass) @as(f32, glass_crown) else 1.025;
            captain.leaves(scene, 0, .{ .kind = .crown, .at = at, .size = crown, .hot = hot });
            if (hot) captain.leaves_bed(scene, coals.of_ball(.{ at[0], at[1] }));
        },
        .comet => {
            captain.leaves(scene, 0, .{ .kind = .crown, .at = at, .size = 1.1, .hot = true });
            captain.leaves(scene, 0, .{
                .kind = .splash,
                .at = .{ at[0], at[1] + 3 },
                .size = 0.9,
                .wide = 1.8,
                .count = 7,
            });
        },
    }
}
