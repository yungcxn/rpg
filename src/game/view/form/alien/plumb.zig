//! Plumb beside his trunk: his other pieces and the light between them, the stone and all it does

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const number = @import("../../../art/base/number.zig");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const plumb_pen = @import("../../../art/form/alien/plumb_pen.zig");
const alien_plumb_places = @import("../../../art/form/alien/plumb_places.zig");
const plumb_frames = @import("../../../art/form/alien/plumb_frames.zig");
const fight_form_alien_plumb = @import("../../../fight/form/alien/plumb.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_plumb = @import("../../../player/form/alien/plumb.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Player = @import("../../../Player.zig");
const Plumb = @import("../../../system/weapon/Plumb.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const blink = @import("../../blink.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = alien_pack.Tables;
const Stone = Plumb.Stone;

/// the most runs his own px come to (the test below), one wake, the air of the ring, the strokes of
/// the grass
const max_own = 900;
const max_wake = 90;
const max_air = 320;
const max_strokes = 600;
/// so many that fall tear the air, the rest fall unseen among them
const most_wakes = 12;
const max_runs = max_own + most_wakes * max_wake + max_air + max_strokes;
const max_pieces = 8;
pub const max_sprites = max_runs + max_pieces + 2 * Plumb.Pictures.room;
pub const max_ground = 500 + 2 * Plumb.Pictures.room;

const under_all = 100;
// round his feet's key, from the back: what hangs behind him, the light between his pieces, those
// by their order, the thread in his arm, what hangs before him
const key_behind = -0.09;
const key_glow = -0.06;
const key_piece = 0.005;
const key_tie = 0.05;
const key_before = 0.08;
// px down the picture from his feet on the stone stands before or behind him by where it is
const beside_him = 12;

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, look: GameView, cam: [2]f32) void {
    const player = &game.player;
    const plumb = &game.runs.plumb;
    const clock: u32 = @truncate(game.tick / 2);
    add_field(sorted, layer, game, cam, clock);
    if (player.drawn_id() != .alien or player.alien.held.set != .plumb) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const at = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    add_pieces(sorted, player, at, key);
    var own: Stone = undefined;
    // out of the seam he stands as nothing has moved him yet
    const stands = player.form != .alien or !plumb.stone.known;
    if (stands) still(&own, player);
    const drawn: Drawn = .{
        .stone = if (stands) &own else &plumb.stone,
        .frame = player_form_alien_plumb.places(player),
        .level = player_form_alien.level(player),
        .flip = player.dir == .left,
        .from_front = player.dir == .down,
        .at = .{ @floor(at[0] + 0.5), @floor(at[1] + 0.5) },
        .clock = clock,
        .slivers = if (stands) 0 else plumb.slivers,
        .lights = plumb.shines > 0,
        .squash = plumb.squash,
    };
    drawn.add(sorted, layer, cam, key);
    if (stands or player.mode != .attack or player.move != fight_form_alien_plumb.draws) return;
    layer.begin(cam);
    const pen: Moved = .{ .pen = layer.lit_pen(), .by = drawn.middle() };
    plumb_pen.spiral(pen, drawn.level, plumb.ring + 6, plumb.air, clock);
    layer.put(sorted, key + key_behind - 0.01);
}

fn still(stone: *Stone, player: *const Player) void {
    const now = player_form_alien.shown(player);
    stone.forget();
    stone.step(&.{
        .places = player_form_alien_plumb.places(player),
        .first = now.strip.first,
        .frame = now.at,
        .flip = player.dir == .left,
        .feet = .{ 0, 0 },
        .clock = 0,
    });
}

fn add_pieces(sorted: *Sorted, player: *const Player, at: [2]f32, key: f32) void {
    const now = player_form_alien.shown(player);
    const frame = now.frame();
    const figure = player_form_alien.body_of(now) orelse return;
    const pieces = Tables.pieces(frame);
    var own: f32 = 0;
    for (pieces, 0..) |piece, nth| if (piece.layer == figure.layer) {
        own = @floatFromInt(nth);
    };
    for (pieces, 0..) |piece, nth| {
        // the figure itself
        if (piece.layer == figure.layer) continue;
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, player.dir == .left);
        const over = @as(f32, @floatFromInt(nth)) - own;
        sorted.add_keyed(stored.aloft(drawn, frame.lift), key + over * key_piece);
    }
}

/// a pen of px round `by`, which lies on a whole px
const Moved = struct {
    pen: Layer.Pen,
    by: [2]f64,

    pub fn put(self: Moved, x: f64, y: f64, color: palette.Color) void {
        self.pen.put(self.by[0] + x, self.by[1] + y, color);
    }
};

// what burns by itself on the stone: the seam of the second, the violet of the third
fn burning(level: u2) []const palette.Color {
    return switch (level) {
        0 => unreachable,
        1 => &.{},
        2 => &.{.snow},
        3 => &.{ .pink, .peach },
    };
}

/// him without his pictures
const Drawn = struct {
    stone: *const Stone,
    frame: plumb_frames.Frame,
    level: u2,
    flip: bool,
    from_front: bool,
    /// his feet, whole px
    at: [2]f64,
    clock: u32,
    slivers: u8,
    lights: bool,
    squash: f64,

    fn ground(self: *const Drawn) [2]f64 {
        const way: f64 = if (self.flip) -1 else 1;
        const now = &self.stone.now;
        return .{
            self.at[0] + number.half_even(way * now.at[0]),
            self.at[1] + number.half_even(now.at[1]),
        };
    }

    fn middle(self: *const Drawn) [2]f64 {
        const under = self.ground();
        return .{ under[0], under[1] - number.half_even(self.stone.now.up) };
    }

    // drawn as if he faced right, turned over where he looks left
    fn pen(self: *const Drawn, from: Layer.Pen) Layer.Pen {
        var out = from;
        if (self.flip) out.mirror = self.at[0] - 0.5;
        return out;
    }

    fn round_feet(self: *const Drawn, layer: *Layer) Moved {
        return .{ .pen = self.pen(layer.lit_pen()), .by = self.at };
    }

    // light of its own: the night does not take it
    fn of_light(self: *const Drawn, layer: *Layer) Moved {
        return .{ .pen = self.pen(layer.pen()), .by = self.at };
    }

    fn add(self: *const Drawn, sorted: *Sorted, layer: *Layer, cam: [2]f32, key: f32) void {
        const own = self.frame.stone();
        const off = self.stone.now.at[1];
        const before = if (@abs(off) < beside_him) own.before else off > 0;
        const deep: f32 = if (@abs(off) < beside_him) 0 else @floatCast(off);

        layer.begin(cam);
        self.add_shade(layer);
        layer.put(sorted, cam[1] - under_all);

        layer.begin(cam);
        self.add_needles(layer, false);
        layer.put(sorted, key + key_behind);
        layer.begin(cam);
        for (self.frame.glows()) |*glow| plumb_pen.glow(
            self.of_light(layer),
            alien_plumb_places.tenths(glow.from),
            alien_plumb_places.tenths(glow.to),
            glow.out,
            self.clock,
        );
        layer.put(sorted, key + key_glow);
        layer.begin(cam);
        for (self.frame.ties()) |*tie| plumb_pen.tie(
            self.of_light(layer),
            alien_plumb_places.tenths(tie.from),
            alien_plumb_places.tenths(tie.to),
            self.clock,
        );
        layer.put(sorted, key + key_tie);
        layer.begin(cam);
        self.add_stone(layer);
        layer.put(sorted, key + deep + if (before) @as(f32, key_before) else key_behind);
        layer.begin(cam);
        self.add_needles(layer, true);
        layer.put(sorted, key + key_before + 0.005);
    }

    fn add_shade(self: *const Drawn, layer: *Layer) void {
        const under = self.ground();
        const now = &self.stone.now;
        const wide = plumb_pen.radius[self.level - 1] * 0.9 * (1 - @min(0.5, now.up / 90));
        const ink = layer.lit_pen();
        var y: f64 = -4;
        while (y <= 4) : (y += 1) {
            var x: f64 = -16;
            while (x <= 16) : (x += 1) {
                const across = x / wide;
                const down = y / (wide * 0.34);
                if (across * across + down * down > 1) continue;
                ink.shade(under[0] + x, under[1] + y);
            }
        }
        const load = @as(f64, @floatFromInt(self.slivers)) /
            @as(f64, @floatFromInt(plumb_pen.most_slivers[self.level - 1]));
        plumb_pen.grass(OnGrass{ .pen = ink, .by = under }, self.level, under[0], load, self.clock);
    }

    fn add_stone(self: *const Drawn, layer: *Layer) void {
        const level = self.level;
        const now = &self.stone.now;
        const own = self.frame.stone();
        const middle_px = [2]f64{ number.half_even(now.at[0]), number.half_even(now.at[1]) -
            number.half_even(now.up) };
        var pen_there = self.round_feet(layer);
        pen_there.pen = pen_there.pen.in_light(burning(level));
        const by = [2]f64{ self.at[0] + middle_px[0], self.at[1] + middle_px[1] };
        const at_stone: Moved = .{ .pen = pen_there.pen, .by = by };

        const hand = alien_plumb_places.tenths(own.hand);
        const turned = now.angle * std.math.pi / 180.0;
        const end = plumb_pen.radius[level - 1] - 1;
        const tied = [2]f64{
            now.at[0] - trig.cos(turned) * end,
            now.at[1] - now.up - trig.sin(turned) * end,
        };
        const held: Moved = .{ .pen = pen_there.pen, .by = .{
            self.at[0] + number.half_even(hand[0]), self.at[1] + number.half_even(hand[1]),
        } };
        plumb_pen.cord(
            held,
            level,
            .{ tied[0] - hand[0], tied[1] - hand[1] },
            alien_plumb_places.of(own.sag, 10),
            self.clock,
        );
        self.add_smear(at_stone);
        const empty = level == 3 and self.slivers == 0;
        if (empty) self.add_moons(at_stone, false);
        const breathes = if (level == 2)
            0.8 + 0.7 * trig.sin(@as(f64, @floatFromInt(self.clock)) * 0.11)
        else
            0;
        const squash = self.squash * alien_plumb_places.of(own.squash, 100);
        plumb_pen.stone(at_stone, level, .{
            .angle = now.angle,
            .clock = self.clock,
            .gap = now.gap + breathes,
            .squash = squash,
            .lights = self.lights or own.lights,
        });
        const most = plumb_pen.most_slivers[level - 1];
        const far = plumb_pen.sliver_far(level, now.gap);
        plumb_pen.slivers(at_stone, level, self.clock, self.slivers, most, far);
        if (empty) self.add_moons(at_stone, true);
    }

    fn add_moons(self: *const Drawn, pen_there: Moved, before: bool) void {
        for (0..3) |nth| {
            const now = plumb_pen.moon_at(nth, self.clock);
            if (now.before != before) continue;
            plumb_pen.chip(Moved{ .pen = pen_there.pen, .by = .{
                pen_there.by[0] + number.half_even(now.at[0]),
                pen_there.by[1] + number.half_even(now.at[1]),
            } }, nth);
        }
    }

    fn add_smear(self: *const Drawn, pen_there: Moved) void {
        const count = self.stone.trailing;
        if (count < 2 or !self.frame.stone().swings) return;
        const trail = self.stone.trail[Stone.trail_most - count ..];
        const last = trail[count - 1];
        const way: f64 = if (self.flip) -1 else 1;
        var places: [Stone.trail_most][2]f64 = undefined;
        for (places[0..count], trail) |*place, was| {
            place.* = .{ way * (was[0] - last[0]), was[1] - last[1] };
        }
        plumb_pen.smear(pen_there, self.level, places[0..count]);
    }

    fn add_needles(self: *const Drawn, layer: *Layer, before: bool) void {
        const needles = self.frame.needles();
        const lit = self.round_feet(layer);
        const light = self.of_light(layer);
        for (needles, self.stone.needles[0..needles.len], 0..) |*own, *now, nth| {
            const at = [2]f64{ @floor(now.at[0]), @floor(now.at[1]) };
            const by = [2]f64{ self.at[0] + at[0], self.at[1] + at[1] };
            const long = alien_plumb_places.of(own.long, 10);
            const spin = alien_plumb_places.of(own.spin, 10);
            const way: f64 = if (nth % 2 == 1) 1 else -1;
            const ring: Moved = .{ .pen = light.pen, .by = by };
            if (!before) plumb_pen.ring(ring, now.angle, long, spin, way, false);
            // seen from the front they hang behind him
            if (before == (own.before or !self.from_front)) {
                const there: Moved = .{ .pen = lit.pen, .by = by };
                if (own.streaks) self.add_streak(there, nth, at);
                const broad = alien_plumb_places.of(own.broad, 10);
                const part = [2]f64{ now.at[0] - at[0], now.at[1] - at[1] };
                plumb_pen.needle(there, now.angle, long, broad, part);
            }
            if (before) plumb_pen.ring(ring, now.angle, long, spin, way, true);
        }
    }

    fn add_streak(self: *const Drawn, pen_there: Moved, nth: usize, at: [2]f64) void {
        var places = self.stone.streaks[nth];
        for (&places) |*place| place.* = .{ place[0] - at[0], place[1] - at[1] };
        plumb_pen.streak(pen_there, &places, @intCast(nth));
    }
};

/// a pen round `by` for what only grass does
const OnGrass = struct {
    pen: Layer.Pen,
    by: [2]f64,

    pub fn put(self: OnGrass, x: f64, y: f64, color: palette.Color) void {
        const at = [2]f64{ self.by[0] + x, self.by[1] + y };
        if (bare_ground.grows(at)) self.pen.put(at[0], at[1], palette.on_lawn[@backingInt(color)]);
    }
};

/// what is in the world: he may have another weapon in his hands by then
fn add_field(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    cam: [2]f32,
    clock: u32,
) void {
    const plumb = &game.runs.plumb;
    if (!plumb.awake) return;
    for (&plumb.pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        for (Tables.pieces(frame)) |piece| {
            const at = [2]f32{ @round(picture.at[0]), @round(picture.at[1]) };
            const up = [2]f32{ at[0], at[1] - @round(picture.up) };
            const drawn = stored.standing(up, @intCast(piece.body), piece.foot, picture.flip);
            if (picture.lies) {
                sorted.add_ground(cell.of_earth(cell.flat(drawn)));
            } else sorted.add_keyed(cell.unlit(drawn), at[1] + key_bias.shot);
        }
    }
    const level = game.player.gain + 1;
    add_wakes(sorted, layer, game, cam, clock, level);
    if (!plumb.stone.known) return;
    const down = plumb.down(&game.player);
    add_strokes(sorted, layer, plumb, down, cam, clock, level);
    add_taken(sorted, layer, plumb, down, cam, level);
}

// the torn air behind those that fall
fn add_wakes(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    cam: [2]f32,
    clock: u32,
    level: u2,
) void {
    const foes = &game.runs.plumb.foes;
    if (foes.all.count() == 0) return;
    layer.begin(cam);
    var lowest: f32 = 0;
    var left: usize = most_wakes;
    var each = foes.all.iterator(.{});
    while (each.next()) |i| {
        const goes = foes.goes[i];
        if (goes[0] * goes[0] + goes[1] * goes[1] < 2.4 * 2.4) continue;
        if (left == 0) break;
        left -= 1;
        const ground = fixed.to_float(game.mobs.feet(i));
        lowest = @max(lowest, ground[1]);
        const high = Plumb.Foes.high(&game.mobs, i);
        const up = game.statuses.lift.height(.mob(i)) + high;
        plumb_pen.wake(
            Moved{ .pen = layer.lit_pen(), .by = .{ @round(ground[0]), @round(ground[1]) } },
            level,
            .{ goes[0], goes[1] },
            high,
            up,
            clock,
            @floatFromInt(i % 6),
        );
    }
    layer.put(sorted, lowest - 0.4);
}

// the grass says where down is
fn add_strokes(
    sorted: *Sorted,
    layer: *Layer,
    plumb: *const Plumb,
    down: Plumb.Foes.Down,
    cam: [2]f32,
    clock: u32,
    level: u2,
) void {
    if (plumb.pulls < 0.06) return;
    const at = [2]f64{ @round(down.at[0]), @round(down.at[1]) };
    layer.begin(cam);
    const field = plumb_pen.field;
    const left = @floor((at[0] - strokes_from) / field[0]) * field[0];
    const top = @floor((at[1] - strokes_from / 2.2) / field[1]) * field[1];
    const now = @as(f64, @floatFromInt(clock)) * 0.045;
    var y = top;
    while (y < at[1] + strokes_from / 2.2) : (y += field[1]) {
        var x = left;
        while (x < at[0] + strokes_from) : (x += field[0]) plumb_pen.strokes(
            OnGrass{ .pen = layer.lit_pen(), .by = .{ x, y } },
            level,
            plumb.pulls,
            now,
            .{ at[0] - x, at[1] - y },
            strokes_from,
        );
    }
    layer.put(sorted, cam[1] - under_all);
}
const strokes_from: f64 = 74;

// shadows and what lies loose, on their way into the stone
fn add_taken(
    sorted: *Sorted,
    layer: *Layer,
    plumb: *const Plumb,
    down: Plumb.Foes.Down,
    cam: [2]f32,
    level: u2,
) void {
    layer.begin(cam);
    const middle = [2]f64{ @round(down.at[0]), @round(down.at[1] - down.up) };
    var lowest = down.at[1];
    for (&plumb.steals) |*steal| {
        if (!steal.live) continue;
        const from = [2]f64{ @round(steal.from[0]), @round(steal.from[1]) };
        lowest = @max(lowest, steal.from[1]);
        const to = [2]f64{ middle[0] - from[0], middle[1] - from[1] };
        const pen: Moved = .{ .pen = layer.lit_pen(), .by = from };
        plumb_pen.steal(pen, level, to, steal.age / 2);
    }
    layer.put(sorted, lowest + key_bias.shot);
    layer.begin(cam);
    for (&plumb.drawn_up) |*drawn| {
        if (!drawn.live or bare_ground.is_wet(.{ drawn.from[0], drawn.from[1] })) continue;
        const share = @as(f64, @floatFromInt(drawn.age)) / Plumb.Drawn.life;
        const gone = number.power(2.4, share);
        const sways = 1.2 * trig.sin(@as(f64, @floatFromInt(drawn.age)) * 0.1 +
            @as(f64, @floatFromInt(drawn.seed)));
        const x = drawn.from[0] + sways;
        const y = drawn.from[1] - 6 * share;
        const at = [2]f64{ x + (middle[0] - x) * gone, y + (middle[1] - y) * gone };
        add_loose(layer, drawn, .{ number.half_even(at[0]), number.half_even(at[1]) }, share);
    }
    layer.put(sorted, down.at[1] + key_behind - 0.02);
}

fn add_loose(layer: *Layer, drawn: *const Plumb.Drawn, at: [2]f64, share: f64) void {
    const from = [2]f64{ drawn.from[0], drawn.from[1] };
    var ground = bare_ground.on(layer.lit_pen(), from);
    if (ground.remap == null) ground.remap = &palette.on_lawn;
    const pen: Moved = .{ .pen = ground, .by = at };
    const turns = drawn.age / 8 +% drawn.seed;
    const near = share > 0.84;
    switch (drawn.kind) {
        .dust => pen.put(0, 0, if (drawn.seed % 2 == 0) .sand else .rust),
        .blade => for (0..if (near) 2 else 4) |i| {
            const leans: f64 = @floatFromInt(@as(i32, turns % 3) - 1);
            const along: f64 = @floatFromInt(i);
            const tip = i == 0 and turns % 5 == 0;
            const y = number.half_even((along - 1.5) * leans * 0.7);
            pen.put(along, y, if (tip) .sand else .green);
        },
        .grit => {
            pen.put(0, 0, .snow);
            pen.put(1, 0, if (near) .snow else .sky);
            if (!near) pen.put(0, 1, .sky);
        },
        .pebble => if (near) {
            pen.put(0, 0, .pink);
            pen.put(1, 0, .peach);
        } else plumb_pen.chip(pen, drawn.seed % 3),
        .clod => if (near) {
            pen.put(0, 0, .pink);
            pen.put(1, 1, .purple);
        } else {
            for ([_]f64{ 0, 1 }) |x| pen.put(x, 0, .green);
            pen.put(0, 1, .rust);
            for ([_][2]f64{ .{ 1, 1 }, .{ 2, 1 }, .{ 1, 2 } }) |px| pen.put(px[0], px[1], .wine);
        },
    }
}

test "plumb: his stone and splinters in every frame of every move keep to their sprites" {
    const t = std.testing;
    const Strips = fight_form_alien_plumb.Strips;
    var most: usize = 0;
    for (std.enums.values(Strips.Move)) |move| for (1..alien_pack.levels + 1) |worn| {
        const level: u2 = @intCast(worn);
        for (std.enums.values(@import("form_pack").Facing)) |facing| {
            const strip = Strips.strip(move, level, facing);
            var stone: Stone = .{};
            for (0..strip.count) |at| {
                const frame = plumb_frames.frame(move, level, facing, at);
                for (0..2) |half| stone.step(&.{
                    .places = frame,
                    .first = strip.first,
                    .frame = @intCast(at),
                    .flip = false,
                    .feet = .{ 160, 120 },
                    .clock = @intCast(2 * at + half),
                });
                const drawn: Drawn = .{
                    .stone = &stone,
                    .frame = frame,
                    .level = level,
                    .flip = false,
                    .from_front = facing == .down,
                    .at = .{ 160, 120 },
                    .clock = @intCast(at),
                    .slivers = plumb_pen.most_slivers[level - 1],
                    .lights = false,
                    .squash = 1,
                };
                var buffers: Sorted.Buffers(max_own + 1, max_ground) = .{};
                var sorted = buffers.sorted();
                var layer: Layer = undefined;
                drawn.add(&sorted, &layer, .{ 0, 0 }, 120);
                try t.expect(sorted.n > 40);
                most = @max(most, sorted.n);
            }
        }
    };
    if (most > max_own or most * 5 < max_own * 4) {
        std.debug.print("he comes to {d} runs\n", .{most});
        return error.PlumbSprites;
    }
}
