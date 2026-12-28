//! the anchor on its chain: the iron, the way of its head, the hump over it, the links to his fist

const std = @import("std");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const cull = @import("engine:cull.zig");
const RowPen = @import("../RowPen.zig");
const view_mob = @import("../../../mob.zig");
const bare_ground = @import("../bare_ground.zig");
const hand = @import("../hand.zig");
const Sighting = @import("Sighting.zig");
const player_form_pirate_under = @import("../../../../player/form/pirate/under.zig");
const Whereabouts = @import("../../../../system/weapon/Anchor/Whereabouts.zig");
const forged = @import("../../../../art/form/pirate/anchor/forged.zig");
const Turn = @import("../../../../art/form/pirate/anchor/forged/Turn.zig");
const chain = @import("../../../../art/form/pirate/anchor/chain.zig");
const Rope = @import("../../../../art/form/pirate/anchor/Rope.zig");
const head_wake = @import("../../../../art/form/pirate/anchor/head_wake.zig");
const mound = @import("../../../../art/form/pirate/anchor/mound.zig");
const wet = @import("../../../../art/form/pirate/anchor/wet.zig");

const nudge = Sighting.nudge;
// how far off his fist the state's own end of the chain may be: he moves between its steps
const fist_reach = 8;
// from the middle of a link to its ring's
const ring_px = 3;
const behind_man = 2 * nudge;
const over_man = 3 * nudge;
const under_hat = 0.5;

pub fn add(seen: *const Sighting) void {
    if (seen.anchor.iron.where == .under) {
        hump(seen);
    } else if (seen.bodied or !Sighting.carried(seen.anchor.iron.where)) iron_px(seen);
    links(seen);
    const shed = seen.shed orelse return;
    const own = seen.iron();
    for ([_]f64{ -0.5, 5 }, 0..) |nearer, half| {
        const line = own.at[1];
        const pen = bare_ground.on(seen.begin_on_field(), own.at);
        shed.draw(pen, if (half == 0)
            .{ .behind = seen.anchor.iron.at[1] }
        else
            .{ .before = seen.anchor.iron.at[1] });
        seen.put(line + nearer);
    }
}

// the row of the field it is sorted by
fn iron_key(seen: *const Sighting, own: forged.Anchor) f64 {
    const key = stands_at(seen, own);
    return if (hat_goes_on(seen)) @min(key, seen.man() - under_hat) else key;
}

// the dash shows only his hat: what he tows passes under it
fn hat_goes_on(seen: *const Sighting) bool {
    return player_form_pirate_under.skim_frame(&seen.game.player) != null;
}

fn stands_at(seen: *const Sighting, own: forged.Anchor) f64 {
    const state = &seen.anchor.iron;
    const man = seen.man();
    if (state.marked) {
        if (state.behind) return man - behind_man;
        // a place on the screen: it lies out from his feet to where its crown is
        const crown = forged.crown(own);
        return @max(man + over_man, (man + crown[1] - crown[2]) / 2);
    }
    const yaw = std.math.degreesToRadians(state.turn.yaw);
    const pitch = std.math.degreesToRadians(state.turn.pitch);
    const nearer = 0.6 + 4 * trig.sin(yaw) * trig.cos(pitch) - Sighting.man_nearer;
    const line = own.at[1] + (if (Sighting.carried(state.where)) seen.off[1] else 0);
    return if (state.behind) @min(line - 1, man - behind_man) else line + nearer;
}

fn begin(seen: *const Sighting) RowPen {
    return if (Sighting.carried(seen.anchor.iron.where)) seen.begin_on_chain() else seen.begin();
}

fn iron_px(seen: *const Sighting) void {
    const state = &seen.anchor.iron;
    const own = seen.iron();
    const key = iron_key(seen, own);
    const off = if (Sighting.carried(state.where)) seen.off[1] else 0;
    const line = if (state.marked) seen.man() else own.at[1] + off;
    if (state.smears and state.pasts > 1 and !on_edge(state)) {
        const air = begin(seen);
        seen.layer.floats = seen.ground_seen.has_water;
        smear(seen, air, own);
        const far = trig.sin(std.math.degreesToRadians(state.turn.yaw)) < -0.1;
        const at_iron = state.marked or state.behind;
        const under: f64 = if (far) 3 else 0.4;
        seen.put_over(key - if (at_iron) nudge else under, line);
    }
    const pen = begin(seen);
    // out on its own it stands in the water it fell into
    if (!Sighting.carried(state.where)) seen.layer.floats = false;
    forged.draw(pen, own);
    const lag = if (seen.shed) |shed| shed.lag else 0;
    // torn through the air the water leaves it as its smear
    if (own.level == 2 or !state.smears) wet.hangs(pen, own, lag, seen.t());
    seen.put_over(key, line);
}

/// the way of its head through the air
// straight over his hat, up or down the field, its way is seen from the edge: a spike, no smear
const least_turned = 20;

pub fn on_edge(iron: *const Whereabouts) bool {
    const first = iron.past[0].turn.pitch;
    const last = iron.past[iron.pasts - 1].turn.pitch;
    const round = @round((last - first) / 360) * 360;
    return iron.marked and @abs(last - first - round) < least_turned;
}

pub fn smear(seen: *const Sighting, pen: RowPen, own: forged.Anchor) void {
    const state = &seen.anchor.iron;
    var ways: [head_wake.ways + 1]head_wake.Way = undefined;
    var count: usize = state.pasts;
    for (ways[0..count], state.past[0..count]) |*way, past| way.* = .{
        .ring = raised(.{ past.at[0], past.at[1], past.up }),
        .turn = past.turn,
        .hand = if (past.hand) |from| raised(from) else null,
    };
    // a tick after its last strip frame it may be far on already
    const newest = &state.past[state.pasts - 1];
    if (state.marked and !std.meta.eql(newest.at, state.at)) {
        const at = &seen.anchor.fist_at;
        const held = raised(.{ at[0], at[1], seen.anchor.fist_up });
        ways[count] = .{
            .ring = raised(.{ state.at[0], state.at[1], state.up }),
            .turn = state.turn,
            .hand = if (newest.hand != null) held else null,
        };
        count += 1;
    }
    // laid by the bodies' marks it is a place on the screen, his hand is still one of the field
    if (state.marked) for (ways[0..count]) |*way| for ([_]?*[3]f64{
        &way.ring, if (way.hand) |*from| from else null,
    }) |place| if (place) |at| {
        at.* = .{ at[0], at[1] - at[2], 0 };
    };
    const last = &ways[count - 1];
    head_wake.draw(pen, .{
        .level = own.level,
        .ways = ways[0..count],
        .chain = if (last.hand) |from| @max(0, apart(from, last.ring) - ring_px) else 0,
        .left = own.left,
        .seen = state.marked,
    });
}

// a place of the field and how high over it
fn raised(at: [3]f32) [3]f64 {
    const on = Sighting.ground(.{ at[0], at[1] });
    return .{ on[0], on[1], at[2] };
}

fn apart(a: [3]f64, b: [3]f64) f64 {
    const down = (b[1] - a[1]) / Turn.flat;
    return @sqrt((b[0] - a[0]) * (b[0] - a[0]) + down * down + (b[2] - a[2]) * (b[2] - a[2]));
}

fn hump(seen: *const Sighting) void {
    const dive = if (seen.anchor.dive) |*own| own else return;
    if (dive.stage == 0) return;
    const at = Sighting.ground(seen.anchor.iron.at);
    mound.draw(seen.ground_seen.wells(seen.begin(), at), .{
        .level = seen.level,
        .stage = dive.stage,
        .at = at,
        .way = Sighting.wide(dive.way),
        .hump = dive.hump,
        .swell = dive.swell,
        .t = seen.t(),
    });
    seen.put(at[1] + 1);
}

/// the chain as it hangs now, from the fist that is drawn: he moves on between its steps
pub fn rope_of(seen: *const Sighting, rope: *Rope) bool {
    const state = &seen.anchor.iron;
    const with_him = Sighting.carried(state.where);
    if (with_him and !seen.bodied) return false;
    if (seen.anchor.rope) |*own| {
        // where its points were a step before no drawing asks
        rope.from = own.from;
        rope.to = own.to;
        rope.points = own.points;
        rope.hum = own.hum;
        rope.odd = own.odd;
        for ([_]*[3]f64{ &rope.from, &rope.to }) |end| end[1] += Sighting.soles_px;
    } else {
        if (state.where != .hand) return false;
        const at = seen.fist orelse return false;
        const from = [3]f64{ at.at[0], seen.feet[1], seen.feet[1] - at.at[1] };
        const to = [3]f64{ state.at[0], seen.anchor.iron.at[1] + Sighting.soles_px, state.up };
        rope.hang(from, to);
    }
    const off: [2]f64 = if (with_him) .{ 0, 0 } else Sighting.wide(seen.off);
    rope.from[1] += off[1];
    if (seen.fist) |fist| {
        const x = fist.at[0] + off[0];
        const up = rope.from[1] - fist.at[1] - off[1];
        if (@abs(x - rope.from[0]) < fist_reach and @abs(up - rope.from[2]) < fist_reach) {
            rope.from = .{ x, rope.from[1], up };
            rope.points[0] = .{ x, up };
        }
    }
    return true;
}

fn links(seen: *const Sighting) void {
    const state = &seen.anchor.iron;
    var rope: Rope = undefined;
    if (!rope_of(seen, &rope)) return;
    var places: [Rope.most_links]Rope.Link = undefined;
    const all = rope.way(chain.gaps[seen.level - 1], &places);
    const lit = seen.anchor.lit;
    const look: chain.Look = .{
        .level = seen.level,
        .lit = lit,
        .fresh = lit > 0 and (seen.tick -% seen.anchor.lit_at) / 2 < chain.fresh_frames,
        .t = seen.t(),
        .roped = !state.marked,
    };
    const man = seen.man();
    const down = seen.game.player.dir == .down;
    const hidden = seen.game.player.dir == .up or
        if (seen.fist) |fist| fist.hidden else false;
    if (state.where == .under) {
        // it lies on the grass: who stands there passes before some links and behind others
        const cuts = Cuts.of(seen, all, man);
        for (cuts.lines[0..cuts.n], cuts.lines[1 .. cuts.n + 1]) |from, to| {
            chain.draw(begin(seen), all, look, .{ .between = .{ from, to } });
            var own = from + nudge;
            if (down) own = @max(own, man + over_man);
            if (hidden) own = @min(own, man - behind_man);
            seen.put(own);
        }
    } else {
        chain.draw(begin(seen), all, look, .all);
        const nearest = @max(rope.from[1], rope.to[1]) + (0.7 - Sighting.man_nearer);
        const own = switch (state.where) {
            // it comes round from under the iron at his back
            .back => man - 2.5,
            .hand, .out, .towed, .risen, .under => if (state.marked)
                iron_key(seen, seen.iron()) + 0.5 * nudge
            else
                nearest,
        };
        const lies = if (hidden or state.behind) @min(own, man - nudge) else own;
        seen.put_over(if (hat_goes_on(seen)) @min(lies, man - under_hat + nudge) else lies, man);
    }
    fist_over(seen, man);
}

fn fist_over(seen: *const Sighting, man: f64) void {
    const fist = seen.fist orelse return;
    if (fist.hidden or !seen.bodied) return;
    _ = seen.begin_on_him();
    hand.fist(seen.layer, &seen.game.player, fist.at);
    seen.put_over(man + over_man + 2 * nudge, man);
}

// the lines of the field a foe or he himself stands on where the chain lies, near ones first left
// out when there are too many
const Cuts = struct {
    lines: [most + 2]f64 = undefined,
    n: usize = 0,

    const most = 5;
    // px a foe's body is to each side of its feet
    const body_px = 14;

    fn of(seen: *const Sighting, all: []const Rope.Link, man: f64) Cuts {
        var cuts: Cuts = .{};
        if (all.len == 0) return cuts;
        var low: [2]f64 = @splat(std.math.inf(f64));
        var high: [2]f64 = @splat(-std.math.inf(f64));
        for (all) |link| for (&low, &high, [2]f64{ link.at[0], link.line }) |*a, *b, own| {
            a.* = @min(a.*, own);
            b.* = @max(b.*, own);
        };
        cuts.lines[0] = low[1];
        cuts.n = 1;
        if (man > low[1] and man < high[1]) cuts.add(man);
        const game = seen.game;
        for (0..game.mobs.n) |i| {
            if (!game.mobs.alive(i)) continue;
            const x: f64 = fixed.px_float(game.mobs.feet(i))[0];
            if (x < low[0] - body_px or x > high[0] + body_px) continue;
            const line = cull.feet(view_mob.sprite(game, i));
            if (line > low[1] and line < high[1]) cuts.add(line);
        }
        std.mem.sort(f64, cuts.lines[0..cuts.n], {}, std.sort.asc(f64));
        cuts.lines[cuts.n] = high[1] + 1;
        return cuts;
    }

    fn add(cuts: *Cuts, line: f64) void {
        if (cuts.n > most) return;
        cuts.lines[cuts.n] = line;
        cuts.n += 1;
    }
};
