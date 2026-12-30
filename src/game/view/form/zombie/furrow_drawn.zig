//! the furrows his plough opened: their bed, the clods beside it, the wheat that shoots up in them

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const quick = @import("engine:quick.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const form_pack = @import("form_pack");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Plough = @import("../../../system/weapon/Plough.zig");
const entity_mob = @import("../../../entity/mob.zig");
const number = @import("../../../art/base/number.zig");
const base_run = @import("../../../art/base/run.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const plough_furrow = @import("../../../art/form/zombie/plough_furrow.zig");
const ploughshare = @import("../../../art/form/zombie/ploughshare.zig");
const fight_form_zombie_plough = @import("../../../fight/form/zombie/plough.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const dug = @import("dug.zig");

// the rule: lay and stalks of agent/workfiles/art/zombie/game/furrow.py, a frame of theirs is two
// ticks; which picture is which: head of game/furrow_moves.py
const Tables = zombie_pack.Tables;
const Strips = plough_furrow.Strips;
const Field = Plough.Fields.Field;
const Row = Plough.Fields.Row;
const slant = ploughshare.slant;
const levels = zombie_pack.levels;

pub const max_sprites = 2000;
pub const max_ground = 900;

/// px the longest piece reaches off its place
const widest = 40;
const frame_ticks = 2;

// who stands in it presses it down
const Body = struct { at: [2]f64, half: f64 };
const bodies_most = entity_mob.max + 1;

const Lying = struct {
    field: *const Field,
    row: *const Row,
    nth: usize,
    /// the frame of the fading ones, 0: whole
    fades: u8,
    /// frames of theirs till the grass is closed
    life: ?f64,
    tick: u32,
    cam: [2]f32,
    bodies: []const Body,

    fn ends(self: *const Lying) [2]f64 {
        return .{ @floatFromInt(self.field.from), @floatFromInt(self.field.to) };
    }

    fn at(self: *const Lying, along: f64, across: f64) [2]f64 {
        const off = plough_furrow.row_off(self.field.level, self.nth) + across;
        const spot = self.field.world(along, self.field.across_at(along) + off);
        return .{ number.half_even(spot[0]), number.half_even(spot[1]) };
    }

    fn is_whole(self: *const Lying, along: f64) bool {
        return self.field.is_whole(self.field.nearest(along));
    }

    fn is_seen(self: *const Lying, spot: [2]f64) bool {
        const view = [2]f32{ layout.max_art[0], layout.max_art[1] };
        return cull.near(@floatCast(spot[0]), @floatCast(spot[1]), widest, self.cam, view);
    }

    fn side(self: *const Lying) form_pack.Facing {
        return if (self.field.upright) .down else .right;
    }

    fn frame(self: *const Lying) u32 {
        return self.tick / frame_ticks;
    }
};

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32) void {
    const run = &game.runs.plough;
    const tick: u32 = @truncate(game.tick);
    var room: [bodies_most]Body = undefined;
    var bodies: ?[]const Body = null;
    for (&run.fields.all) |*field| {
        if (!field.live) continue;
        const life: ?f64 = if (field.dies) |since| blk: {
            const all = Plough.Fields.closes / frame_ticks;
            break :blk all - @as(f64, @floatFromInt((tick -| since) / frame_ticks));
        } else null;
        const near = bodies orelse bodies_near(game, cam, &room);
        bodies = near;
        for (field.rows[0..plough_furrow.rows[field.level - 1]], 0..) |*row, nth| {
            const lying: Lying = .{
                .field = field,
                .row = row,
                .nth = nth,
                .fades = if (life) |left| fades_at(left) else 0,
                .life = life,
                .tick = tick,
                .cam = cam,
                .bodies = near,
            };
            add_bed(sorted, &lying);
            add_clods(sorted, &lying);
            const last_seen = 4;
            if ((life orelse last_seen) >= last_seen) add_wheat(sorted, &lying);
        }
    }
}

fn bodies_near(game: *const Game, cam: [2]f32, room: *[bodies_most]Body) []const Body {
    const him = fixed.to_float(game.player.feet_middle());
    room[0] = .{ .at = .{ him[0], him[1] }, .half = 4 };
    var count: usize = 1;
    const view = [2]f32{ layout.max_art[0], layout.max_art[1] };
    const high = 6;
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i) or game.mobs.aloft(i)) continue;
        if (game.runs.plough.height(i, game.tick) >= high) continue;
        const feet = fixed.to_float(game.mobs.feet(i));
        if (!cull.near(feet[0], feet[1], widest, cam, view)) continue;
        const wide: f64 = @floatFromInt(game.mobs.row(i).body[2]);
        room[count] = .{ .at = .{ feet[0], feet[1] }, .half = wide * 0.42 };
        count += 1;
    }
    return room[0..count];
}

// what is left of a picture as the grass closes over it: the frames of its fading ones
fn fades_at(life: f64) u8 {
    const lives = [_]f64{ 26, 21, 16, 11, 6, 2 };
    if (life > 28) return 0;
    return 1 + nearest(&lives, life);
}

fn nearest(steps: []const f64, value: f64) u8 {
    var best: usize = 0;
    for (steps, 0..) |step, nth| {
        if (@abs(step - value) < @abs(steps[best] - value)) best = nth;
    }
    return @intCast(best);
}

const Picture = struct {
    move: Strips.Move,
    frame: usize,
    /// the wheat stands alike whichever way its furrow runs, that has a side of its own
    side: form_pack.Facing = .right,
    /// torn, it lies there
    is_earth: bool = false,
};

/// `key`: on the sorted list there, null: on the ground
fn put(sorted: *Sorted, lying: *const Lying, shown: Picture, spot: [2]f64, key: ?f64) void {
    const level = lying.field.level;
    const frame = plough_furrow.picture(shown.move, level, shown.side, shown.frame);
    const at = [2]f32{ @floatCast(spot[0]), @floatCast(spot[1]) };
    for (Tables.pieces(frame)) |piece| {
        const flat = cell.flat(player_form_zombie.placed_piece(dug.piece(piece, at), at, false));
        const drawn = if (shown.is_earth) cell.of_earth(flat) else flat;
        if (key) |row| sorted.add_keyed(drawn, @floatCast(row)) else sorted.add_ground(drawn);
    }
}

fn add_bed(sorted: *Sorted, lying: *const Lying) void {
    const from, const to = lying.ends();
    const long: f64 = if (lying.field.upright) 8.0 / slant else 8;
    const count = (to - from) / long;
    if (count < 1) return;
    const last: usize = @intFromFloat(@max(1, @ceil(count) - 1));
    const middles = [_]Strips.Move{ .bed0, .bed1, .bed2, .bed3 };
    var torn_before = false;
    for (0..last + 1) |nth| {
        const step: f64 = @floatFromInt(nth);
        const along = if (nth == last) to - long + 1 else from + step * long;
        const whole = lying.is_whole(along + long / 2);
        defer torn_before = !whole;
        if (whole) continue;
        const spot = lying.at(along, 0);
        if (!lying.is_seen(spot)) continue;
        const ends = nth == last or lying.is_whole(along + long * 1.5);
        const rolled = number.noise(@intCast(nth), lying.row.seed, 0) * 3.99;
        const middle = if (ends) .bedb else middles[@intFromFloat(rolled)];
        const move: Strips.Move = if (torn_before) middle else .beda;
        const shown: Picture = .{
            .move = move,
            .frame = lying.fades,
            .side = lying.side(),
            .is_earth = true,
        };
        put(sorted, lying, shown, spot, null);
    }
}

/// the frames of a clod: it turns over, rattles, fades
const turning = 8;
const rattling = 2;
/// from this one on it lies beside the furrow; the first one is still in it
const lies_from = 5;

fn add_clods(sorted: *Sorted, lying: *const Lying) void {
    const field = lying.field;
    const deep = plough_furrow.deep[field.level - 1];
    const wide = &plough_furrow.clods[field.level - 1];
    for (lying.row.clods[0..lying.row.count], 0..) |*clod, nth| {
        const first: f64 = @floatFromInt(clod.from);
        const long: f64 = @floatFromInt(wide[clod.kind]);
        if (lying.is_whole(first + long / 2)) continue;
        const spot = lying.at(first, 0);
        if (!lying.is_seen(spot)) continue;
        const turned = @min(turning - 1, (lying.tick -| clod.tick) / frame_ticks);
        const lies = turned >= lies_from;
        const shakes = field.bare() and field.press > 1 and turned == turning - 1;
        const beat = lying.frame() + lying.row.seed + 7 * @as(u32, @intCast(nth));
        const stands = if (shakes) turning + beat / 2 % rattling else turned;
        const frame = if (lying.fades > 0) turning + rattling + lying.fades - 1 else stands;
        const move = kind_of(lying, clod, lies);
        const shown: Picture = .{
            .move = move,
            .frame = frame,
            .side = lying.side(),
            .is_earth = turned == 0 or lies,
        };
        if (turned == 0 and lying.fades == 0) {
            put(sorted, lying, shown, spot, null);
            continue;
        }
        const before: f64 = if (lies) 0.5 else 1;
        const rim = if (field.upright) 0 else deep;
        put(sorted, lying, shown, spot, spot[1] + before + rim);
    }
}

// the last one at either end thins out to it
fn kind_of(lying: *const Lying, clod: *const Plough.Fields.Clod, lies: bool) Strips.Move {
    const field = lying.field;
    const wide = plough_furrow.clods[field.level - 1][clod.kind];
    const near = 4;
    const done = 12;
    const at_far_end = field.to - (clod.from + wide - 1) < near;
    const is_last = at_far_end and lies and lying.tick -| field.torn > done;
    const far: Strips.Move = if (is_last) .clodb else .clod1;
    return switch (clod.kind) {
        0 => .clod0,
        1 => if (clod.from - field.from < near) .cloda else far,
        2 => .clod2,
        3 => .clod3,
    };
}

const Wheat = struct {
    /// px it stands high, px along the furrow from tuft to tuft
    high: f64,
    long: f64,
    /// rows of it, px across
    ranks: []const f64,
    /// px behind it a body still presses it down
    far: f64,
    /// the heights its pictures are drawn at
    grown: []const f64,
    fresh: []const f64,
    dead: []const f64,
};
const wheats = [levels]Wheat{
    .{
        .high = 8,
        .long = 9,
        .ranks = &.{ -1.6, 2.6 },
        .far = 7,
        .grown = &.{ 2, 4, 6, 8, 10 },
        .fresh = &.{ 2, 4, 6, 8, 10, 13, 16, 19, 23 },
        .dead = &.{ 3, 6, 9 },
    },
    .{
        .high = 12,
        .long = 9,
        .ranks = &.{ -1.8, 3.2 },
        .far = 7,
        .grown = &.{ 2, 4, 6, 8, 10, 12, 14 },
        .fresh = &.{ 2, 4, 6, 8, 10, 12, 14, 17, 20, 23, 27 },
        .dead = &.{ 4, 8, 12 },
    },
    .{
        .high = 14,
        .long = 10,
        .ranks = &.{1.4},
        .far = 19,
        .grown = &.{ 2, 4, 6, 8, 10, 12, 14, 16 },
        .fresh = &.{ 2, 4, 6, 8, 10, 12, 14, 16, 19, 22, 25, 29 },
        .dead = &.{ 4, 9, 14 },
    },
};
const upright_rank = [_]f64{0};
/// px down the view from tuft to tuft where it runs up
const rung: f64 = 4;
/// degrees from picture to picture it leans, as many either way
const leans_step = 4.6;
const leans_most = 5;
const leans = 2 * leans_most + 1;

fn add_wheat(sorted: *Sorted, lying: *const Lying) void {
    const field = lying.field;
    if (field.wheat == null and field.press == 0) return;
    const wheat = &wheats[field.level - 1];
    const from, const to = lying.ends();
    const ranks: []const f64 = if (field.upright) &upright_rank else wheat.ranks;
    const step = if (field.upright) rung / slant else wheat.long;
    const first: f64 = if (field.upright) 0.3 else 0.5;
    for (ranks, 0..) |across, rank| {
        var nth: i32 = 0;
        while (true) : (nth += 1) {
            const along = from + 2 + (first + @as(f64, @floatFromInt(nth))) * step;
            if (along >= to - 1) break;
            if (lying.is_whole(along)) continue;
            add_tuft(sorted, lying, wheat, .{
                .nth = nth,
                .rank = @intCast(rank),
                .across = across,
                .along = along,
                .rim = @min(along - from, to - along),
            });
        }
    }
}

const Tuft = struct { nth: i32, rank: i32, across: f64, along: f64, rim: f64 };

// one of them: its own hour, height and lean, and the picture nearest to that
fn add_tuft(sorted: *Sorted, lying: *const Lying, wheat: *const Wheat, tuft: Tuft) void {
    const field = lying.field;
    const seed: u32 = lying.row.seed;
    var spot = lying.at(tuft.along, tuft.across);
    if (field.upright) spot[0] += number.half_even(number.noise(tuft.nth, 5, seed) * 2 - 1);
    if (!lying.is_seen(spot)) return;
    const own = number.noise(tuft.nth, tuft.rank, seed);
    const kind: u2 = @intFromFloat(number.noise(tuft.nth, tuft.rank, seed + 1) * 2.99);
    const now: f64 = @floatFromInt(lying.frame() % 0x100000);
    const age = field.age(tuft.along, lying.tick) / frame_ticks;
    const since = age - 1.5 * own;
    const above = since > 0;
    const pressed: f64 = field.press;
    if (!above and pressed <= 0) return;
    const swells = 0.16 * pressed * (0.5 + own) + 0.05 * trig.sin(now * 1.3 + tuft.along);
    const up = if (above) rises(since) else @min(0.5, swells);
    if (up <= 0) return;

    const held: f64 = if (field.wheat) |own_wheat| @floatFromInt(own_wheat.held) else 0;
    const blow = held * fading(since, 7);
    const beside = pressed_by(lying, wheat, spot);
    const before_him: f64 = if (field.level < 3) 0.5 else 0.4;
    const least = if (tuft.across < 0) 0.6 else before_him;
    const low = number.mix(least, 1, beside.free);
    const rim = @min(1, 0.45 + tuft.rim / 11) * tall(field, lying.nth);
    const rolled = number.soft_noise_at(
        tuft.along * 1.1,
        @floatFromInt(tuft.rank * 9),
        seed + 3,
    );
    const high = wheat.high * (0.78 + 0.24 * rolled) * up * low * rim *
        (1 + 0.1 * held + 0.3 * blow);
    const key = spot[1] + @as(f64, if (field.upright or tuft.across > 0) 0.6 else 0);

    if (!above) {
        const tips = [_]f64{ 1, 2, 3, 4, 5, 6, 7 };
        const flickers = pressed > 1 and (lying.frame() + @as(u32, @intCast(tuft.nth))) % 4 < 2;
        const move: Strips.Move = if (kind % 2 == 0) .tips0 else .tips1;
        const frame = 2 * @as(usize, nearest(&tips, high)) + @intFromBool(flickers);
        return put(sorted, lying, .{ .move = move, .frame = frame }, spot, key);
    }
    const stands: f64 = @floatFromInt(
        fight_form_zombie_plough.stands[field.level - 1] / frame_ticks,
    );
    const dead = std.math.clamp((age - stands - 10 * own) / 20, 0, 1);
    if (dead > 0) {
        const falls = 26;
        const left = lying.life orelse falls;
        // four of bending over, then four of falling apart
        const gone = if (left < falls) 1 - left / falls else dead;
        const quarter: usize = @min(3, @as(usize, @intFromFloat(gone * 4)));
        const frame = quarter + @as(usize, if (left < falls) 4 else 0);
        const move = ([3]Strips.Move{ .dead0, .dead1, .dead2 })[kind];
        const by_height = 8 * @as(usize, nearest(wheat.dead, high));
        return put(sorted, lying, .{ .move = move, .frame = by_height + frame }, spot, key);
    }
    const still_fresh = 4.5;
    if (since < still_fresh) {
        const move = ([3]Strips.Move{ .fresh0, .fresh1, .fresh2 })[kind];
        const frame = nearest(wheat.fresh, high);
        return put(sorted, lying, .{ .move = move, .frame = frame }, spot, key);
    }
    const wind = 9 * trig.sin(now * 0.085 + tuft.along * 0.07 + @as(f64, @floatFromInt(tuft.rank)));
    const shaken = if (since > 3)
        20 * fading(since, 9) * trig.sin(since * 0.7 + tuft.along * 0.12)
    else
        0;
    const hunts = if (field.level == 3) toward_foe(lying, spot) else 0;
    const lean = wind + shaken + (1 - beside.free) * 24 * beside.way + hunts;
    const at = std.math.clamp(number.half_even(lean / leans_step), -leans_most, leans_most);
    const leaning: usize = @intFromFloat(at + leans_most);
    const move = ([3]Strips.Move{ .wheat0, .wheat1, .wheat2 })[kind];
    const frame = leans * @as(usize, nearest(wheat.grown, high)) + leaning;
    put(sorted, lying, .{ .move = move, .frame = frame }, spot, key);
    if (field.level == 3) add_glint(sorted, lying, spot, high, lean, tuft, key);
}

// the near ones of the three are lower: one sees over them
fn tall(field: *const Field, nth: usize) f64 {
    if (field.level < 3 or field.upright) return 1;
    return ([plough_furrow.rows_most]f64{ 1, 0.84, 0.68 })[nth];
}

fn fading(frames: f64, over: f64) f64 {
    return quick.exp(@floatCast(-@max(0, frames) / over));
}

// up past its height and back, a few times
fn rises(since: f64) f64 {
    const swings = 40;
    const most = @min(1, since / 2.6);
    if (since > swings) return most;
    return most * (1 + 0.55 * fading(since, 5) * trig.sin(since * 0.55 + std.math.pi / 2.0));
}

const Beside = struct { free: f64 = 1, way: f64 = 1 };

// who stands in it, and which way it bends off him
fn pressed_by(lying: *const Lying, wheat: *const Wheat, spot: [2]f64) Beside {
    const far = if (lying.field.upright) wheat.high + 6 else wheat.far;
    var out: Beside = .{};
    for (lying.bodies) |*body| {
        const down = spot[1] - body.at[1];
        if (down <= -4 or down >= far) continue;
        const off = spot[0] - body.at[0];
        const free = std.math.clamp((@abs(off) - body.half) / 3, 0, 1);
        if (free < out.free) out = .{ .free = free, .way = if (off > 0) 1 else -1 };
    }
    return out;
}

// the third one's ears turn after the nearest foe
fn toward_foe(lying: *const Lying, spot: [2]f64) f64 {
    const sees = 120;
    var least: f64 = sees;
    var off: f64 = 0;
    for (lying.bodies[1..]) |*body| {
        const across = body.at[0] - spot[0];
        if (@abs(across) >= least or @abs(body.at[1] - spot[1]) > sees / 2) continue;
        least = @abs(across);
        off = across;
    }
    return std.math.clamp(off * 0.5, -13, 13);
}

// a light runs along the ears, up each of them
fn add_glint(
    sorted: *Sorted,
    lying: *const Lying,
    spot: [2]f64,
    high: f64,
    lean: f64,
    tuft: Tuft,
    key: f64,
) void {
    const ear = 5;
    const round = 31;
    const along = @floor(number.past(tuft.along, round));
    const step = @as(f64, @floatFromInt(lying.frame() / 3 % round)) + along;
    const up = number.past(step, round);
    if (up >= ear) return;
    const turn = lean * std.math.pi / 180.0 * 1.2;
    const x = spot[0] + number.half_even(trig.sin(turn) * (high + up));
    const y = spot[1] - number.half_even(trig.cos(turn) * (high + up));
    const px = cell.sprite(
        @floatCast(x),
        @floatCast(y - base_run.row),
        cell.at(base_run.tx, base_run.ty),
        1,
        1,
    );
    const drawn = cell.flat(cell.tinted(px, @backingInt(palette.Color.snow)));
    sorted.add_keyed(drawn, @floatCast(key + 0.05));
}
