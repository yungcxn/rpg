//! Nerve beside his body: the cords px by px over the ground they hang on, its fires and marks

const std = @import("std");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const fixed = @import("engine:fixed.zig");
const stored = @import("../../../art/base/stored.zig");
const base_run = @import("../../../art/base/run.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const nerve_pen = @import("../../../art/form/alien/nerve_pen.zig");
const NerveCanvas = @import("../../../art/form/alien/NerveCanvas.zig");
const Flame = @import("../../../art/form/alien/Flame.zig");
const Filament = @import("../../../art/form/alien/Filament.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Player = @import("../../../Player.zig");
const Nerve = @import("../../../system/weapon/Nerve.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const blink = @import("../../blink.zig");
const view_mob = @import("../../mob.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = alien_pack.Tables;
const Pictures = Nerve.Pictures;
const Fx = Pictures.Fx;

/// the most runs six cords come to, ends, strands and outlines counted (test)
const max_runs = 2600;
/// a foe on it has the plug at its back and the forks of what it was fed
const max_marks = 2 * @as(usize, Nerve.Sewn.most);
const max_fire = @as(usize, Nerve.Licks.most) * Flame.most;
pub const max_sprites = max_runs + max_marks + max_fire + Pictures.most;
/// the shade under the cords, a run a row, and what lies there
const max_shade = 500;
pub const max_ground = max_shade + Pictures.most + @as(usize, Pictures.most_combed);

/// px over the ground its fire runs
const burns_up = 6;
const key_fire = 6;
const key_plug = 0.05;

pub fn add(sorted: *Sorted, game: *const Game, look: GameView, cam: [2]f32) void {
    const nerve = &game.runs.nerve;
    if (!nerve.awake) return;
    add_marks(sorted, nerve);
    for (&nerve.tongues.all) |*tongue| if (tongue.live()) add_fire(sorted, tongue);
    // set by begin: a default would copy its whole 280 KB
    var canvas: NerveCanvas = undefined;
    canvas.begin(cam);
    const player = &game.player;
    const seen = nerve.his and !player_form_alien_change.hidden(player) and !blink.off(game);
    if (seen) add_foes(sorted, game);
    if (!draw(&canvas, game, look, seen)) return;
    canvas.outline();
    if (seen) canvas.beside_him(him_of(game, look));
    for (0..game.mobs.n) |i| {
        if (!game.mobs.alive(i)) continue;
        const tall = if (nerve.chain.has(i) == null) 0 else tall: {
            break :tall nerve.neck(&game.mobs, game.tick, i)[2];
        };
        canvas.behind_foe(fixed.to_float(game.mobs.feet(i)), tall);
    }
    if (seen) for (&nerve.ghosts) |*ghost| {
        const feet = feet_of(player, look);
        if (ghost.age < 4) nerve_pen.ghost(&canvas, &ghost.rope, ghost.age, .{ feet[0], feet[1] });
    };
    put(sorted, &canvas);
}

fn feet_of(player: *const Player, look: GameView) [2]f32 {
    return stored.stand(player_look.sprite_at(player, look.draw_t));
}

// false: nothing of it is there
fn draw(canvas: *NerveCanvas, game: *const Game, look: GameView, seen: bool) bool {
    const nerve = &game.runs.nerve;
    const player = &game.player;
    const chain = &nerve.chain;
    var pulses: [Nerve.most_pulses]nerve_pen.Pulse = undefined;
    var n: usize = 0;
    for (&nerve.pulses) |*pulse| if (pulse.live) {
        pulses[n] = pulse.light;
        n += 1;
    };
    const now: nerve_pen.Now = .{
        .level = player.gain + 1,
        .clock = nerve.clock,
        .next = nerve.feels,
        .leaps = nerve.leap != null,
        .fray = nerve.feed.fray,
        .dim = nerve.feed.dim,
        .pulses = pulses[0..n],
        .lumps = nerve.feed.lumps[0..nerve.feed.n],
    };
    var turn: u8 = 0;
    if (seen) {
        // the cords go by frames of two ticks, their ends are where he and they are seen now
        const feet = feet_of(player, look);
        var from = Nerve.root_of(player, feet, chain.side);
        var d: f64 = 0;
        var rope: Filament = undefined;
        for (chain.links[0..chain.n], 0..) |*link, j| {
            const to = nerve.neck(&game.mobs, game.tick, link.mob);
            between(&rope, &link.rope, from, to);
            d = nerve_pen.cord(canvas, &now, &rope, .link, j, d, turn);
            from = to;
            turn += 1;
        }
        between(&rope, &chain.tail, from, null);
        _ = nerve_pen.cord(canvas, &now, &rope, .tail, chain.n, d, turn);
        turn += 1;
    }
    for (&chain.dead) |*own| {
        if (!own.live()) continue;
        const gone = @as(f64, @floatFromInt(own.age)) / Nerve.Sewn.dead_for;
        const kind: nerve_pen.Kind = .{ .dead = @max(0.01, gone) };
        _ = nerve_pen.cord(canvas, &now, &own.rope, kind, 2, 0, turn);
        turn += 1;
    }
    return turn > 0;
}

// `out`: `rope` with its ends moved to where they are held, what lies between goes along
fn between(
    out: *Filament,
    rope: *const Filament,
    from: @Vector(3, f64),
    to: ?@Vector(3, f64),
) void {
    out.take(rope);
    const last: f64 = @floatFromInt(rope.n - 1);
    const near = from - rope.p[0];
    const far: @Vector(3, f64) = if (to) |end| end - rope.p[rope.n - 1] else @splat(0);
    for (out.p[0..rope.n], 0..) |*p, i| {
        const share = @as(f64, @floatFromInt(i)) / last;
        p.* += near * Filament.splat(1 - share) + far * Filament.splat(share);
    }
}

// beside him it hangs behind him; looking up the free end is before him, looking down the cord that
// leads down comes before him from where it has left his head
fn him_of(game: *const Game, look: GameView) NerveCanvas.Him {
    const player = &game.player;
    const chain = &game.runs.nerve.chain;
    const feet = feet_of(player, look);
    const foe: ?f64 = if (chain.n > 0) fixed.float_of(chain.links[0].feet[1]) else null;
    const root = Nerve.root_of(player, feet, chain.side);
    const above: NerveCanvas.Depth.Side = switch (player.dir) {
        .up => if (foe != null and foe.? < feet[1]) .behind else .before,
        .down, .left, .right => .behind,
    };
    const falls = player.dir == .down and foe != null and foe.? > feet[1];
    return .{
        .at = .{ feet[0], feet[1] },
        .above = above,
        .below = if (falls) .before else above,
        .turns_at = root[1] - root[2] + 3,
    };
}

const Run = struct { x: u16, row: u8, len: u8, letter: u8, depth: i16 };

// nearest the back first: the list is sorted by moving runs of one key as one
fn put(sorted: *Sorted, canvas: *const NerveCanvas) void {
    var runs: [max_runs]Run = undefined;
    var n: usize = 0;
    var least: i32 = std.math.maxInt(i16);
    var most: i32 = std.math.minInt(i16);
    rows: for (&canvas.spans, 0..) |span, row| {
        if (span.from > span.to) continue;
        const letters = &canvas.letters[row];
        const depths = &canvas.depths[row];
        var x: usize = span.from;
        while (x <= span.to) {
            const letter = letters[x];
            if (letter == 0) {
                x += 1;
                continue;
            }
            const depth = depths[x];
            const from = x;
            x += 1;
            while (x <= span.to and letters[x] == letter and depths[x] == depth and
                x - from < base_run.lengths) x += 1;
            if (n == max_runs) break :rows;
            runs[n] = .{
                .x = @intCast(from),
                .row = @intCast(row),
                .len = @intCast(x - from),
                .letter = letter,
                .depth = depth,
            };
            n += 1;
            least = @min(least, depth);
            most = @max(most, depth);
        }
    }
    add_shade(sorted, canvas);
    if (n == 0) return;
    // what hangs over ground farther off than that is out of the view on any ground
    const first = @max(least, -(room / 4));
    var counts: [room + 1]u16 = undefined;
    counts[room] = 0;
    // in steps: along the row it would be a call of memset
    for (0..8) |from| {
        var at = from;
        while (at < room) : (at += 8) counts[at] = 0;
    }
    for (runs[0..n]) |*run| counts[slot(run.depth, first) + 1] += 1;
    for (counts[1..room], counts[0 .. room - 1]) |*own, before| own.* += before;
    var order: [max_runs]u16 = undefined;
    for (runs[0..n], 0..) |*run, i| {
        const at = &counts[slot(run.depth, first)];
        order[at.*] = @intCast(i);
        at.* += 1;
    }
    const top: f32 = @floatFromInt(canvas.corner[1]);
    for (order[0..n]) |i| {
        const run = &runs[i];
        sorted.add_keyed(sprite(canvas, run), top + NerveCanvas.Depth.key(run.depth));
    }
}
// depths are four to a row
const room = 4 * 512;

fn slot(depth: i32, first: i32) usize {
    return @intCast(std.math.clamp(depth - first, 0, room - 1));
}

fn sprite(canvas: *const NerveCanvas, run: *const Run) layout.Sprite {
    const own = flat_run(canvas, run.x, run.row, run.len);
    // it hangs in the air: water takes nothing of it, it is flat to it
    const tinted = cell.flat(cell.tinted(own, @intCast(run.letter)));
    const color: palette.Color = @fromBackingInt(@intCast(run.letter));
    // its light burns by itself, the cord is seen by the light of the hour
    return switch (color) {
        .pink, .snow, .peach, .purple => cell.unlit(tinted),
        .clear, .ink, .wine, .navy, .red, .rust, .green => tinted,
        .orange, .lime, .sand, .blue, .sky => tinted,
    };
}

fn flat_run(canvas: *const NerveCanvas, x: usize, row: usize, len: usize) layout.Sprite {
    const left: f32 = @floatFromInt(canvas.corner[0] + @as(i32, @intCast(x)));
    const top: f32 = @floatFromInt(canvas.corner[1] + @as(i32, @intCast(row)) - base_run.row);
    return cell.sprite(left, top, cell.at(@intCast(base_run.tx + len - 1), base_run.ty), 1, 1);
}

fn add_shade(sorted: *Sorted, canvas: *const NerveCanvas) void {
    var left: usize = max_shade;
    var shaded = canvas.shaded.iterator(.{});
    while (shaded.next()) |row| {
        var rest = canvas.shade[row];
        while (rest != 0) {
            const from = @ctz(rest);
            const len = @min(base_run.lengths, @ctz(~(rest >> from)));
            rest &= ~(((@as(@TypeOf(rest), 1) << @intCast(len)) - 1) << from);
            if (left == 0) return;
            left -= 1;
            sorted.add_ground(cell.flat(cell.shading(flat_run(canvas, from, row, len))));
        }
    }
}

/// a round of the forks, at every level (add_foes)
const fork_ticks = 48;

// where it goes into them, and what he has fed them
fn add_foes(sorted: *Sorted, game: *const Game) void {
    const nerve = &game.runs.nerve;
    const level = game.player.gain + 1;
    for (nerve.chain.links[0..nerve.chain.n]) |*link| {
        const at = nerve.neck(&game.mobs, game.tick, link.mob);
        const key = cull.feet(view_mob.sprite(game, link.mob)) + key_plug;
        const big = game.mobs.row(link.mob).heft != .small;
        // a big one's back is higher than its top: there it goes in out of sight
        const into = if (big) @as(f32, @floatCast(at[1])) else key;
        const spot = [2]f32{ @floatCast(at[0]), @floatCast(at[1] - at[2]) };
        const hot = nerve.is_hot(link.mob);
        add_frame(sorted, strip_frame(.plug, level, @intFromBool(hot)), px_of(spot), false, into);
        if (link.charge == 0) continue;
        const small = [_]Fx.Move{ .charge1, .charge2, .charge3 };
        const great = [_]Fx.Move{ .chargeb1, .chargeb2, .chargeb3 };
        const move = (if (big) great else small)[link.charge - 1];
        std.debug.assert(Fx.ticks(move, level, .right) == fork_ticks);
        const tick = (2 * nerve.clock + 10 * @as(u32, link.mob)) % fork_ticks;
        const at_frame = Tables.frame_at(Fx.strip(move, level, .right), tick);
        const feet = fixed.to_float(game.mobs.feet(link.mob));
        // drawn round a low back: on a taller one they stand as much higher
        const up = @as(f32, @floatCast(at[2])) - @as(f32, if (big) 12 else 9);
        const over = [2]f32{ feet[0], feet[1] - up };
        add_frame(sorted, strip_frame(move, level, at_frame), px_of(over), false, key + 0.4);
    }
}

fn strip_frame(move: Fx.Move, level: u2, at: usize) *const Tables.Frame {
    return &Tables.frames[Fx.strip(move, level, .right).first + at];
}

fn add_marks(sorted: *Sorted, nerve: *const Nerve) void {
    for (&nerve.pictures.combed) |*picture| {
        if (picture.frame()) |frame| comb(sorted, frame, picture.at);
    }
    for (&nerve.pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        if (picture.move == .drag) {
            comb(sorted, frame, picture.at);
            continue;
        }
        if (picture.lies) {
            lay(sorted, frame, picture.at, picture.flip);
            continue;
        }
        const at = px_of(.{ picture.at[0], picture.at[1] - picture.up });
        add_frame(sorted, frame, at, picture.flip, picture.at[1] + key_bias.shot);
    }
}

fn add_fire(sorted: *Sorted, tongue: *const Nerve.Licks.Tongue) void {
    const root = px_of(tongue.at);
    const key = @max(tongue.at[1], tongue.far[1]) + key_fire;
    for (tongue.flame.runs[0..tongue.flame.n]) |*run| {
        const x = root[0] + @as(f32, @floatFromInt(run.x));
        const y = root[1] - burns_up + @as(f32, @floatFromInt(run.y)) - base_run.row;
        var left: u8 = run.len;
        var gone: f32 = 0;
        while (left > 0) {
            const len = @min(left, base_run.lengths);
            const run_of = cell.at(base_run.tx + @as(u8, len) - 1, base_run.ty);
            const own = cell.sprite(x + gone, y, run_of, 1, 1);
            const lit = cell.unlit(cell.tinted(own, @backingInt(run.color)));
            sorted.add_keyed(cell.flat(lit), key);
            left -= len;
            gone += @floatFromInt(len);
        }
    }
}

fn add_frame(
    sorted: *Sorted,
    frame: *const Tables.Frame,
    at: [2]f32,
    flip: bool,
    key: f32,
) void {
    for (Tables.pieces(frame)) |piece| {
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, flip);
        sorted.add_keyed(cell.flat(cell.unlit(drawn)), key);
    }
}

// torn and combed turf: none of it on water, no green where no grass grows
fn lay(sorted: *Sorted, frame: *const Tables.Frame, at: [2]f32, flip: bool) void {
    const bare = bare_ground.is_bare(.{ at[0], at[1] });
    for (Tables.pieces(frame)) |piece| {
        const own = if (bare) piece.on_bare_ground() else piece;
        const lying = stored.standing(px_of(at), @intCast(own.body), own.foot, flip);
        sorted.add_ground(cell.flat(cell.of_earth(lying)));
    }
}

// grass laid over, its light side up: the lawn's own green would not be seen on it
fn comb(sorted: *Sorted, frame: *const Tables.Frame, at: [2]f32) void {
    if (!bare_ground.grows(.{ at[0], at[1] })) return;
    for (Tables.pieces(frame)) |piece| {
        const lying = stored.standing(px_of(at), @intCast(piece.body), piece.foot, false);
        sorted.add_ground(cell.flat(cell.tinted(lying, @backingInt(palette.Color.lime))));
    }
}

fn px_of(at: [2]f32) [2]f32 {
    return .{ @round(at[0]), @round(at[1]) };
}

test "nerve: six cords drawn as far as they reach, torn and lit, keep to their runs" {
    const t = std.testing;
    const canvas = try t.allocator.create(NerveCanvas);
    defer t.allocator.destroy(canvas);
    canvas.begin(.{ 0, 0 });
    const pulses = [_]nerve_pen.Pulse{ .{ .at = 90 }, .{ .at = 240 } };
    const now: nerve_pen.Now = .{
        .level = 3,
        .clock = 7,
        .next = true,
        .fray = 1,
        .pulses = &pulses,
    };
    var from: @Vector(3, f64) = .{ 20, 90, 20 };
    var d: f64 = 0;
    for (0..Nerve.Sewn.most + 1) |j| {
        const far = Nerve.Sewn.limit(j);
        const up: f64 = if (j % 2 == 0) -0.6 else 0.6;
        const to = from + @Vector(3, f64){ far * 0.8, far * up, 0 };
        const middle = (from + to) * Filament.splat(0.5) - @Vector(3, f64){ 0, 0, 16 };
        var rope: Filament = .{};
        rope.lay(&.{ from, middle, to }, Filament.points);
        const kind: nerve_pen.Kind = if (j == Nerve.Sewn.most) .tail else .link;
        d = nerve_pen.cord(canvas, &now, &rope, kind, j, d, @intCast(j));
        from = to;
    }
    canvas.outline();
    var buffers: Sorted.Buffers(max_runs + 1, max_ground) = .{};
    var sorted = buffers.sorted();
    put(&sorted, canvas);
    errdefer std.debug.print("{d} runs, {d} of shade\n", .{ sorted.n, sorted.n_ground });
    try t.expect(sorted.n * 5 > max_runs * 3 and sorted.n < max_runs);
    try t.expect(sorted.n_ground < max_shade);
}
