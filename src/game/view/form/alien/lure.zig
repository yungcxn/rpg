//! the Lure beside his body: lamps on his crest and in the land, their smears, grass lit by them

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const trig = @import("engine:trig.zig");
const fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const AlienShape = @import("../../../art/form/alien/Shape.zig");
const Comet = @import("../../../art/form/alien/lure/Comet.zig");
const Coat = @import("../../../art/form/alien/lure/Coat.zig");
const Mask = @import("../../../art/form/alien/Mask.zig");
const lamplight = @import("../../../art/form/alien/lure/lamplight.zig");
const great_lamp = @import("../../../art/form/alien/lure/great_lamp.zig");
const fight_form_alien_lure = @import("../../../fight/form/alien/lure.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Lure = @import("../../../system/weapon/Lure.zig");
const small_life = @import("lure/small_life.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const blink = @import("../../blink.zig");

const Tables = alien_pack.Tables;
const Him = fight_form_alien_lure.Strips;
const Fx = Lure.Pictures.Fx;
const Lamp = Lure.Lamps.Lamp;
const levels = alien_pack.levels;

/// runs of one smear, of the lit grass under all of them (the test below)
const max_smear = 170;
const max_grass = 260;
const max_things = 6 * Lure.Lamps.most + 2 * Lure.Pictures.room + Lure.Shards.most;
/// runs of the turf's waves, parts of the beast and of its scars
const max_waves = 900;
const max_beast = 12;
/// runs of the coat, of the great lamp and its tail
const max_coat = 420;
const max_sun = 160;
const max_scars = 9;
pub const max_sprites = Lure.Lamps.most * (max_smear + 2 * 20) + max_grass + max_things +
    max_waves + max_beast + max_coat + max_sun + small_life.max_sprites;
pub const max_ground = Lure.Lamps.most + 2 * Lure.Pictures.room + max_beast + max_scars;

/// px over the view: under all that stands
const under_all = 100;
const key_behind = -0.07;
const key_lamp = 0.002;
/// a lamp in the air flies before who stands at its height
const key_flies = 7;

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, look: GameView, cam: [2]f32) void {
    add_field(sorted, layer, game, cam);
    const player = &game.player;
    if (player.drawn_id() != .alien or player.alien.held.set != .lure) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const at = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    const now = player_form_alien.shown(player);
    const frame = now.frame();
    const clock: u32 = @truncate(game.tick);
    for (game.runs.lure.lamps.all[0..now.level], 0..) |*lamp, j| add_on_crest(sorted, .{
        .lamp = lamp,
        .j = j,
        .shown = now,
        .frame = frame,
        .at = at,
        .flip = player.dir == .left,
        .clock = clock,
        .key = key,
    });
    if (player.mode == .idle) for (game.runs.lure.lamps.all[0..now.level], 0..) |*lamp, j| {
        if (lamp.is_out()) continue;
        const hangs = crest(game, j) orelse continue;
        small_life.add(sorted, layer, .{
            .j = j,
            .at = .{ at[0] + hangs[0], at[1] },
            .up = -hangs[1],
            .key = key,
        }, now.level, clock / 2, cam);
    };
    add_coat(sorted, layer, &game.runs.lure, .{
        .shown = now,
        .at = at,
        .flip = player.dir == .left,
        .clock = clock,
        .key = key,
        .cam = cam,
    });
}

const Worn = struct {
    shown: player_form_alien.Shown,
    at: [2]f32,
    flip: bool,
    clock: u32,
    key: f32,
    cam: [2]f32,
};
/// skins under which none is seen
const least_coat = 0.2;
const hot_for = 10;

// the skins of light round him, or as they run up him
fn add_coat(sorted: *Sorted, layer: *Layer, lure: *const Lure, own: Worn) void {
    const level = own.shown.level;
    const climbs = lure.climbs < Lure.climb_ticks(level) * 11 / 10;
    if (!climbs and lure.coat < least_coat) return;
    // both set in place: a default would copy 100 KB
    var mask: Mask = undefined;
    mask.begin();
    take_him(&mask, lure, own.shown);
    var coat: Coat = undefined;
    var shape: AlienShape = undefined;
    shape.clear();
    const skins: Coat.Skins = .{
        .level = level,
        .worn = if (climbs) @floatFromInt(level) else lure.coat,
        .clock = @intCast(own.clock / 2),
        .hot = !climbs and lure.coat_hot < hot_for,
    };
    if (climbs) {
        const gone = px(lure.climbs) / px(Lure.climb_ticks(level));
        coat.climb(skins, gone, &mask, &shape);
    } else coat.draw(skins, &mask, &shape);
    layer.begin(own.cam);
    var pen = layer.pen();
    const foot = [2]f32{ @round(own.at[0]), @round(own.at[1]) - px(own.shown.frame().lift) };
    if (own.flip) pen.mirror = foot[0] - 0.5;
    var each = shape.drawn();
    while (each.next()) |dot| pen.put(foot[0] + px(dot.x), foot[1] + px(dot.y), dot.color);
    layer.put(sorted, own.key + key_behind);
}

/// him with the lamps that are on his crest
pub fn take_him(mask: *Mask, lure: *const Lure, shown: player_form_alien.Shown) void {
    const frame = shown.frame();
    for (Tables.pieces(frame)) |piece| mask.take(piece, .{ 0, 0 });
    for (lure.lamps.all[0..shown.level], 0..) |*lamp, j| {
        if (lamp.is_out()) continue;
        const hangs = Him.mark(frame, lamp_marks[j]) orelse continue;
        const strip = Fx.strip(lamp_strips[j], shown.level, shown.facing);
        for (Tables.pieces(&Tables.frames[strip.first])) |piece| {
            mask.take(piece, .{ hangs[0], hangs[1] });
        }
    }
}

/// the shut lid in the place of lamp `j`
pub fn lid(j: usize, shown: player_form_alien.Shown) ?*const Tables.Frame {
    const strip = Fx.strip(lid_strips[j], shown.level, shown.facing);
    return if (strip.count > 0) &Tables.frames[strip.first] else null;
}

/// the middle of his lamps' places, px round his feet
pub fn brow(shown: player_form_alien.Shown) ?[2]i32 {
    var sum = [2]i32{ 0, 0 };
    for (seat_marks[0..shown.level]) |mark| {
        const seat = Him.mark(shown.frame(), mark) orelse return null;
        for (&sum, seat) |*all, own| all.* += own;
    }
    return switch (shown.level) {
        0 => null,
        inline else => |level| .{ @divFloor(sum[0], level), @divFloor(sum[1], level) },
    };
}

// the great lamp: in his hand, in the air with its light torn off it, on the land
fn add_sun(sorted: *Sorted, layer: *Layer, own: *const Lure.Sun, cam: [2]f32, clock: u32) void {
    const frame = own.frame() orelse return;
    const at = [2]f32{ @round(own.at[0]), @round(own.at[1] - own.up) };
    const key = own.at[1] + key_flies + 1;
    // on the land its middle is the spot it stands on
    const on_land = own.part != .grows and own.part != .flies;
    add_pieces(sorted, frame, if (on_land) .{ at[0], @round(own.at[1]) } else at, own.flip, key);
    if (!own.tears()) return;
    var places: [great_lamp.places][2]f64 = undefined;
    for (&places, own.past) |*to, from| to.* = .{ from[0], from[1] };
    var shape: AlienShape = undefined;
    shape.clear();
    const radius = Lure.Sun.radius[own.level - 1];
    great_lamp.tail(own.level, radius, &places, own.up, @intCast(clock), &shape);
    layer.begin(cam);
    const pen = layer.pen();
    var each = shape.drawn();
    while (each.next()) |dot| pen.put(at[0] + px(dot.x), at[1] + px(dot.y), dot.color);
    layer.put(sorted, key - 0.1);
}

const OnCrest = struct {
    lamp: *const Lamp,
    j: usize,
    shown: player_form_alien.Shown,
    frame: *const Tables.Frame,
    at: [2]f32,
    flip: bool,
    clock: u32,
    key: f32,
};

const lamp_strips = [levels]Fx.Move{ .lamp1, .lamp2, .lamp3 };
const lit_strips = [levels]Fx.Move{ .flick1, .flick2, .flick3 };
const lid_strips = [levels]Fx.Move{ .lid1, .lid2, .lid3 };
const lamp_marks = [levels]Him.Mark{ .lamp1, .lamp2, .lamp3 };
const seat_marks = [levels]Him.Mark{ .seat1, .seat2, .seat3 };
/// px a lamp lags behind its place before the shut lid is seen there
const seat_bare = 5;

fn add_on_crest(sorted: *Sorted, own: OnCrest) void {
    const hangs = Him.mark(own.frame, lamp_marks[own.j]) orelse return;
    const seat = Him.mark(own.frame, seat_marks[own.j]) orelse hangs;
    const lags = trig.hypot(px(hangs[0]) - px(seat[0]), px(hangs[1]) - px(seat[1])) > seat_bare;
    const level = own.shown.level;
    if (own.lamp.is_out() or lags) {
        if (lid(own.j, own.shown)) |shut| add_at_mark(sorted, own, shut, seat, false);
    }
    if (!own.lamp.is_out()) {
        const lit = Fx.strip(lit_strips[own.j], level, own.shown.facing);
        const since = @as(usize, own.lamp.lit) / 2;
        const frame = if (since < lit.count)
            &Tables.frames[lit.first + since]
        else
            turning(lamp_strips[own.j], level, own.shown.facing, own.clock);
        add_at_mark(sorted, own, frame, hangs, true);
    }
    const birth = Fx.strip(.birth, level, own.shown.facing);
    const torn = @as(usize, own.lamp.torn) / 2;
    if (torn >= birth.count) return;
    add_at_mark(sorted, own, &Tables.frames[birth.first + torn], hangs, true);
}

fn add_at_mark(
    sorted: *Sorted,
    own: OnCrest,
    frame: *const Tables.Frame,
    mark: [2]i8,
    burns: bool,
) void {
    const x = px(mark[0]);
    const at = [2]f32{ own.at[0] + if (own.flip) -x else x, own.at[1] + px(mark[1]) };
    for (Tables.pieces(frame)) |piece| {
        const drawn = stored.aloft(
            stored.standing(at, @intCast(piece.body), piece.foot, own.flip),
            own.frame.lift,
        );
        const part: Fx.Layer = @fromBackingInt(@intCast(piece.layer));
        const nudge: f32 = if (part == .ubirth) key_behind else key_lamp;
        sorted.add_keyed(if (burns) cell.unlit(drawn) else drawn, own.key + nudge);
    }
}

/// px round his feet where lamp `j` hangs on him as he is drawn now
pub fn crest(game: *const Game, j: usize) ?[2]f32 {
    const player = &game.player;
    const frame = player_form_alien.shown(player).frame();
    const hangs = Him.mark(frame, lamp_marks[j]) orelse return null;
    const x = px(hangs[0]);
    return .{ if (player.dir == .left) -x else x, px(hangs[1]) };
}

// the frame of a strip that goes round and round at tick `clock`
fn turning(move: Fx.Move, level: u2, facing: form_pack.Facing, clock: u32) *const Tables.Frame {
    const strip = Fx.strip(move, level, facing);
    const tick = round_of(clock, Fx.ticks(move, level, facing));
    return &Tables.frames[strip.first + Tables.frame_at(strip, tick)];
}

// `clock` round and round through `whole`: floats, no runtime integer divide
fn round_of(clock: u32, round: u32) u32 {
    const ticks: f64 = @floatFromInt(clock);
    const long: f64 = @floatFromInt(round);
    return @intFromFloat(ticks - @floor(ticks / long) * long);
}

/// what is out in the land: he may have another weapon in his hands by then
fn add_field(sorted: *Sorted, layer: *Layer, game: *const Game, cam: [2]f32) void {
    const lure = &game.runs.lure;
    if (!lure.awake) return;
    const level: u2 = @max(1, @min(levels, game.player.alien.held.levels.get(.lure)));
    const clock: u32 = @truncate(game.tick / 2);
    const shines = lure.sun.part != .none;
    const coated = lure.coat >= least_coat and game.player.alien.held.set == .lure;
    var any = shines or coated;
    for (&lure.lamps.all) |*lamp| any = any or in_land(lamp);
    if (any) {
        layer.begin(cam);
        for (&lure.lamps.all) |*lamp| if (in_land(lamp)) lights_grass(layer, lamp, level, clock);
        const lit = OnGrass{ .pen = layer.pen() };
        if (shines) lamplight.grass(level, .{
            whole(lure.sun.at[0]), whole(lure.sun.at[1] + 2),
        }, sun_lit, 0.5, lit);
        const feet = fixed.to_float(game.player.feet_middle());
        if (coated) lamplight.grass(level, .{
            whole(feet[0]), whole(feet[1] + 1),
        }, 14 + whole(4 * lure.coat), 0.5, lit);
        layer.put(sorted, cam[1] - under_all);
    }
    for (&lure.lamps.all, 0..) |*lamp, j| if (in_land(lamp)) {
        add_lamp(sorted, layer, game, cam, j, level, clock);
    };
    add_sun(sorted, layer, &lure.sun, cam, clock);
    add_beast(sorted, &lure.beast);
    add_waves(sorted, layer, &lure.waves, cam);
    for (&lure.pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        add_picture(sorted, frame, picture);
    }
    for (&lure.shards.all) |*shard| {
        const frame = shard.frame() orelse continue;
        const at = [2]f32{ @round(shard.at[0]), @round(shard.at[1] - shard.up) };
        add_pieces(sorted, frame, at, shard.flip(), shard.at[1] + key_flies);
    }
}

fn add_beast(sorted: *Sorted, beast: *const Lure.Beast) void {
    for (&beast.scars) |*scar| if (scar.frame()) |frame| {
        add_deep(sorted, frame, scar.at, scar.flip);
    };
    if (beast.frame()) |frame| add_deep(sorted, frame, beast.at, beast.flip);
}

/// px it stands behind and before whom it has in its mouth
const key_throat = -13;
const key_jaw = 13;

fn add_deep(sorted: *Sorted, frame: *const Tables.Frame, spot: [2]f32, flip: bool) void {
    const at = [2]f32{ @round(spot[0]), @round(spot[1]) };
    const bare = bare_ground.is_bare(.{ at[0], at[1] });
    for (Tables.pieces(frame), 0..) |piece, nth| {
        const own = if (bare) piece.on_bare_ground() else piece;
        const drawn = stored.standing(at, @intCast(own.body), own.foot, flip);
        const part: Lure.Beast.Fx.Layer = @fromBackingInt(@intCast(piece.layer));
        const nudge: f32 = switch (part) {
            .uground, .ugroundx, .uflat, .uflatx => {
                sorted.add_ground(cell.of_earth(cell.flat(drawn)));
                continue;
            },
            .uveins, .uveinsx, .uveinsy, .uveinsxy => {
                sorted.add_ground(cell.flat(cell.unlit(drawn)));
                continue;
            },
            .uback, .ubackx => key_throat,
            .body, .bodyx, .bodyy, .bodyxy => key_jaw,
            .lip, .lipx => {
                sorted.add_keyed(cell.of_earth(drawn), at[1] + key_jaw + 1 + nth_key(nth));
                continue;
            },
        };
        // the parts of one picture in their order
        sorted.add_keyed(drawn, at[1] + nudge + nth_key(nth));
    }
}
fn nth_key(nth: usize) f32 {
    return 0.01 * @as(f32, @floatFromInt(nth));
}

fn add_waves(sorted: *Sorted, layer: *Layer, waves: *const Lure.Waves, cam: [2]f32) void {
    for (&waves.all) |*ring| {
        const share = ring.gone() orelse continue;
        layer.begin(cam);
        layer.is_earth = true;
        const at = [2]f64{ @round(ring.at[0]), @round(ring.at[1]) };
        ring.wave.draw(share, Rolling{ .pen = bare_ground.on(layer.lit_pen(), at), .at = at });
        layer.put(sorted, cam[1] - under_all + 1);
    }
}

const Rolling = struct {
    pen: Layer.Pen,
    at: [2]f64,

    pub fn put(self: Rolling, x: f64, y: f64, color: palette.Color) void {
        self.pen.put(self.at[0] + x, self.at[1] + y, color);
    }
};

fn in_land(lamp: *const Lamp) bool {
    return lamp.lures() or lamp.flies();
}

/// px round the great lamp and round a small one the tufts stand lit
const sun_lit = 22;
const lit_px = [levels]i32{ 11, 14, 16 };

fn lights_grass(layer: *Layer, lamp: *const Lamp, level: u2, clock: u32) void {
    const at = [2]i32{ whole(lamp.at[0]), whole(lamp.at[1] + 2) };
    const beats: f64 = @max(0, trig.sin(@as(f64, @floatFromInt(clock)) * 0.17));
    const beat = beats * beats * beats * beats;
    // its own shadow, small and right under it
    const shade = layer.pen();
    for ([_]i32{ 0, 1 }) |down| {
        const half = 4 - down;
        var x = -half;
        while (x <= half) : (x += 1) shade.shade(
            @floatFromInt(at[0] + x),
            @floatFromInt(at[1] - 2 + down),
        );
    }
    lamplight.grass(level, at, lit_px[level - 1], beat, OnGrass{ .pen = layer.pen() });
}

/// a pen that draws where grass grows alone
const OnGrass = struct {
    pen: Layer.Pen,

    pub fn put(self: OnGrass, x: f64, y: f64, color: palette.Color) void {
        if (bare_ground.grows(.{ x, y })) self.pen.put(x, y, color);
    }
};

/// px of its way a smear is at most: flying, one of several, led
const smear_px = [levels]f64{ 25, 27, 30 };
const thin_px = 21;
const led_px = [levels]f64{ 30, 25, 25 };
const home_longer = 1.4;
/// ticks it runs in to nothing at its goal
const runs_in = 6;

fn add_lamp(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    cam: [2]f32,
    j: usize,
    level: u2,
    clock: u32,
) void {
    const lamp = &game.runs.lure.lamps.all[j];
    const at = [2]f32{ @round(lamp.at[0]), @round(lamp.at[1] - lamp.up) };
    const key = lamp.at[1] + key_flies;
    add_smear(sorted, layer, game, cam, lamp, level, clock, at, key - 0.1);
    if (lamp.lures()) glows(sorted, lamp, level, clock);
    if (lamp.lures()) small_life.add(sorted, layer, .{
        .j = j,
        .at = lamp.at,
        .up = lamp.up,
        .key = key,
    }, level, clock, cam);
    const drives = lamp.strikes();
    if (lamp.flies() or drives) {
        const way = lamp.heading();
        return add_eye(sorted, eye_of(lamp, drives), level, way, at, key);
    }
    if (lamp.state == .rest and lamp.ticks < runs_in) {
        return add_eye(sorted, .small86, level, .{ lamp.flight.side, 0 }, at, key);
    }
    const own = clock + 7 * @as(u32, @intCast(j));
    const flip = lamp.flight.side < 0;
    add_pieces(sorted, turning(.lick, level, .right, 2 * own), at, flip, key - 0.05);
    add_pieces(sorted, looks(game, lamp, level, own), at, false, key);
}

fn eye_of(lamp: *const Lamp, drives: bool) Fx.Move {
    if (drives and lamp.state == .led) return .led;
    const left = lamp.flight.ticks -| lamp.ticks;
    return switch (@min(lamp.ticks, left) / 2) {
        0 => if (lamp.ticks < left) .small62 else .small86,
        1 => .small74,
        2 => if (lamp.ticks < left) .small86 else .fly,
        else => .fly,
    };
}

// where the slit looks: after the nearest foe; it blinks every while, a stare between
fn looks(game: *const Game, lamp: *const Lamp, level: u2, clock: u32) *const Tables.Frame {
    const beat = round_of(clock, 38);
    const move: Fx.Move = switch (beat) {
        18 => return &Tables.frames[Fx.strip(.look10, level, .right).first],
        17, 19 => .look70,
        29...38 => .look100,
        else => .look86,
    };
    var least: f64 = 90;
    var off = [2]f32{ 0, 0 };
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i)) continue;
        const middle = fixed.to_float(game.mobs.middle(i));
        const way = [2]f32{ middle[0] - lamp.at[0], middle[1] - lamp.at[1] + lamp.up };
        const far = trig.hypot(way[0], way[1]);
        if (far >= least) continue;
        least = far;
        const long: f32 = @floatCast(@max(4, far));
        off = .{ way[0] / long, way[1] / long };
    }
    const column: usize = @intFromFloat(@round(off[0] * 2) + 2);
    const row: usize = @intFromFloat(@round(off[1]) + 1);
    return &Tables.frames[Fx.strip(move, level, .right).first + row * 5 + column];
}

// the flicker of its light on the ground right under it
fn glows(sorted: *Sorted, lamp: *const Lamp, level: u2, clock: u32) void {
    const at = [2]f32{ @round(lamp.at[0]), @round(lamp.at[1]) };
    for (Tables.pieces(turning(.glow, level, .right, 2 * clock))) |piece| {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, false);
        sorted.add_ground(cell.flat(cell.unlit(drawn)));
    }
}

/// degrees up from level the pictures of an eye in flight are drawn at (lurefx_moves.py FLY, FEW)
const fly_angles = [_]f32{
    -90, -78, -66, -54, -42, -36, -30, -24, -18, -12, -6, 0,
    6,   12,  18,  24,  30,  36,  42,  54,  66,  78,  90,
};
const few_angles = [_]f32{ -90, -66, -42, -28, -14, 0, 14, 28, 42, 66, 90 };
/// it never lies steeper than this over its smear
const steepest = 42;

fn add_eye(
    sorted: *Sorted,
    move: Fx.Move,
    level: u2,
    way: [2]f32,
    at: [2]f32,
    key: f32,
) void {
    const steep = trig.atan2(way[1], @abs(way[0])) / (std.math.pi / 180.0);
    const angle: f32 = @floatCast(std.math.clamp(steep, -steepest, steepest));
    const whole_eye = move == .fly or move == .led;
    const angles: []const f32 = if (whole_eye) &fly_angles else &few_angles;
    var best: usize = 0;
    for (angles, 0..) |own, n| if (@abs(own - angle) < @abs(angles[best] - angle)) {
        best = n;
    };
    const frame = &Tables.frames[Fx.strip(move, level, .right).first + best];
    add_pieces(sorted, frame, at, way[0] < 0, key);
}

fn add_smear(
    sorted: *Sorted,
    layer: *Layer,
    game: *const Game,
    cam: [2]f32,
    lamp: *const Lamp,
    level: u2,
    clock: u32,
    at: [2]f32,
    key: f32,
) void {
    const led = lamp.state == .led;
    const thin = !led and game.runs.lure.lamps.are_many();
    const long = switch (lamp.state) {
        .home, .hid => return,
        .led => led_px[level - 1],
        .out => if (thin) thin_px else smear_px[level - 1],
        .back => home_longer * if (thin) thin_px else smear_px[level - 1],
        .rest => if (lamp.ticks < runs_in)
            smear_px[level - 1] * (1 - @as(f64, @floatFromInt(lamp.ticks)) / runs_in)
        else
            return,
    };
    if (lamp.known < 2) return;
    var places: [Lamp.places][2]f64 = undefined;
    const known = places[0..lamp.known];
    for (known, lamp.past[0..lamp.known]) |*to, from| to.* = .{ from[0], from[1] };
    var room: [Comet.most][2]f64 = undefined;
    const way = Comet.resampled(known, long, &room);
    if (way.len <= Comet.least) return;
    var shape: AlienShape = undefined;
    shape.clear();
    const comet: Comet = .{
        .way = way,
        .level = level,
        .clock = @intCast(clock),
        .thin = thin,
        .led = led,
    };
    comet.draw(&shape);
    layer.begin(cam);
    const pen = layer.pen();
    var each = shape.drawn();
    while (each.next()) |own| pen.put(at[0] + px(own.x), at[1] + px(own.y), own.color);
    layer.put(sorted, key);
}

fn add_picture(
    sorted: *Sorted,
    frame: *const Tables.Frame,
    picture: *const Lure.Pictures.Picture,
) void {
    const at = [2]f32{ @round(picture.at[0]), @round(picture.at[1] - picture.up) };
    for (Tables.pieces(frame)) |piece| {
        const own = if (bare_ground.is_bare(.{ picture.at[0], picture.at[1] }))
            piece.on_bare_ground()
        else
            piece;
        const drawn = cell.unlit(stored.standing(at, @intCast(own.body), own.foot, picture.flip));
        const part: Fx.Layer = @fromBackingInt(@intCast(piece.layer));
        const lies = picture.lies or part == .uflat or part == .ufoot;
        if (lies) {
            sorted.add_ground(cell.flat(drawn));
        } else {
            const nudge: f32 = if (part == .uback) -13 else key_flies + 1;
            sorted.add_keyed(drawn, picture.at[1] + nudge);
        }
    }
}

fn add_pieces(
    sorted: *Sorted,
    frame: *const Tables.Frame,
    at: [2]f32,
    flip: bool,
    key: f32,
) void {
    for (Tables.pieces(frame)) |piece| {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, flip);
        sorted.add_keyed(cell.unlit(drawn), key);
    }
}

fn whole(value: f32) i32 {
    return @intFromFloat(@round(value));
}

fn px(value: anytype) f32 {
    return @floatFromInt(value);
}
