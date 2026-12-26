//! the anchor's blows, each on its ticks: whom the crown, the flukes and the spring meet

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const fight_hit = @import("../../fight/hit.zig");
const foe = @import("../foe.zig");
const Context = @import("../Context.zig");
const Scene = @import("../../Scene.zig");
const Gun = @import("../Gun.zig");
const Zone = @import("../Gun/Zone.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");
const impacts = @import("impacts.zig");
const swim = @import("swim.zig");
const leads = @import("leads.zig");
const showing = @import("showing.zig");
const Breaks = @import("Breaks.zig");

const Swing = fight_form_pirate_anchor.Swing;
const Haul = fight_form_pirate_anchor.Haul;
const Over = fight_form_pirate_anchor.Over;
const End = fight_form_pirate_anchor.End;
const Home = fight_form_pirate_anchor.Home;
const Sink = fight_form_pirate_anchor.Sink;
const Spring = fight_form_pirate_anchor.Spring;
const harm = fight_form_pirate_anchor.harm;

// 11 px up and down the screen
const side_px = 20;
const hooks_side = 22;
const close_px = 8;
// from the crown to the tip of a fluke
const fluke_px = 14;
// who stands so far before the crown has it over his feet
const under_px = 8;
const broken_ticks = 180;

pub fn strikes(anchor: *Anchor, context: Context, frame: Frame) void {
    const scene = context.scene;
    const player = scene.player;
    switch (anchor.phase) {
        .home => return lands_home(anchor, context, frame),
        .spring => return if (anchor.age == Spring.at) goes_off(anchor, context, frame),
        .stands => {
            if (anchor.age + 1 == Home.stands) thuds(scene, anchor.ground, 1);
            return;
        },
        .swings, .hauled, .flung, .lies, .sinks => {},
        .back, .falls, .towed, .slung, .under, .risen, .flat => return,
    }
    if (player.mode != .attack) return;
    const ticks = player.mode_ticks;
    switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .swing => swings(anchor, context, frame, ticks),
        .haul => hauls(anchor, context, frame, ticks),
        .over => if (ticks == Over.lands) lands(anchor, context, frame) else if (ticks ==
            Over.falls) swishes(scene, anchor.ground),
        .whirl => whirls(anchor, context, frame, ticks),
        .end => ends(anchor, context, frame, ticks),
        .drive => if (ticks == Sink.breaks) breaks_in(anchor, scene),
        .none, .spring, .torn => {},
    }
}

// a place on its shank as he sees it, 0 its ring, 1 its crown
fn shank(anchor: *const Anchor, frame: Frame, gain: usize, share: f32) [2]f32 {
    return frame.own(leads.on_shank(anchor, gain, share));
}

// up the field it is seen beside its true way and farther: whom it covers there it strikes, their
// feet under it
fn as_seen(anchor: *const Anchor, frame: Frame, gain: usize, area: impacts.Area) impacts.Area {
    if (frame.dir != .up or !anchor.iron.marked) return area;
    const crown = frame.own(showing.crown_seen(anchor, gain));
    const from = [2]f32{ area.at[0] - area.ahead, area.at[1] - area.side };
    const to = [2]f32{ area.at[0] + area.ahead, area.at[1] + area.side };
    const low = [2]f32{ @min(from[0], crown[0] - fluke_px), @min(from[1], crown[1] - fluke_px) };
    const high = [2]f32{ @max(to[0], crown[0] - under_px), @max(to[1], crown[1] + fluke_px) };
    return .{
        .at = .{ (low[0] + high[0]) / 2, (low[1] + high[1]) / 2 },
        .ahead = (high[0] - low[0]) / 2,
        .side = (high[1] - low[1]) / 2,
    };
}

/// where its crown breaks the ground, once it is known where it is seen
pub fn breaks_ground(anchor: *Anchor, scene: Scene, frame: Frame) void {
    const player = scene.player;
    if (player.mode != .attack) return;
    const gain = player.gain;
    const level: f32 = @floatFromInt(gain + 1);
    const ticks = player.mode_ticks;
    const mark: Breaks.Mark = switch (fight_form_pirate_anchor.deeds.get(player.move)) {
        .over => if (ticks != Over.lands) return else .{
            .kind = .hole,
            .at = showing.breaks_at(anchor, frame, gain),
            .stage = gain + 1,
            .size = 0.75 + 0.22 * level,
            .count = 3 + 2 * @as(u8, gain + 1),
        },
        .end => if (gain == 0) digs_in: {
            if (ticks != 0) return;
            const at = showing.breaks_at(anchor, frame, gain);
            break :digs_in .{ .kind = .hole, .at = at, .size = 0.7, .count = 3 };
        } else ploughs: {
            if (ticks != 4) return;
            const look: f32 = if (frame.dir == .left) -1 else 1;
            const at = showing.breaks_at(anchor, frame, gain);
            break :ploughs .{ .kind = .slab, .at = at, .look = .{ look, 0 }, .life = 30 };
        },
        .none, .swing, .haul, .whirl, .drive, .spring, .torn => return,
    };
    anchor.leaves(scene, 0, mark);
}

fn swings(anchor: *Anchor, context: Context, frame: Frame, ticks: u32) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    if (ticks == Swing.flies) {
        swishes(scene, anchor.ground);
        anchor.leaves(scene, 0, .{
            .kind = .dust,
            .at = frame.field(-6, 0),
            .look = frame.way(-1, 0),
            .size = 7,
        });
    }
    if (ticks < Swing.from or ticks >= Swing.to) return;
    const head = shank(anchor, frame, gain, 0.8);
    // round by his side only the head is there; out ahead who stands close is in its way too
    const near: f32 = if (@abs(frame.own_yaw(anchor.yaw)) < 25) close_px else head[0] - 14;
    _ = impacts.strikes(anchor, context, frame, &anchor.press, as_seen(anchor, frame, gain, .{
        .at = .{ (near + head[0] + 14) / 2, head[1] },
        .ahead = (head[0] + 14 - near) / 2,
        .side = side_px,
    }), .{
        .harm = harm.swing[gain],
        .way = frame.dir.ahead(),
        .px = 24,
        .up = 4,
        .ticks = 16,
        .lies = 20,
        .size = 1.2,
    });
}

// who stands before the flukes comes along to him, a big one is only struck
fn hauls(anchor: *Anchor, context: Context, frame: Frame, ticks: u32) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const mobs = scene.mobs;
    if (ticks == Haul.from) {
        anchor.leaves(scene, 0, .{
            .kind = .dirt,
            .at = frame.field(8, 0),
            .up = 1,
            .look = frame.dir.ahead(),
            .count = 6,
            .power = 1.6,
        });
        scene.play_at(.thud, fixed.from_float(anchor.ground[0]));
    }
    if (ticks < Haul.from) return;
    const crown = shank(anchor, frame, gain, 1);
    const reach = as_seen(anchor, frame, gain, .{
        .at = .{ crown[0] - 1, crown[1] },
        .ahead = 11,
        .side = hooks_side,
    });
    if (ticks < Haul.ticks) {
        const blow: impacts.Blow = .{
            .harm = harm.haul[gain],
            .way = frame.way(-1, 0),
            .px = 0,
            .up = 0,
            .ticks = 1,
            .lies = 31,
            .size = 0.9,
        };
        for (0..mobs.n) |i| {
            if (!mobs.alive(i) or mobs.aloft(i)) continue;
            const small = foe.light(mobs, i);
            const at = frame.own(fixed.px_float(mobs.feet(i)));
            const wide = Zone.stout(mobs, i);
            const farthest = reach.at[0] + reach.ahead + wide;
            const before = at[0] > Haul.to_px - 7 - wide and at[0] < farthest;
            const beside = @abs(at[1] - reach.at[1]) <= reach.side + wide;
            const met = anchor.press.met.isSet(i);
            if (!met and before and beside and at[0] > crown[0] - 12 - wide) {
                impacts.hits(anchor, context, &anchor.press, i, blow, frame.feet);
                if (small and mobs.alive(i)) anchor.hooked.set(i);
            }
            if (!anchor.hooked.isSet(i) or !mobs.alive(i)) continue;
            anchor.tosses.forget(@intCast(i));
            const to = frame.field(crown[0] - 5, at[1]);
            const off = fixed.from_floats(to) - mobs.feet(i);
            foe.hold(scene, i, mobs.middle(i) + off, 12 * fixed.one);
        }
        return;
    }
    if (ticks != Haul.ticks) return;
    swim.let_off(scene, anchor.hooked);
    anchor.hooked = .empty;
}

fn lands(anchor: *Anchor, context: Context, frame: Frame) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const level: f32 = @floatFromInt(gain + 1);
    const crown = shank(anchor, frame, gain, 1);
    const wide = 15 + 3 * level;
    const area = as_seen(anchor, frame, gain, .{
        .at = crown,
        .ahead = wide,
        .side = @max(side_px, wide),
    });
    const met = impacts.strikes(anchor, context, frame, &anchor.press, area, .{
        .harm = harm.over[gain],
        .poise = 4,
        .px = 28,
        .up = 15,
        .ticks = 34,
        .lies = 26,
        .turns = .quick,
        .size = 1.5,
        .breaks = 26,
    });
    if (met > 0) impacts.stops(scene, 6);
    impacts.shakes(scene, 6 + @as(u8, gain));
    scene.play_at(.slam, fixed.from_float(anchor.ground[0]));
}

fn whirls(anchor: *Anchor, context: Context, frame: Frame, ticks: u32) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const yaw = leads.holds(anchor, scene.player).yaw;
    if (ticks % 12 == 0) swishes(scene, anchor.ground);
    if (ticks % 6 == 0) anchor.leaves(scene, 0, .{
        .kind = .dust,
        .at = frame.feet,
        .look = frame.dir.ahead(),
        .size = 4,
    });
    if (yaw >= 80) return;
    const level: f32 = @floatFromInt(gain + 1);
    // its head, and the shank for who stands close to him
    for ([_]f32{ 0.95, 0.3 }) |share| {
        const at = shank(anchor, frame, gain, share);
        _ = impacts.strikes(anchor, context, frame, &anchor.press, .{
            .at = at,
            .ahead = 12,
            .side = side_px,
        }, .{
            .harm = harm.whirl[gain],
            .way = frame.way(at[0], at[1]),
            .px = 34,
            .up = 4 + 4 * level,
            .ticks = 20 + 5 * @as(u16, gain + 1),
            .lies = 28 - 5 * @as(u16, gain + 1),
            .size = 1.2,
            .again = 28,
        });
    }
}

fn ends(anchor: *Anchor, context: Context, frame: Frame, ticks: u32) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const crown = shank(anchor, frame, gain, 1);
    if (ticks == @as(u32, if (gain == 0) 0 else 4)) thuds(scene, anchor.ground, 4);
    if (gain == 0) return;
    if (ticks == End.wave_from and gain == 2) {
        const broken = frame.own(showing.breaks_at(anchor, frame, gain));
        anchor.wave = .{ .frame = frame, .from = crown[0], .side = broken[1] };
    }
    if (ticks >= End.flies) return;
    if (ticks % 6 == 0) anchor.leaves(scene, 0, .{
        .kind = .dust,
        .at = frame.field(6, 0),
        .look = frame.way(-1, 0),
        .size = 6,
    });
    _ = impacts.strikes(anchor, context, frame, &anchor.press, as_seen(anchor, frame, gain, .{
        .at = crown,
        .ahead = 13,
        .side = side_px,
    }), .{
        .harm = harm.fling[gain],
        .way = frame.dir.ahead(),
        .px = 34,
        .up = 7,
        .ticks = 24,
        .lies = 20,
        .size = 1.3,
    });
}

// the small ones he turned his back on
fn lands_home(anchor: *Anchor, context: Context, frame: Frame) void {
    const scene = context.scene;
    if (anchor.age != Home.lands) return;
    const gain = scene.player.gain;
    thuds(scene, anchor.ground, 3);
    anchor.leaves(scene, 0, .{ .kind = .dust, .at = anchor.ground, .size = 5 });
    anchor.press.anew();
    _ = impacts.strikes(anchor, context, frame, &anchor.press, .{
        .at = frame.own(anchor.ground),
        .ahead = 19,
        .side = 24,
    }, .{
        .harm = harm.home[gain],
        .way = frame.way(-1, 0),
        .px = 16,
        .up = 4,
        .ticks = 16,
        .lies = 12,
        .size = 0.8,
        .small_only = true,
    });
}

fn breaks_in(anchor: *Anchor, scene: Scene) void {
    const level: f32 = @floatFromInt(scene.player.gain + 1);
    anchor.leaves(scene, 0, .{
        .kind = .hole,
        .at = anchor.sinks_to,
        .size = 0.5 + 0.07 * level,
        .count = 2 + @as(u8, scene.player.gain + 1),
    });
    anchor.leaves(scene, 0, .{
        .kind = .scrap,
        .at = anchor.sinks_to,
        .up = 2,
        .count = 3,
        .power = 1.6,
    });
    thuds(scene, anchor.sinks_to, 3 + @as(u8, scene.player.gain + 1));
}

// out of the ground through all that stands there, the deeper it was the wider
fn goes_off(anchor: *Anchor, context: Context, frame: Frame) void {
    const scene = context.scene;
    const gain = scene.player.gain;
    const stage = anchor.charged;
    const tier: usize = stage - 1;
    const level: f32 = @floatFromInt(gain + 1);
    const tipped = anchor.dive.?.tips;
    const at = anchor.ground;
    anchor.dive = null;
    anchor.owes_home = gain == 0;
    anchor.phase = .risen;
    anchor.from.ground = at;
    anchor.high = 6;
    anchor.hums(4);
    throws_up(anchor, scene, at, stage, level);

    const wide = Spring.radius[tier] + 2 * level;
    anchor.press.anew();
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or scene.mobs.aloft(i)) continue;
        if (tipped == @as(u8, @intCast(i))) {
            throws_back(anchor, context, i, tier, frame);
            continue;
        }
        const far = Frame.long(Frame.plane(at, fixed.px_float(scene.mobs.feet(i))));
        const stout = if (foe.light(scene.mobs, i)) 0 else Zone.stout(scene.mobs, i);
        if (far > wide + stout) continue;
        impacts.hits(anchor, context, &anchor.press, i, .{
            .harm = harm.spring[tier],
            .poise = 4 * @as(u8, stage),
            .px = 11 + 0.8 * far,
            .up = ([3]f32{ 31, 37, 36 })[tier] + 1.3 * level,
            .ticks = ([3]u16{ 49, 53, 54 })[tier],
            .size = 0.8 + 0.2 * @as(f32, @floatFromInt(stage)),
            .breaks = ([3]u16{ 26, 26, 30 })[tier] + 2 * @as(u16, @intCast(i % 4)),
        }, at);
    }
    const box = fixed.px(fixed.from_floats(at));
    const half: i32 = @intFromFloat(wide);
    const deep: i32 = @intFromFloat(wide * Frame.flat);
    Gun.cuts(
        scene,
        .{ box[0] - half, box[1] - deep, 2 * half, 2 * deep },
        harm.spring[tier],
        &anchor.press.struck,
    );
    if (anchor.press.met.count() > 0) impacts.stops(scene, Spring.stops[tier]);
    if (stage == 3) scene.juice.impact = @max(scene.juice.impact, fight_hit.impact_ticks);
    impacts.shakes(scene, 4 + 2 * @as(u8, stage));
    scene.play_at(.slam, fixed.from_float(at[0]));
}

// the big one it stood under: its guard is gone, it reels long
fn throws_back(
    anchor: *Anchor,
    context: Context,
    i: usize,
    tier: usize,
    frame: Frame,
) void {
    const mobs = context.scene.mobs;
    const away = fixed.unit_or(
        mobs.feet(i) - fixed.from_floats(frame.feet),
        fixed.from_floats(frame.dir.ahead()),
    );
    impacts.hits(anchor, context, &anchor.press, i, .{
        .harm = harm.spring[tier],
        .poise = fight_hit.guard_break(context.scene, i, true, std.math.maxInt(u8)),
        .way = fixed.to_float(away),
        // a big one slides a quarter of it
        .px = 4 * 13,
        .up = 0,
        .ticks = 1,
        .size = 1.7,
    }, anchor.ground);
    if (mobs.alive(i) and mobs.open(i)) mobs.timer[i] = @max(mobs.timer[i], broken_ticks);
}

fn throws_up(anchor: *Anchor, scene: Scene, at: [2]f32, stage: u2, level: f32) void {
    const size = ([3]f32{ 0.78, 0.95, 1.15 })[stage - 1] + 0.09 * level;
    const under = [2]f32{ at[0], at[1] + 1 };
    anchor.leaves(scene, 0, .{
        .kind = .hole,
        .at = under,
        .stage = stage,
        .size = if (stage == 3) size * 0.8 else size,
        .count = 4 + 2 * @as(u8, stage),
    });
    anchor.leaves(scene, 0, .{
        .kind = .column,
        .at = under,
        .stage = stage,
        .size = size,
        .tall = 1.25,
    });
    anchor.track.drains(scene.tick, 6);
    if (stage == 1) return;
    anchor.track.lay(scene.tick, .{
        .kind = .pool,
        .from = under,
        .to = under,
        .wide = if (stage == 2) 17 else 37,
        .stage = stage,
        .life = if (stage == 2) 14 else 21,
    });
    if (stage == 2) return;
    const beside = [2]struct { off: [2]f32, size: f32 }{
        .{ .off = .{ -20, 4 }, .size = 0.8 },
        .{ .off = .{ 22, -2 }, .size = 0.85 },
    };
    for (beside) |one| anchor.leaves(scene, 0, .{
        .kind = .column,
        .at = .{ at[0] + one.off[0], at[1] + one.off[1] },
        .stage = 3,
        .size = one.size,
        .tall = 1.2,
    });
    anchor.leaves(scene, 0, .{ .kind = .wreck, .at = at, .stage = 3 });
}

fn swishes(scene: Scene, at: [2]f32) void {
    scene.play_at(.swing, fixed.from_float(at[0]));
}

fn thuds(scene: Scene, at: [2]f32, shake: u8) void {
    impacts.shakes(scene, shake);
    scene.play_at(.thud, fixed.from_float(at[0]));
}
