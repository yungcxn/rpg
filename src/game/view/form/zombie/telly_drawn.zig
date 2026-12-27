//! On its Cable as drawn: the old screen, its glass, its cable, who hangs and who runs out of it

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const number = @import("../../../art/base/number.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const guest = @import("../../../art/form/zombie/guest.zig");
const tube_glass = @import("../../../art/form/zombie/tube_glass.zig");
const zombie_tube_places = @import("../../../art/form/zombie/tube_places.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_telly = @import("../../../player/form/zombie/telly.zig");
const Telly = @import("../../../system/weapon/Telly.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const key_bias = @import("../../key_bias.zig");
const TellySeen = @import("TellySeen.zig");
const laid = @import("laid.zig");
const telly_band = @import("telly_band.zig");

const Tables = zombie_pack.Tables;
const Held = player_form_zombie_telly.Held;

// the most runs of the pen: the screen in his hands with who hangs out of it, the dark grass before
// the glass (the test below)
const held_most = 1100;
const dark_most = 120;
const pieces_most = 3;
pub const max_sprites = held_most + dark_most + telly_band.most + pieces_most;

// between him (0), the thorn that grows out of him (.06) and his hands on the cable (.14)
const beside = 0.11;
const a_little = 0.01;

/// what stands about the screen in one frame
const View = struct {
    held: Held,
    /// where the set's picture has his feet
    at: [2]f32,
    /// it is before him
    over: bool,
    key: f32,

    fn of(player: *const Player, run: *const Telly, feet: [2]f32, key: f32) View {
        const held = player_form_zombie_telly.held(player);
        const set = held.set();
        const lag = [2]f32{ @round(run.lag[0]), @round(run.lag[1]) };
        const down: f32 = @floatCast(zombie_tube_places.in_px(2, set.foot)[1]);
        const foot = key + down + lag[1];
        return .{
            .held = held,
            .at = .{ feet[0] + lag[0], feet[1] + lag[1] },
            .over = set.over_him,
            .key = if (set.over_him) @max(key + beside, foot) else @min(key - beside, foot),
        };
    }

    fn pane(self: *const View) ?tube_glass.Pane {
        const set = self.held.set();
        if (!set.seen) return null;
        const own = zombie_tube_places.in_px(6, set.glass);
        return .{ .at = own[0..2].*, .up = own[2..4].*, .across = own[4..6].* };
    }
};

/// the set itself: a picture whose glass is a hole
pub fn add(sorted: *Sorted, player: *const Player, run: *const Telly, feet: [2]f32, key: f32) void {
    const view: View = .of(player, run, feet, key);
    const foot = zombie_tube_places.in_px(2, view.held.set().foot);
    const side: f32 = if (view.held.flip) -1 else 1;
    const off = [2]f32{
        @round(@as(f32, @floatCast(foot[0]))),
        @round(@as(f32, @floatCast(foot[1]))),
    };
    // it stands on its own ground, not on his: there its shadow falls
    const stands = [2]f32{ view.at[0] + side * off[0], view.at[1] + off[1] };
    for (Tables.pieces(view.held.frame())) |piece| {
        var own = piece;
        own.foot[0] = std.math.lossyCast(i8, @as(f32, @floatFromInt(piece.foot[0])) + off[0]);
        own.foot[1] = std.math.lossyCast(i8, @as(f32, @floatFromInt(piece.foot[1])) - off[1]);
        const drawn = player_form_zombie.placed_piece(own, stands, view.held.flip);
        // a blow at him is none at it
        const struck = run.flash > white_from;
        const shown = if (struck) player_form_zombie.white(drawn) else drawn;
        sorted.add_keyed(shown, view.key);
    }
}
// of its flash: the blow itself, after it only the glass is white
const white_from = 6;

/// what the pen draws of it while he holds it: glass, cable, who hangs out, the dark before it
pub fn add_held(sorted: *Sorted, seen: TellySeen) void {
    const view: View = .of(seen.player, seen.run, seen.feet, seen.key);
    var layer: Layer = undefined;
    add_dark(sorted, &layer, seen, &view);
    add_glass(sorted, &layer, seen, &view);
    add_cable(sorted, &layer, seen, &view);
    add_guest(sorted, &layer, seen, &view);
    telly_band.add(sorted, &layer, .{
        .run = seen.run,
        .tall = view.held.level,
        .feet = seen.feet,
        .shift = seen.shift(),
        .cam = seen.cam,
        .key = seen.key,
        .frame = seen.frame(),
    });
}

fn add_glass(sorted: *Sorted, layer: *Layer, seen: TellySeen, view: *const View) void {
    const pane = view.pane() orelse return;
    var shape: ZombieShape = undefined;
    shape.clear();
    const shows = seen.run.shows(seen.player);
    tube_glass.draw(&shape, view.held.level, pane, shows, seen.frame());
    layer.begin(seen.cam);
    // what is in it burns by itself, dead as it is
    laid.lay(&shape, layer.pen(), view.at, view.held.flip);
    layer.put(sorted, view.key - a_little);
    if (view.held.level != zombie_pack.levels) return;
    shape.clear();
    add_wires(&shape, pane, seen);
    layer.begin(seen.cam);
    laid.lay(&shape, layer.lit_pen(), view.at, view.held.flip);
    layer.put(sorted, view.key + a_little);
}

// the third one's: three torn cables hang out of it over its front, they swing late
fn add_wires(shape: *ZombieShape, pane: tube_glass.Pane, seen: TellySeen) void {
    const roots = [3][2]f64{ .{ -11, 9 }, .{ -7, 13 }, .{ 12, 11 } };
    const frame: f64 = @floatFromInt(seen.frame());
    for (roots, 0..) |root, i| {
        const nth: f64 = @floatFromInt(i);
        const up = -5.32 - 2 * nth;
        const x = pane.at[0] + pane.up[0] * up + pane.across[0] * root[0];
        const y = pane.at[1] + pane.up[1] * up + pane.across[1] * root[0];
        const sways = -2 * seen.run.pace * 0.8 + trig.sin(frame * 0.06 + nth) * 0.8;
        const bend = [3][2]f64{
            .{ x, y },
            .{ x + sways * 0.3, y + root[1] * 0.5 },
            .{ x + sways, y + root[1] },
        };
        var room: [80][2]f64 = undefined;
        var one: ZombieShape = undefined;
        one.clear();
        for (guest.curve(&bend, &room), 0..) |at, j| {
            one.put_at(at[0], at[1], if (j % 5 == 0) .rust else .wine);
        }
        one.outline(.ink);
        shape.lay(&one);
    }
}

fn add_cable(sorted: *Sorted, layer: *Layer, seen: TellySeen, view: *const View) void {
    const cord = &seen.run.cord;
    if (!cord.hung) return;
    const last = Telly.Cord.count - 1;
    // the rope goes every other tick: its ends are where hand and plug are now
    const ends = seen.run.ends(seen.player);
    const own = fixed.to_float(seen.player.feet_middle());
    var points: [Telly.Cord.count][2]f64 = undefined;
    for (&points, &cord.points, 0..) |*out, point, i| {
        const share = @as(f32, @floatFromInt(i)) / last;
        var at = point;
        for (
            &at,
            ends.hand,
            cord.points[0],
            ends.plug,
            cord.points[last],
        ) |*axis, hand, a, plug, b| {
            axis.* += (hand - a) * (1 - share) + (plug - b) * share;
        }
        out.* = .{ at[0] - own[0], at[1] - @max(0, at[2]) - own[1] };
    }
    var room: [512][2]f64 = undefined;
    var shape: ZombieShape = undefined;
    shape.clear();
    var before: ?[2]i32 = null;
    var n: u32 = 0;
    for (guest.curve(&points, &room)) |at| {
        const px = [2]i32{
            @intFromFloat(number.half_even(at[0])),
            @intFromFloat(number.half_even(at[1])),
        };
        if (before) |was| if (was[0] == px[0] and was[1] == px[1]) continue;
        before = px;
        n += 1;
        if (view.held.level == zombie_pack.levels) {
            shape.put(px[0], px[1], if (n % 5 == 0) .rust else .wine);
            shape.put_under(px[0], px[1] + 1, .navy);
        } else shape.put(px[0], px[1], if (n % 4 == 0) .wine else .rust);
    }
    shape.outline(.ink);
    layer.begin(seen.cam);
    laid.lay(&shape, layer.lit_pen(), seen.feet, false);
    const key = if (view.over) seen.key + beside - 2 * a_little else seen.key - beside + a_little;
    layer.put(sorted, key);
}

fn add_guest(sorted: *Sorted, layer: *Layer, seen: TellySeen, view: *const View) void {
    const run = seen.run;
    if (run.stage == 0) return;
    const set = view.held.set();
    const low = zombie_tube_places.in_px(1, .{set.low})[0];
    const degrees = Telly.way_of(seen.player);
    var shape: ZombieShape = undefined;
    shape.clear();
    guest.draw(&shape, view.held.level, run.look, degrees, low, seen.frame());
    const middle = zombie_tube_places.in_px(2, set.middle);
    const side: f64 = if (view.held.flip) -1 else 1;
    const at = [2]f32{
        view.at[0] + @as(f32, @floatCast(@round(side * middle[0]))),
        view.at[1] + @as(f32, @floatCast(@round(middle[1]))),
    };
    layer.begin(seen.cam);
    laid.lay(&shape, layer.pen(), at, view.held.flip);
    const under = -20;
    if (degrees <= under) {
        layer.put(sorted, view.key - 3 * a_little);
    } else {
        // a hand shut on a foe lies over it
        var key = view.key + 2 * a_little;
        const shift = seen.shift();
        for (run.held) |slot| if (slot) |grip| {
            const feet = fixed.to_float(seen.mobs.feet(grip.mob));
            key = @max(key, feet[1] + shift[1] + key_bias.shot);
        };
        layer.put(sorted, key);
    }
}

// its light is dead: the grass before it goes dark in torn lines, new ones every few frames; so
// does what is under who hangs out of it
fn add_dark(sorted: *Sorted, layer: *Layer, seen: TellySeen, view: *const View) void {
    const set = view.held.set();
    const level = view.held.level;
    const run = seen.run;
    const looks = zombie_tube_places.in_px(2, set.looks);
    const low = zombie_tube_places.in_px(1, .{set.low})[0];
    const middle = zombie_tube_places.in_px(2, set.middle);
    const side: f64 = if (view.held.flip) -1 else 1;
    const ground = [2]f64{
        view.at[0] + side * middle[0],
        view.at[1] + middle[1] + low,
    };
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    pen.remap = if (bare_ground.is_bare(ground)) &palette.bare_ground else null;
    if (run.stage > 0) {
        if (guest.shade(run.look, low)) |far| add_guest_shade(pen, ground, far, seen.player);
    }
    const stands = Telly.off_ground(seen.player) < 3;
    const lit = switch (seen.player.mode) {
        .idle, .walk, .swap => true,
        .attack, .run, .roll, .morph => run.stage > 0,
    };
    if (lit and stands and set.seen and looks[1] > 0.3) {
        const toward_us = player_form_zombie.facing(seen.player) != .right;
        const far = ([zombie_pack.levels]i32{ 30, 38, 46 })[level - 1];
        const half = @as(i32, 9) + 2 * @as(i32, level);
        const wide: f64 = ([zombie_pack.levels]f64{ 15, 23, 31 })[level - 1];
        const now = seen.frame() / 4;
        const shifts: f64 = @floatFromInt(now % 64);
        var b: i32 = -half;
        while (b < half + 4) : (b += 1) {
            var a: i32 = 4;
            while (a < far) : (a += 1) {
                const along: f64 = @floatFromInt(a);
                const across: f64 = @floatFromInt(b);
                const share = along / @as(f64, @floatFromInt(far));
                const opens = wide * 0.3 + along * 0.22;
                if (@abs(across - along * 0.16) > opens * 0.7) continue;
                const soft = number.soft_noise(
                    @intFromFloat(@floor(along * 0.8 + shifts * 1.7)),
                    @intFromFloat(@floor(across * 1.6)),
                    now % 7,
                );
                if (soft >= 0.4 * (1.1 - share) or number.noise(a, b, now) <= 0.25) continue;
                if (toward_us) {
                    pen.put(
                        @floor(ground[0] + across / slant),
                        @floor(ground[1] + along * slant),
                        .navy,
                    );
                } else pen.put(@floor(ground[0] + side * along), @floor(ground[1] + across), .navy);
            }
        }
    }
    layer.put(sorted, TellySeen.on_ground);
}
const slant = 0.6;

fn add_guest_shade(pen: Layer.Pen, ground: [2]f64, far: f64, player: *const Player) void {
    const degrees = Telly.way_of(player) * std.math.pi / 180.0;
    const side: f64 = if (player.dir == .left) -1 else 1;
    const half = far * 0.5 + 4;
    const cos = trig.cos(degrees);
    const sin = trig.sin(degrees);
    const reach: i32 = @intFromFloat(@ceil(far + 5));
    var y: i32 = -reach;
    while (y <= reach) : (y += 1) {
        var x: i32 = -reach;
        while (x <= reach) : (x += 1) {
            const across: f64 = @floatFromInt(x);
            const down = @as(f64, @floatFromInt(y)) / slant;
            const a = across * cos + down * sin;
            const b = down * cos - across * sin;
            if (a < 2) continue;
            const p = (a - far * 0.5) / half;
            const q = b / 4;
            if (p * p + q * q > 1) continue;
            pen.put(
                @floor(ground[0] + side * across),
                @floor(ground[1]) + @as(f64, @floatFromInt(y)),
                .navy,
            );
        }
    }
}

fn seen_of(game: *const @import("../../../Game.zig")) TellySeen {
    const feet = fixed.to_float(game.player.feet_middle());
    return .{
        .player = &game.player,
        .run = &game.runs.telly,
        .mobs = &game.mobs,
        .feet = feet,
        .key = feet[1],
        .cam = .{ feet[0] - 160, feet[1] - 90 },
        .tick = game.tick,
    };
}

test "telly drawn: each part keeps to its sprites, on every tick of every move, to every side" {
    const Game = @import("../../../Game.zig");
    const fight_form_zombie_telly = @import("../../../fight/form/zombie/telly.zig");
    var room: Sorted.Buffers(4000, 0) = .{};
    var most: struct { held: usize = 0, dark: usize = 0, band: usize = 0 } = .{};
    var layer: Layer = undefined;
    for (
        1..zombie_pack.levels + 1,
    ) |level| for (std.enums.values(@FieldType(Player, "dir"))) |dir| {
        var game = Game.init_plain();
        game.player.form = .zombie;
        game.skilltree.set_blade_level(.telly, @intCast(level));
        game.player.zombie.held.set = .telly;
        game.player.dir = dir;
        for ([_]@FieldType(
            Player,
            "move",
        ){ fight_form_zombie_telly.whirls, fight_form_zombie_telly.opens }) |move| {
            for (0..260) |tick| {
                const test_util = @import("../../../system/test_util.zig");
                game.step(test_util.press(
                    if (move == fight_form_zombie_telly.whirls) .attack else .heavy,
                ));
                if (tick % 3 != 0) continue;
                const seen = seen_of(&game);
                const view: View = .of(seen.player, seen.run, seen.feet, seen.key);
                const own = TellySeen.runs_of(add_glass, .{ &layer, seen, &view }, &room) +
                    TellySeen.runs_of(add_cable, .{ &layer, seen, &view }, &room) +
                    TellySeen.runs_of(add_guest, .{ &layer, seen, &view }, &room);
                most.held = @max(most.held, own);
                most.dark = @max(
                    most.dark,
                    TellySeen.runs_of(add_dark, .{ &layer, seen, &view }, &room),
                );
                const all = TellySeen.runs_of(add_held, .{seen}, &room);
                const rest = own + TellySeen.runs_of(add_dark, .{ &layer, seen, &view }, &room);
                most.band = @max(most.band, all - rest);
            }
            for (0..200) |tick| {
                game.step(.empty);
                if (tick % 5 != 0) continue;
                const seen = seen_of(&game);
                const view: View = .of(seen.player, seen.run, seen.feet, seen.key);
                most.dark = @max(
                    most.dark,
                    TellySeen.runs_of(add_dark, .{ &layer, seen, &view }, &room),
                );
            }
        }
    };
    var red = false;
    TellySeen.expect_most("held", most.held, held_most) catch {
        red = true;
    };
    TellySeen.expect_most("dark", most.dark, dark_most) catch {
        red = true;
    };
    TellySeen.expect_most("band", most.band, telly_band.most) catch {
        red = true;
    };
    try std.testing.expect(!red);
}
