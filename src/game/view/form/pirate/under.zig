//! the pirate's own black water as drawn: his change in and back, the dash with only his hat

const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Layer = @import("../../fight/Layer.zig");
const Ground = @import("Ground.zig");
const hand = @import("hand.zig");
const body_ink = @import("../../../art/form/pirate/body_ink.zig");
const pirate_pack = @import("../../../art/form/pirate/pack.zig");
const player_pack = @import("../../../art/player/pack.zig");
const stored = @import("../../../art/base/stored.zig");
const pirate_change = @import("../../../art/form/pirate/change.zig");
const skim = @import("../../../art/form/pirate/skim.zig");
const water_crown = @import("../../../art/form/pirate/water/crown.zig");
const at_him = @import("../../../art/form/pirate/water/at_him.zig");
const Road = @import("../../../art/form/pirate/water/Road.zig");
const player_form_pirate = @import("../../../player/form/pirate.zig");
const player_form_pirate_under = @import("../../../player/form/pirate/under.zig");

/// both changes, two dashes and himself
pub const max_sprites = 1400;

/// the water in the turf lies under all who stand near
const under_all = 60;
const over_him = 2;
const behind_him = -1;

/// what of it is on the world, he himself apart
pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32) void {
    const under = &game.under;
    var layer: Layer = undefined;
    var ground: ?Ground = null;
    for ([_]pirate_change.Way{ .into, .back }) |way| {
        const run = switch (way) {
            .into => &under.into,
            .back => &under.back,
        };
        const frame = run.frame();
        if (frame >= way.gone()) continue;
        if (ground == null) ground = .of(game, cam);
        const feet: [2]f64 = .{ @floatFromInt(run.stood.at[0]), @floatFromInt(run.stood.at[1]) };
        const key: f32 = @floatCast(feet[1]);
        const sea: Ground.Sea = .at(game, feet);
        const middle: ?f64 = if (run.dir == .left) feet[0] - 0.5 else null;
        var lit = pen(&layer, cam, middle, sea);
        pirate_change.ground(way, ground.?.shade(lit), feet, frame);
        layer.put(sorted, key - under_all);
        lit = pen(&layer, cam, middle, sea);
        pirate_change.thrown(way, lit, feet, frame, .behind);
        layer.put(sorted, key + behind_him);
        lit = pen(&layer, cam, middle, sea);
        pirate_change.over(way, lit, feet, frame);
        pirate_change.thrown(way, lit, feet, frame, .before);
        layer.put(sorted, key + over_him);
    }
    for (&under.skims) |*one| {
        if (!one.is_seen()) continue;
        if (ground == null) ground = .of(game, cam);
        const now = one.now();
        const road = &one.road;
        const sea: Ground.Sea = .at(game, now.at);
        const key: f32 = @floatCast(@max(road.from[1], now.at[1]));
        skim.ground(road, ground.?.shade(pen(&layer, cam, null, sea)), now);
        layer.put(sorted, key - under_all);
        for ([_]water_crown.Side{ .behind, .before }) |side| {
            const lit = pen(&layer, cam, null, sea);
            skim.thrown(road, lit, now, side);
            if (side == .before) skim.bubbles(road, lit, now.frame);
            layer.put(sorted, key + @as(f32, if (side == .behind) behind_him else over_him));
        }
    }
}

// in the sea his water lies on it, as high up him as it reaches
fn begin(layer: *Layer, cam: [2]f32, sea: Ground.Sea) void {
    hand.begin_off(layer, cam, .{ 0, -sea.dip });
    layer.floats = sea.wet;
}

fn pen(layer: *Layer, cam: [2]f32, mirror: ?f64, sea: Ground.Sea) Layer.Pen {
    begin(layer, cam, sea);
    var out = layer.lit_pen();
    out.mirror = mirror;
    return out;
}

/// true: he is in it and drawn here, with the water's line on him
pub fn body(
    sorted: *Sorted,
    game: *const Game,
    figure: layout.Sprite,
    feet_key: f32,
    cam: [2]f32,
) bool {
    const player = &game.player;
    const seen = player_form_pirate_under.seen(player) orelse return false;
    if (seen.who == .nobody) return true;
    const stands = stored.stand(figure);
    const feet = [2]f64{ @round(stands[0]), @round(stands[1]) };
    const sea: Ground.Sea = .at(game, feet);
    const t: u32 = @truncate(game.tick / player_form_pirate_under.frame_ticks);

    var layer: Layer = undefined;
    var px: stored.Px = undefined;
    const flipped = read(&px, player, seen);
    const lit = pen(&layer, cam, if (flipped) feet[0] - 0.5 else null, sea);
    // what the sea hides of him is under all the same
    const depth = @max(seen.depth, @as(u8, @intFromFloat(sea.dip)));
    const line = line_on(&px, depth);
    const skims = player_form_pirate_under.skim_frame(player);
    const way = way_of(game);
    if (skims != null and skims.? < skim.way_frames) {
        Road.lips(way, pen(&layer, cam, null, sea), feet, .behind, t);
        layer.put(sorted, feet_key + behind_him);
        begin(&layer, cam, sea);
    }
    const his: at_him.Standing(Layer.Pen) = .{
        .pen = lit,
        .feet = .{ feet[0], feet[1] - @as(f64, @floatFromInt(seen.up)) },
        .depth = @floatFromInt(depth),
        .line = line,
    };
    px.draw(his, &body_ink.as_is, -64, 64);
    layer.put(sorted, feet_key);

    begin(&layer, cam, sea);
    if (depth > 0) line.draw(lit, feet, t);
    if (skims) |frame| {
        const upright = pen(&layer, cam, null, sea);
        if (depth > 0) line.draw(lit, feet, t);
        if (frame < skim.way_frames) Road.lips(way, upright, feet, .before, t);
        var now = game.under.skims[0].now();
        now.at = feet;
        skim.runs_off(lit, now);
    }
    layer.put(sorted, feet_key + over_him / 2);
    return true;
}

fn way_of(game: *const Game) [2]f64 {
    return game.under.skims[0].road.way;
}

// his px; true: he is drawn turned over
fn read(px: *stored.Px, player: *const Player, seen: player_form_pirate_under.Seen) bool {
    switch (seen.who) {
        .man => |cell| {
            const tile: layout.Cell = @bitCast(cell);
            const man = player_pack.table.shown(player.level, .{ tile.tx, tile.ty }).?;
            px.read(man.body, man.foot);
            return tile.flip;
        },
        .pirate => {
            const one = player_form_pirate.shown(player);
            const table = &pirate_pack.table;
            px.read(table.body[one.frame()], table.foot[one.frame()]);
            return one.dir == .left;
        },
        .nobody => unreachable,
    }
}

// from his first px in the water's row to his last
fn line_on(px: *const stored.Px, depth: u8) at_him.Line {
    var from: i32 = 64;
    var to: i32 = -64;
    const rows = [_]i32{ -@as(i32, depth), 1 - @as(i32, depth) };
    for (rows) |y| {
        var x: i32 = -31;
        while (x < 32) : (x += 1) {
            if (px.at(x, y) == .clear) continue;
            from = @min(from, x);
            to = @max(to, x);
        }
    }
    if (from > to) return .{};
    return .{ .from = @floatFromInt(from), .to = @floatFromInt(to) };
}

test {
    _ = @import("test_under_drawn.zig");
}
