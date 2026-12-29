//! the zombie's gallows on the view: post, ropes, who hangs there, what it leaves in the grass

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Gallows = @import("../../../system/weapon/Gallows.zig");
const number = @import("../../../art/base/number.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const gibbet = @import("../../../art/form/zombie/gibbet.zig");
const hanged = @import("../../../art/form/zombie/hanged.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const Layer = @import("../../fight/Layer.zig");
const view_mob = @import("../../mob.zig");
const dug = @import("dug.zig");
const gallows_holds = @import("gallows_holds.zig");
const gallows_smear = @import("gallows_smear.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");

// the rule: Gallows.draw and hang of agent/workfiles/art/zombie/gallows.py, Line.draw of
// gallowsroom.py, Gibbet of game/hanged.py
const Tables = zombie_pack.Tables;
const Corpse = Gallows.Corpse;
const slant = Corpse.slant;

pub const max_sprites = 1400;
pub const max_ground = 2 * Gallows.Prints.most;

/// where one came down, where nails went in: it stays when he holds something else
pub fn add_marks(sorted: *Sorted, run: *const Gallows) void {
    for (&run.prints.all) |*print| {
        const frame = print.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(print.at[0]), @floatFromInt(print.at[1]) };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, false);
            sorted.add_ground(cell.flat(drawn));
        }
    }
}

/// `feet`: where his picture stands on this frame, `key` its row
pub const Seen = struct {
    game: *const Game,
    player: *const Player,
    run: *const Gallows,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,
    tick: u64,

    pub fn frame(self: *const Seen) u32 {
        return @truncate(self.tick / 2);
    }

    /// the row on the sorted list of what stands at `y` px of the view
    pub fn row(self: *const Seen, y: f64) f64 {
        return y + self.key - self.feet[1];
    }

    /// px his picture is off where he stands between two ticks
    fn lag(self: *const Seen) [2]f64 {
        const sim = fixed.to_float(self.player.feet_middle());
        return .{ self.feet[0] - sim[0], self.feet[1] - sim[1] };
    }

    /// `at` as the view has it; `share`: how much it goes with him between two ticks
    pub fn view(self: *const Seen, at: @Vector(3, f64), share: f64) [2]f64 {
        const off = self.lag();
        return .{ at[0] + off[0] * share, at[1] * slant - at[2] + off[1] * share };
    }

    /// the px of the ground under it
    pub fn ground(self: *const Seen, at: @Vector(3, f64), share: f64) [2]f64 {
        return self.view(.{ at[0], at[1], 0 }, share);
    }
};

pub fn add_all(sorted: *Sorted, seen: Seen) void {
    if (!seen.run.hung) return;
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    shade_post(layer.lit_pen(), seen);
    shade_dead(layer.lit_pen(), seen);
    layer.put(sorted, TellySeen.on_ground);
    add_post(sorted, &layer, seen);
    for (&seen.run.ropes) |*rope| add_rope(sorted, &layer, seen, rope);
    add_dead(sorted, &layer, seen);
    gallows_holds.add(sorted, &layer, seen);
    gallows_smear.add(sorted, &layer, seen);
}

/// a shape drawn round `at`, px of the view, on the sorted list at `key`
pub fn put_shape(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    shape: *const ZombieShape,
    at: [2]f64,
    key: f64,
) void {
    layer.begin(seen.cam);
    laid.lay(shape, layer.lit_pen(), .{ @floatCast(at[0]), @floatCast(at[1]) }, false);
    layer.put(sorted, @floatCast(key));
}

pub fn rounded(at: [2]f64) [2]f64 {
    return .{ number.half_even(at[0]), number.half_even(at[1]) };
}

// it is in his hands whatever its lean is off
fn post_of(run: *const Gallows) gibbet.Stands {
    var out = run.post;
    out.at = run.grip;
    return out;
}

fn shade_post(pen: Layer.Pen, seen: Seen) void {
    const own = post_of(seen.run);
    const build = gibbet.builds[seen.run.corpse.level - 1];
    const low = gibbet.place(own, 2, 0);
    const high = gibbet.hook(seen.run.corpse.level, own, build.arm);
    const wide = 2.2;
    var shape: ZombieShape = undefined;
    shape.clear();
    hanged.pen.line(
        &shape,
        .{ low[0], low[1] * slant + 1 },
        .{ high[0], high[1] * slant + 1 },
        wide,
        &.{ .navy, .navy },
    );
    const thin = 0.15;
    var each = shape.drawn();
    while (each.next()) |px| {
        if (number.noise(px.x, px.y, 3) <= thin) continue;
        const x: f64 = @floatFromInt(px.x);
        const y: f64 = @floatFromInt(px.y);
        pen.put(seen.feet[0] + x, seen.feet[1] + y, px.color);
    }
}

fn shade_dead(pen: Layer.Pen, seen: Seen) void {
    const wides = [_]f64{ 6, 7.5, 5 };
    const high = 2.4;
    const corpse = &seen.run.corpse;
    const middle = corpse.middle();
    const at = rounded(seen.ground(middle, goes_with_him(seen.run)));
    const wide = wides[corpse.level - 1] * (1 - @min(0.45, middle[2] / 130));
    var y: f64 = -2;
    while (y <= 2) : (y += 1) {
        var x: f64 = -7;
        while (x <= 7) : (x += 1) {
            const across = x / wide;
            const down = y / high;
            if (across * across + down * down > 1) continue;
            pen.put(at[0] + x, at[1] + 1 + y, .navy);
        }
    }
}

// under the beam the dead one goes where he goes, out there it does not
fn goes_with_him(run: *const Gallows) f64 {
    return if (run.crawl.is_out()) 0 else 1;
}

const beside = 0.1;

fn add_post(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const run = seen.run;
    const own = post_of(run);
    const level = run.corpse.level;
    const lies = gibbet.place(own, gibbet.builds[level - 1].post * 0.6, 0)[1] * slant * 0.9;
    const nudge: f64 = switch (std.math.sign(own.side)) {
        1 => beside,
        -1 => -beside,
        else => if (@abs(lies) < 2) -beside else lies,
    };
    const key = seen.key + nudge;
    const shown = gibbet.picture(level, own);
    const at = [2]f32{
        seen.feet[0] + @as(f32, @floatCast(shown.at[0])),
        seen.feet[1] + @as(f32, @floatCast(shown.at[1])),
    };
    for (Tables.pieces(&Tables.frames[shown.strip.first + shown.nth])) |piece| {
        // its shade is the line under it, not a second one the sun throws
        const drawn = cell.flat(player_form_zombie.placed_piece(piece, at, false));
        sorted.add_keyed(player_form_zombie.flashed(seen.player, drawn), @floatCast(key));
    }
    if (level < 3) return;
    var shape: ZombieShape = undefined;
    shape.clear();
    draw_stumps(&shape, seen, own);
    put_shape(sorted, layer, seen, &shape, .{ seen.feet[0], seen.feet[1] }, key + 0.01);
}

// the ropes of those before, cut off
fn draw_stumps(shape: *ZombieShape, seen: Seen, own: gibbet.Stands) void {
    const corpse = &seen.run.corpse;
    const build = gibbet.builds[2];
    const goes = (corpse.neck()[0] - corpse.at[0][0]) * 0.1;
    const Stump = struct { spot: f64, long: f64 };
    for ([_]Stump{
        .{ .spot = 7, .long = 8 },
        .{ .spot = build.arm - 4, .long = 11 },
    }, 0..) |stump, nth| {
        const tied = gibbet.place(own, build.post - 5, stump.spot);
        const x = tied[0];
        const y = tied[1] * slant - tied[2];
        const phase: f64 = @floatFromInt(nth);
        const sways = trig.sin(@as(f64, @floatFromInt(seen.frame() % 12566)) * 0.05 + phase);
        hanged.draw_rope(shape, 3, &.{
            .{ x, y },
            .{ x + goes * 0.4 + sways * 0.5, y + stump.long * 0.5 },
            .{ x + goes + sways * 1.2, y + stump.long },
        });
    }
}

const corpse_places = @typeInfo(@FieldType(Corpse, "at")).array.len;

fn add_dead(sorted: *Sorted, layer: *Layer, seen: Seen) void {
    const run = seen.run;
    const corpse = &run.corpse;
    const level = corpse.level;
    const own = corpse.parts();
    const share = goes_with_him(run);
    const middle = rounded(seen.ground(corpse.middle(), share));

    // what hangs before him is over all of him
    const ahead = 0.8;
    const his = seen.feet[1];
    const stands: f64 = if (middle[1] > his - 3) @max(middle[1], his) + ahead else middle[1];
    // it sits on whom it has, its trunk may hang behind him
    const sits = if (sat_on(run)) |i|
        cull.feet(view_mob.sprite(seen.game, i)) + ahead
    else
        -std.math.inf(f64);
    const key = @max(seen.row(stands), sits);

    var rope: [corpse_places][2]f64 = undefined;
    for (rope[0 .. own.neck + 1], corpse.at[0 .. own.neck + 1], 0..) |*to, at, i| {
        const along = @as(f64, @floatFromInt(i)) / @as(f64, @floatFromInt(own.neck));
        to.* = seen.view(at, number.mix(1, share, along));
    }
    put_rope(sorted, layer, seen, level, rope[0 .. own.neck + 1], null, key - 0.02);

    var places: [corpse_places][2]f64 = undefined;
    for (places[0..own.count], corpse.at[0..own.count]) |*to, at| {
        const px = seen.view(at, share);
        to.* = .{ px[0] - middle[0], px[1] - middle[1] };
    }
    var shape: ZombieShape = undefined;
    shape.clear();
    hanged.draw(&shape, level, &.{
        .at = places[0..own.count],
        .knots = own.neck,
        .faces = run.faces,
        .awake = run.awakes,
        .leads = run.crawl.leads,
        .reaches = corpse.hands[0] != null,
        .frame = seen.frame(),
    });
    draw_flies(&shape, seen.frame(), level, places[own.neck]);
    put_shape(sorted, layer, seen, &shape, middle, key);
}

fn sat_on(run: *const Gallows) ?u8 {
    const crawl = &run.crawl;
    return if (crawl.doing == .leaps) crawl.foes[crawl.nth] else crawl.arms;
}

// short crooked ways round its head, never a ring
fn draw_flies(shape: *ZombieShape, frame: u32, level: u2, neck: [2]f64) void {
    const counts = [_]usize{ 2, 3, 5 };
    const now: f64 = @floatFromInt(frame % 0x10000);
    for (0..counts[level - 1]) |i| {
        const nth: f64 = @floatFromInt(i);
        const gone = now * (0.13 + 0.03 * nth) + nth * 2.1;
        if (number.noise(@intCast(frame / 9 % 0x10000 + i * 7), 2, 0) <= 0.3) continue;
        const x = neck[0] + trig.sin(gone) * (6 + nth) + trig.sin(gone * 2.7) * 2;
        const y = neck[1] - trig.cos(gone * 1.3 + nth) * 5 - 5;
        shape.put_at(x, y, .ink);
        if (frame % 2 == 0) shape.put_at(x + 1, y, .navy);
    }
}

// `open`: how wide its loop is, null: there is none
fn put_rope(
    sorted: *Sorted,
    layer: *Layer,
    seen: Seen,
    level: u2,
    points: [][2]f64,
    open: ?f64,
    key: f64,
) void {
    // the picture has room for it round its own middle
    const from = points[0];
    const to = points[points.len - 1];
    const middle = rounded(hanged.pen.mixed(from, to, 0.5));
    for (points) |*at| at.* = .{ at[0] - middle[0], at[1] - middle[1] };
    var shape: ZombieShape = undefined;
    shape.clear();
    hanged.draw_rope(&shape, level, points);
    if (open) |wide| hanged.draw_loop(&shape, level, points, wide);
    put_shape(sorted, layer, seen, &shape, middle, key);
}

fn add_rope(sorted: *Sorted, layer: *Layer, seen: Seen, rope: *const Gallows.Halter) void {
    if (rope.doing == .gone) return;
    const level = seen.run.corpse.level;
    const noose = &rope.noose;
    const last: f64 = @floatFromInt(noose.at.len - 1);
    const with_him: f64 = if (rope.small() != null) 1 else 0;
    var points: [Gallows.Noose.links + 1][2]f64 = undefined;
    for (&points, &noose.at, 0..) |*to, at, i| {
        const along = @as(f64, @floatFromInt(i)) / last;
        to.* = seen.view(at, number.mix(1, with_him, along));
    }
    const end = points[points.len - 1];
    const lands = seen.ground(noose.end(), with_him)[1];
    const his = seen.feet[1];
    const key = if (lands > his - 4)
        seen.key + @max(0.7, lands - his + 0.4)
    else
        seen.key - 0.6;
    const shut = 0.1;
    const open: ?f64 = if (rope.open > shut) rope.open else null;
    put_rope(sorted, layer, seen, level, &points, open, key);
    if (rope.small() == null) return;

    // pulled tight round who hangs there
    const tones = if (level < 3) hanged.pen.colors("so") else hanged.pen.colors("uu");
    var shape: ZombieShape = undefined;
    shape.clear();
    var x: i32 = -2;
    while (x <= 2) : (x += 1) {
        shape.put(x, @divFloor(x * x, 5), if (@rem(x, 3) != 0) tones[0] else tones[1]);
    }
    shape.outline(.ink);
    const over_him = 3;
    put_shape(sorted, layer, seen, &shape, rounded(end), seen.row(lands + over_him));
}

test {
    _ = @import("test_gallows_drawn.zig");
}
