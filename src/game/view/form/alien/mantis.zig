//! Mantis beside his body: blades' smears and wings, him unseen, his holes, the cut, chips, turf

const std = @import("std");
const Game = @import("../../../Game.zig");
const GameView = @import("../../../View.zig");
const Layer = @import("../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const cull = @import("engine:cull.zig");
const form_pack = @import("form_pack");
const fixed = @import("engine:fixed.zig");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const Unseen = @import("../../../art/form/alien/Unseen.zig");
const fight_form_alien_mantis = @import("../../../fight/form/alien/mantis.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const player_look = @import("../../../player/look.zig");
const Player = @import("../../../Player.zig");
const Mantis = @import("../../../system/weapon/Mantis.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const blink = @import("../../blink.zig");
const key_bias = @import("../../key_bias.zig");

const Tables = alien_pack.Tables;
const Him = fight_form_alien_mantis.Strips;
const Fx = Mantis.Holes.Fx;

/// the most runs his line and what is still seen of him come to (the test below)
const max_runs = 760;
/// pieces of a picture over 80 px, before and behind him
const max_pieces = 10;
const max_things = 4 * Mantis.Holes.most + 8 + Mantis.Chips.most + 2 * Mantis.Pictures.room;
pub const max_sprites = max_runs + max_pieces + max_things;
pub const max_ground = 2 * Mantis.Holes.most + 2 * Mantis.Pictures.room;

const key_under = -0.07;
const key_body = 0.001;
const key_over = 0.07;

pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, look: GameView, cam: [2]f32) void {
    add_field(sorted, &game.runs.mantis);
    const player = &game.player;
    if (player.drawn_id() != .alien or player.alien.held.set != .mantis) return;
    if (player_form_alien_change.hidden(player) or blink.off(game)) return;
    const figure = player_look.sprite_at(player, look.draw_t);
    const at = stored.stand(figure);
    const key = cull.bottom(player_look.drawn(player, figure));
    const now = player_form_alien.shown(player);
    const carried = &player.alien.mantis;
    const veiled = player.form == .alien and carried.veil > 0;
    if (veiled) add_veiled(sorted, layer, player, at, @truncate(game.tick / 2), cam, key);
    const frame = now.frame();
    for (Tables.pieces(frame)) |piece| {
        const part: Him.Layer = @fromBackingInt(@intCast(piece.layer));
        const nudge: f32 = switch (part) {
            // the figure itself
            .body => continue,
            .bodyb => if (veiled) continue else key_body,
            .uwing => if (veiled) continue else key_under,
            .wing => if (veiled) continue else key_over,
            .smear, .smearb, .smearx, .smeary, .smearxy => key_over,
        };
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, player.dir == .left);
        sorted.add_keyed(stored.aloft(drawn, frame.lift), key + nudge);
    }
}

fn add_veiled(
    sorted: *Sorted,
    layer: *Layer,
    player: *const Player,
    at: [2]f32,
    clock: u32,
    cam: [2]f32,
    key: f32,
) void {
    const frame = player_form_alien.shown(player).frame();
    // set by begin: a default would copy its whole 40 KB
    var unseen: Unseen = undefined;
    unseen.begin();
    for (Tables.pieces(frame)) |piece| {
        const part: Him.Layer = @fromBackingInt(@intCast(piece.layer));
        if (part == .body or part == .bodyb) unseen.take(piece);
    }
    unseen.fill();
    const now = standing(player, frame, clock);
    unseen.veils(&now);
    const mirror: ?f64 = if (player.dir == .left) at[0] - 0.5 else null;
    layer.begin(cam);
    var lit = layer.lit_pen();
    lit.mirror = mirror;
    unseen.body(&now, Placed{ .pen = lit, .at = at });
    layer.put(sorted, key);
    layer.begin(cam);
    // light on glass and his eyes: the night does not take them, the player never loses him
    var pen = layer.pen();
    pen.mirror = mirror;
    unseen.line(&now, Placed{ .pen = pen, .at = at });
    // over whoever stands before him
    layer.put(sorted, key_bias.overhead);
}

/// a pen of px round his feet onto the world's
const Placed = struct {
    pen: Layer.Pen,
    at: [2]f32,

    pub fn put(self: Placed, x: f64, y: f64, color: @import("palette").Color) void {
        self.pen.put(@floor(self.at[0]) + x, @floor(self.at[1]) + y, color);
    }
};

fn standing(player: *const Player, frame: *const Tables.Frame, clock: u32) Unseen.Now {
    const carried = &player.alien.mantis;
    const eye = Him.mark(frame, .eye);
    var out: Unseen.Now = .{
        .clock = clock,
        .still = carried.still / 2,
        .lifted = player.mode == .roll,
        .eye = if (eye) |own| .{ own[0], own[1] } else null,
        .veil = @as(f32, @floatFromInt(carried.veil)) / fight_form_alien_mantis.veil_ticks,
        .level = player_form_alien.level(player),
    };
    const ends = [_][2]Him.Mark{ .{ .el0, .tip0 }, .{ .el1, .tip1 } };
    for (&out.blades, ends) |*blade, marks| for (blade, marks) |*px, mark| {
        const own = Him.mark(frame, mark) orelse continue;
        px.* = .{ @floatFromInt(own[0]), @floatFromInt(own[1]) };
    };
    return out;
}

/// what stands and lies in the world: he may have another weapon in his hands by then
fn add_field(sorted: *Sorted, mantis: *const Mantis) void {
    if (!mantis.awake) return;
    for (&mantis.pictures.all) |*picture| {
        const frame = picture.frame() orelse continue;
        if (picture.lies) {
            lay(sorted, frame, picture.at, picture.flip);
        } else add_frame(sorted, frame, picture.at, picture.flip, picture.at[1] + key_bias.shot);
    }
    for (&mantis.holes.all) |*hole| if (hole.live) add_hole(sorted, hole);
    add_cut(sorted, &mantis.cut_line);
    for (&mantis.chips.all) |*chip| {
        const frame = chip.frame() orelse continue;
        const at = [2]f32{ @round(chip.at[0]), @round(chip.at[1]) };
        const up = [2]f32{ at[0], at[1] - @round(chip.up) };
        add_frame(sorted, frame, up, false, at[1] + if (chip.lies) 0 else key_bias.shot);
    }
}

fn add_hole(sorted: *Sorted, hole: *const Mantis.Holes.Hole) void {
    const at = on_px(fixed.to_float(hole.at));
    if (hole.shape) |ticks| if (shape_frame(hole, ticks)) |frame| {
        add_frame(sorted, frame, at, hole.flip, at[1] - behind_foes);
        // his shape has taken the place of the hole
        if (hole.shutting == null and ticks > 2 * shape_in) return;
    };
    const frame = hole.frame() orelse return;
    const strikes = hole.shutting != null and hole.shutting.? >= Mantis.Holes.slams_at;
    const key = at[1] + if (strikes) key_bias.shot else -behind_foes;
    for (Tables.pieces(frame)) |piece| {
        const own = grown(piece, at);
        const drawn = stored.standing(at, @intCast(own.body), own.foot, hole.flip);
        const part: Fx.Layer = @fromBackingInt(@intCast(piece.layer));
        if (part == .ushade) {
            sorted.add_ground(cell.flat(cell.shading(drawn)));
        } else sorted.add_keyed(cell.unlit(drawn), key);
    }
}
/// a foe in a hole hangs before it
const behind_foes = 1.5;

// his own shape in the hole: it rises, stands, goes as the hole shuts
fn shape_frame(hole: *const Mantis.Holes.Hole, ticks: u16) ?*const Tables.Frame {
    const strip = Fx.strip(.shape, hole.level, .right);
    if (strip.count == 0) return null;
    const at: usize = ticks / 2;
    if (hole.shutting) |shut| {
        const last = strip.count - shape_out + shut / 2;
        return if (last < strip.count) &Tables.frames[strip.first + last] else null;
    }
    const shown = if (at < shape_in) at else shape_in + switch (hole.level) {
        0 => unreachable,
        inline else => |level| (at - shape_in) % comptime stands_for(level),
    };
    return &Tables.frames[strip.first + shown];
}
fn stands_for(level: u2) usize {
    return @max(1, Fx.strip(.shape, level, .right).count -| (shape_in + shape_out));
}
// frames it rises in and goes in
const shape_in = 6;
const shape_out = 3;

fn add_cut(sorted: *Sorted, line: *const Mantis.Cut) void {
    const frame = line.frame() orelse return;
    const at = on_px(fixed.to_float(line.at));
    const far: f32 = @floatFromInt(@divTrunc(Mantis.Cut.far[line.level - 1], 2));
    // down and up the field its middle lies past where it starts
    const middle = at[1] + switch (line.facing) {
        .right => @as(f32, 0),
        .down => far,
        .up => -far,
    };
    for (Tables.pieces(frame)) |piece| {
        const part: Fx.Layer = @fromBackingInt(@intCast(piece.layer));
        const nudge: f32 = switch (part) {
            .uback, .ubackb, .ushade => -behind_foes - 1,
            .body, .bodyb => if (line.is_ring()) 14 else 9,
        };
        const drawn = stored.standing(at, @intCast(piece.body), piece.foot, line.flip);
        sorted.add_keyed(cell.unlit(drawn), middle + nudge);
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
        const own = grown(piece, at);
        sorted.add_keyed(stored.standing(at, @intCast(own.body), own.foot, flip), key);
    }
}

fn lay(sorted: *Sorted, frame: *const Tables.Frame, at: [2]f32, flip: bool) void {
    for (Tables.pieces(frame)) |piece| {
        const own = grown(piece, at);
        const drawn = stored.standing(at, @intCast(own.body), own.foot, flip);
        sorted.add_ground(cell.of_earth(cell.flat(drawn)));
    }
}

// where no grass grows no green is torn up
fn grown(piece: form_pack.Piece, at: [2]f32) form_pack.Piece {
    return if (bare_ground.is_bare(.{ at[0], at[1] })) piece.on_bare_ground() else piece;
}

fn on_px(at: [2]f32) [2]f32 {
    return .{ @round(at[0]), @round(at[1]) };
}

test "mantis unseen keeps to his sprites in every frame he can be hidden in" {
    var most: usize = 0;
    for ([_]Him.Move{ .dash, .dash_end, .lurk, .sneak, .strike }) |move| {
        for (1..alien_pack.levels + 1) |worn| for (std.enums.values(form_pack.Facing)) |facing| {
            const strip = Him.strip(move, @intCast(worn), facing);
            const veils = [_]u8{ 6, 12, fight_form_alien_mantis.veil_ticks };
            for (0..strip.count) |at| for (veils) |veil| {
                var player: Player = .{ .pos = .{ 0, 0 }, .prev_pos = .{ 0, 0 } };
                player.form = .alien;
                player.gain = @intCast(worn - 1);
                player.alien.held.set = .mantis;
                player.alien.mantis.veil = veil;
                const frame = &Tables.frames[strip.first + at];
                var unseen: Unseen = undefined;
                unseen.begin();
                for (Tables.pieces(frame)) |piece| {
                    const part: Him.Layer = @fromBackingInt(@intCast(piece.layer));
                    if (part == .body or part == .bodyb) unseen.take(piece);
                }
                unseen.fill();
                const now = standing(&player, frame, @intCast(at));
                unseen.veils(&now);
                var buffers: Sorted.Buffers(2 * max_runs, 0) = .{};
                var sorted = buffers.sorted();
                var layer: Layer = undefined;
                layer.begin(.{ 0, 0 });
                unseen.body(&now, Placed{ .pen = layer.lit_pen(), .at = .{ 160, 120 } });
                layer.put(&sorted, 0);
                layer.begin(.{ 0, 0 });
                unseen.line(&now, Placed{ .pen = layer.pen(), .at = .{ 160, 120 } });
                layer.put(&sorted, 0);
                most = @max(most, sorted.n);
            };
        };
    }
    if (most > max_runs or most * 5 < max_runs * 4) {
        std.debug.print("he comes to {d} runs\n", .{most});
        return error.UnseenSprites;
    }
}
