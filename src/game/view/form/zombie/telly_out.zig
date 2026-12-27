//! what goes on without him: who runs out of the old screen, the face that jumps out, snow, marks

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const fixed = @import("engine:fixed.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const number = @import("../../../art/base/number.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const zombie_runner = @import("../../../art/form/zombie/runner.zig");
const static = @import("../../../art/form/zombie/static.zig");
const tube_glass = @import("../../../art/form/zombie/tube_glass.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_telly = @import("../../../player/form/zombie/telly.zig");
const Telly = @import("../../../system/weapon/Telly.zig");
const Layer = @import("../../fight/Layer.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const TellySeen = @import("TellySeen.zig");
const dug = @import("dug.zig");
const laid = @import("laid.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = zombie_pack.Tables;

// the most runs of the pen for one who runs and for one face (the test below)
const runner_most = 560;
const face_most = 330;
const pieces_most = 3;
pub const max_sprites = Telly.runners_most * runner_most + Telly.faces_most * face_most +
    snowy_most * snow_rows;
pub const max_ground = pieces_most * Telly.marks_most;

/// what it left in the ground
pub fn add_marks(sorted: *Sorted, run: *const Telly) void {
    for (&run.marks) |*mark| {
        const frame = mark.at_frame() orelse continue;
        const at = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
        for (Tables.pieces(frame)) |piece| {
            const drawn = player_form_zombie.placed_piece(dug.piece(piece, at), at, mark.flip);
            sorted.add_ground(cell.flat(drawn));
        }
    }
}

/// who runs about out of it and the face that jumps out: they go on whatever he does
pub fn add_run(sorted: *Sorted, seen: TellySeen) void {
    for (&seen.run.faces) |*face| add_face(sorted, seen, face);
    for (&seen.run.runners) |*one| add_runner(sorted, seen, one);
    add_snow(sorted, seen);
}

fn add_face(sorted: *Sorted, seen: TellySeen, face: *const Telly.Face) void {
    const frame = face.at_frame() orelse return;
    const lifted = 2;
    const at = [2]f32{ @round(face.at[0]), @round(face.at[1]) - lifted };
    const key = face.at[1] + key_bias.shot;
    if (face.dir != .up) {
        for (Tables.pieces(frame)) |piece| {
            sorted.add_keyed(
                cell.unlit(player_form_zombie.placed_piece(piece, at, face.dir == .left)),
                key,
            );
        }
        return;
    }
    // it flies away from us: dark, the face only shines through
    var shape: ZombieShape = undefined;
    shape.clear();
    zombie_runner.read(&shape, frame, .{ 0, 0 }, false);
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var pen = layer.pen();
    pen.remap = &from_behind;
    laid.lay(&shape, pen, at, false);
    layer.put(sorted, key);
}

// what its glass touched is snow itself for a moment, line by line
fn add_snow(sorted: *Sorted, seen: TellySeen) void {
    var layer: Layer = undefined;
    const pen = layer.pen();
    var most: usize = snowy_most;
    for (seen.run.snows[0..seen.mobs.n], 0..) |left, i| {
        if (left == 0 or !seen.mobs.alive(i)) continue;
        if (most == 0) return;
        most -= 1;
        layer.begin(seen.cam);
        const at = seen.mobs.drawn_at(i);
        const size: i32 = @intFromFloat(seen.mobs.size_px(i));
        const share = @as(f64, @floatFromInt(@min(left, 24))) / 24;
        const now = seen.frame() / 2;
        const seed: u32 = @intCast(i);
        var y: i32 = 0;
        while (y < snow_rows) : (y += 1) {
            const row = @divFloor(y * size, snow_rows);
            if (number.noise(row, @intCast(now % 4096), seed) > 0.8 * share) continue;
            const from = @as(f64, @floatFromInt(size)) * (0.1 + 0.5 * number.noise(row, 3, now));
            const long = 3 + 7 * number.noise(row, 5, now);
            const grain = number.noise(row, 9, now);
            const dim: palette.Color = if (grain > 0.3) .green else .ink;
            const color = if (grain > 0.6) .snow else dim;
            for (0..number.count_of(long)) |x| {
                pen.put(
                    at[0] + @floor(from) + @as(f64, @floatFromInt(x)),
                    at[1] + @as(f64, @floatFromInt(row)),
                    color,
                );
            }
        }
        layer.put(sorted, fixed.to_float(seen.mobs.feet(i))[1] + key_bias.shot);
    }
}
const snowy_most = 12;
const snow_rows = 14;

const from_behind = blk: {
    var out: [16]palette.Color = undefined;
    for (&out, 0..) |*color, i| color.* = @fromBackingInt(i);
    out[@backingInt(palette.Color.snow)] = .green;
    out[@backingInt(palette.Color.lime)] = .green;
    out[@backingInt(palette.Color.green)] = .ink;
    break :blk out;
};

fn add_runner(sorted: *Sorted, seen: TellySeen, one: *const Telly.Runner) void {
    if (!one.live() or one.phase == .waits) return;
    const own = one.at();
    const at = [2]f32{ @round(own[0]), @round(own[1]) };
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var shape: ZombieShape = undefined;
    shape.clear();
    const flip = one.flips();
    const under = one.dir == .up;
    const key = if (under) at[1] - 2 * key_bias.shot else at[1] + key_bias.shot;
    if (one.phase == .home) {
        const glass = goal_of(seen, one);
        const toward = [2]f64{ glass.at[0] - at[0], glass.at[1] - at[1] };
        const mirrored = one.dir == .left;
        const to = [2]f64{ if (mirrored) -toward[0] else toward[0], toward[1] };
        const facing: form_pack.Facing = switch (one.dir) {
            .right, .left => .right,
            .down => .down,
            .up => .up,
        };
        static.homeward(&shape, one.who, facing, to, glass.high, one.ticks / 2);
        laid.lay(&shape, layer.pen(), at, mirrored);
        layer.put(sorted, key);
        return;
    }
    const picture = one.picture();
    const frame = zombie_runner.frame_of(one.who, picture.move, one.facing(), picture.tick);
    const scale: f64 = if (one.who == .hair) 1.28 else 1.1;
    const up = (one.low - 12.2 * scale) * picture.air;
    var plain: ZombieShape = undefined;
    plain.clear();
    zombie_runner.read(&plain, frame, .{ 0, -@as(i32, @intFromFloat(@round(up))) }, false);
    const nth: u32 = @backingInt(one.who);
    static.lines(&shape, &plain, seen.frame(), picture.tear, 3 * nth);
    var trail: ZombieShape = undefined;
    trail.clear();
    if (picture.tear < 0.4) {
        static.trail(&trail, &shape, one.facing(), one.pace(), seen.frame(), one.who);
        // nothing of it stands behind the glass it came out of
        if (!one.returns and one.facing() == .right) cut_behind(&trail, one.gone);
    }
    if (picture.tear < 0.5) add_shade(sorted, seen, one, at);
    laid.lay(&trail, layer.pen(), at, flip);
    laid.lay(&shape, layer.pen(), at, flip);
    layer.put(sorted, key);
}

const Goal = struct { at: [2]f32, high: f64 };

// the middle of the glass it goes home to; it is put away: the ground it came from
fn goal_of(seen: TellySeen, one: *const Telly.Runner) Goal {
    const level = player_form_zombie_telly.level_of(seen.player);
    const high = tube_glass.sizes[level - 1].high;
    const his = seen.player.form == .zombie and seen.player.fighter() == .telly;
    if (!his) return .{
        .at = .{ one.from[0], one.from[1] - @as(f32, @floatCast(one.low)) },
        .high = high,
    };
    return .{ .at = seen.run.glass(seen.player).at, .high = high };
}

fn cut_behind(shape: *ZombieShape, gone: f32) void {
    const least: i32 = @intFromFloat(@round(2 - gone));
    var kept: ZombieShape = undefined;
    kept.clear();
    var each = shape.drawn();
    while (each.next()) |px| if (px.x >= least) kept.put(px.x, px.y, px.color);
    shape.clear();
    shape.lay(&kept);
}

fn add_shade(sorted: *Sorted, seen: TellySeen, one: *const Telly.Runner, at: [2]f32) void {
    const along = one.dir == .down or one.dir == .up;
    const long: f64 = switch (one.who) {
        .pale => 9,
        .hair => 11,
        .black => if (along) 14 else 25,
    };
    const deep: f64 = if (along and one.who == .black) 7 else 2.6;
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    pen.remap = if (bare_ground.is_bare(.{ at[0], at[1] })) &palette.bare_ground else null;
    var y: f64 = -8;
    while (y <= 8) : (y += 1) {
        var x: f64 = -27;
        while (x <= 27) : (x += 1) {
            const p = x / long;
            const q = (y - 0.5) / deep;
            if (p * p + q * q <= 1) pen.put(@as(f64, at[0]) + x, @as(f64, at[1]) + y, .navy);
        }
    }
    layer.put(sorted, TellySeen.on_ground);
}

test "telly drawn: who runs and what jumps out keep to their sprites" {
    const Game = @import("../../../Game.zig");
    var room: Sorted.Buffers(4000, 0) = .{};
    var game = Game.init_plain();
    var runs: usize = 0;
    var jumps: usize = 0;
    const run = &game.runs.telly;
    for (
        std.enums.values(static.Who),
    ) |who| for (std.enums.values(@FieldType(Player, "dir"))) |dir| {
        for (std.enums.values(Telly.Runner.Phase)) |phase| for (0..44) |tick| {
            // a phase of a strip that one has not
            if (who == .black and (phase == .turns or phase == .in)) continue;
            if (who == .pale and (phase == .turns or phase == .in)) continue;
            const one: Telly.Runner = .{
                .who = who,
                .phase = phase,
                .ticks = @intCast(tick),
                .dir = dir,
                .from = .{ 300, 300 },
                .low = 14,
                .gone = 60,
                .ran = @floatFromInt(3 * tick),
            };
            game.tick = @intCast(tick * 7);
            const seen: TellySeen = .{
                .player = &game.player,
                .run = run,
                .mobs = &game.mobs,
                .feet = .{ 300, 300 },
                .key = 300,
                .cam = .{ 140, 210 },
                .tick = game.tick,
            };
            runs = @max(runs, TellySeen.runs_of(add_runner, .{ seen, &one }, &room));
            for (1..zombie_pack.levels + 1) |level| for (0..level) |nth| {
                const face: Telly.Face = .{
                    .nth = @intCast(nth),
                    .level = @intCast(level),
                    .dir = dir,
                    .age = @intCast(tick),
                    .at = .{ 300, 300 },
                };
                jumps = @max(jumps, TellySeen.runs_of(add_face, .{ seen, &face }, &room));
            };
        };
    };
    var red = false;
    TellySeen.expect_most("runner", runs, runner_most) catch {
        red = true;
    };
    TellySeen.expect_most("face", jumps, face_most) catch {
        red = true;
    };
    try std.testing.expect(!red);
}
