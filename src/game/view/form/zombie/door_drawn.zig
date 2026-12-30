//! Between Us as drawn: the door beside him, its dents by the pen, its fires, what it leaves

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Player = @import("../../../Player.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const door_dents = @import("../../../art/form/zombie/door_dents.zig");
const zombie_door_places = @import("../../../art/form/zombie/door_places.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_door = @import("../../../player/form/zombie/door.zig");
const fight_form_zombie_door = @import("../../../fight/form/zombie/door.zig");
const Wet = @import("../../../overworld/Wet.zig");
const Door = @import("../../../system/weapon/Door.zig");
const Layer = @import("../../fight/Layer.zig");
const dug = @import("dug.zig");
const laid = @import("laid.zig");

const Tables = zombie_pack.Tables;
const Fire = Tables.Of(.fire);
const Fx = Door.Fx;

// the runs all dents of the last level come to (the test below)
const dents_most = 100;
const fires_on_door = 7;
const fires_on_ground = 15;
const pieces_most = 3;
pub const max_sprites = dents_most + fires_on_door + pieces_most + 3 + 2 +
    fires_on_ground * Door.marks_most;
pub const max_ground = Door.marks_most;

// between him (0), the thorn that grows out of him (.06) and what stands beside him
const beside = 0.12;
const a_little = 0.01;

pub fn add(
    sorted: *Sorted,
    player: *const Player,
    feet: [2]f32,
    key: f32,
    tick: u64,
) void {
    const leaf = player_form_zombie_door.leaf(player);
    for (Tables.pieces(leaf.frame())) |piece| {
        const nudge: f32 = switch (layer_of(piece.layer)) {
            .udoor => -beside,
            .door => beside,
            .air => -beside - 3 * a_little,
        };
        const drawn = player_form_zombie.placed_piece(piece, feet, leaf.flip);
        sorted.add_keyed(whitened(player, drawn), key + nudge);
    }
    for (zombie_door_places.fires(leaf.level, leaf.nth()), 0..) |*fire, nth| {
        const base: f32 = if (fire.over_him) beside else -beside;
        const side: f32 = if (fire.seen) 2 * a_little else -2 * a_little;
        add_fire(sorted, fire, feet, leaf.flip, key + base + side, tick, nth);
    }
    add_fist(sorted, player, feet, key, tick);
}

fn layer_of(own: u8) player_form_zombie_door.Slab.Layer {
    return @fromBackingInt(@intCast(own));
}

const flash_ticks = 4;

// a blow has just met the wood: white between its lines
fn whitened(player: *const Player, drawn: layout.Sprite) layout.Sprite {
    const door = &player.zombie.door;
    if (door.deep == 0 or door.since_blow >= flash_ticks) return drawn;
    return player_form_zombie.white(drawn);
}

// the fist that comes out of the gap: before him only as he looks at us, behind the door always
fn add_fist(sorted: *Sorted, player: *const Player, feet: [2]f32, key: f32, tick: u64) void {
    if (player.mode != .attack or fight_form_zombie_door.act_of(player.move) != .punches) return;
    const since = player.mode_ticks -| fight_form_zombie_door.fist_from;
    const own = player_form_zombie_door.level_of(player);
    const side = player_form_zombie.facing(player);
    const out = Fx.ticks(.fist, own, side);
    if (player.mode_ticks < fight_form_zombie_door.fist_from or since >= out) return;
    const strip = Fx.strip(.fist, own, side);
    const at = Tables.frame_at(strip, since);
    const flip = player.dir == .left;
    const nudge: f32 = if (side == .down) beside - 4 * a_little else -beside + 4 * a_little;
    for (Tables.pieces(&Tables.frames[strip.first + at])) |piece| {
        sorted.add_keyed(player_form_zombie.placed_piece(piece, feet, flip), key + nudge);
    }
    if (own != zombie_pack.levels) return;
    for (zombie_door_places.left_fires(nth_left(strip.first + at)), 0..) |*fire, nth| {
        add_fire(sorted, fire, feet, flip, key + nudge + a_little, tick, nth);
    }
}

// the frame of the last level's leavings it is
fn nth_left(frame: usize) usize {
    return frame - player_form_zombie.first_of(Fx, zombie_pack.levels);
}

fn add_fire(
    sorted: *Sorted,
    fire: *const zombie_door_places.Fire,
    feet: [2]f32,
    flip: bool,
    key: f32,
    tick: u64,
    nth: usize,
) void {
    const strip = Fire.strip(tongue_of(fire.high), 1, .right);
    const frame_ticks = 2;
    const apart = 5;
    const at = (tick / frame_ticks + nth * apart) % tongue_frames;
    const foot = foot_of(fire, feet, flip);
    for (Tables.pieces(&Tables.frames[strip.first + at])) |piece| {
        const drawn = player_form_zombie.placed_piece(piece, foot, flip);
        sorted.add_keyed(cell.unlit(drawn), key);
    }
}

fn foot_of(fire: *const zombie_door_places.Fire, feet: [2]f32, flip: bool) [2]f32 {
    const place = zombie_door_places.of_tenths(fire.at);
    const across: f32 = @floatCast(if (flip) -place[0] else place[0]);
    const down: f32 = @floatCast(place[1]);
    return .{ feet[0] + @round(across), feet[1] + @round(down) };
}

// every tongue burns as many frames
const tongue_frames = blk: {
    const count = Fire.strip(.tongue5, 1, .right).count;
    for (std.enums.values(Fire.Move)) |move| {
        if (Fire.strip(move, 1, .right).count != count) @compileError("a tongue of another length");
    }
    break :blk count;
};

// the tongue nearest to `high` px
fn tongue_of(high: u8) Fire.Move {
    return switch (high) {
        0...5 => .tongue5,
        6...7 => .tongue7,
        8...9 => .tongue9,
        10...11 => .tongue11,
        12...13 => .tongue13,
        14...16 => .tongue15,
        17...19 => .tongue18,
        20...22 => .tongue21,
        else => .tongue24,
    };
}

pub fn add_dents(
    sorted: *Sorted,
    player: *const Player,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,
) void {
    const dents = player.zombie.door.dents;
    if (dents == 0) return;
    const leaf = player_form_zombie_door.leaf(player);
    const slab = zombie_door_places.slab(leaf.level, leaf.nth());
    var shape: ZombieShape = undefined;
    shape.clear();
    door_dents.draw(&shape, leaf.level, dents, .{
        .at = zombie_door_places.in_px(slab.at),
        .along = zombie_door_places.in_ones(slab.along),
        .across = zombie_door_places.in_ones(slab.across),
    });
    var layer: Layer = undefined;
    layer.begin(cam);
    laid.lay(&shape, layer.lit_pen(), feet, leaf.flip);
    layer.put(sorted, key + @as(f32, if (slab.over_him) beside else -beside) + a_little);
}

pub fn add_marks(sorted: *Sorted, run: *const Door, wet: Wet, tick: u64) void {
    for (&run.marks) |*mark| {
        const at = mark.at_frame() orelse continue;
        const strip = mark.strip();
        const feet = [2]f32{ @floatFromInt(mark.at[0]), @floatFromInt(mark.at[1]) };
        for (Tables.pieces(&Tables.frames[strip.first + at])) |piece| {
            dug.lay(sorted, piece, feet, mark.flip);
        }
        if (mark.level != zombie_pack.levels) continue;
        const frame = mark.age / 2;
        for (zombie_door_places.left_fires(nth_left(strip.first)), 0..) |*fire, nth| {
            if (frame < fire.from or frame >= fire.to) continue;
            const down: f32 = @floatCast(zombie_door_places.of_tenths(fire.at)[1]);
            const foot = foot_of(fire, feet, mark.flip);
            if (wet.is_seen_water(.{ @intFromFloat(foot[0]), @intFromFloat(foot[1]) })) continue;
            add_fire(sorted, fire, feet, mark.flip, feet[1] + down, tick, nth);
        }
    }
}

test "door drawn: its dents keep to their sprites on every frame of every level" {
    const Game = @import("../../../Game.zig");
    var game = Game.init_plain();
    const player = &game.player;
    player.form = .zombie;
    player.zombie.held.set = .door;
    player.zombie.door.stands = fight_form_zombie_door.takes;
    var most: usize = 0;
    var buffers: Sorted.Buffers(dents_most + 1, 0) = .{};
    for (1..zombie_pack.levels + 1) |level| {
        player.zombie.held.levels.set(.door, @intCast(level));
        player.zombie.door.dents = fight_form_zombie_door.dents_most[level - 1];
        const falls = [_]@TypeOf(player.move){
            .heavy,
            fight_form_zombie_door.leaps,
            fight_form_zombie_door.topples,
        };
        for (falls) |move| {
            player.mode = .attack;
            player.move = move;
            for (0..96) |ticks| for (std.enums.values(@TypeOf(player.dir))) |dir| {
                player.mode_ticks = @intCast(ticks);
                player.dir = dir;
                var sorted = buffers.sorted();
                add_dents(&sorted, player, .{ 200, 120 }, 0, .{ 0, 0 });
                most = @max(most, sorted.n);
            };
        }
    }
    if (most > dents_most or most * 2 < dents_most) {
        std.debug.print("the dents come to {d} runs\n", .{most});
        return error.RunsMeasured;
    }
}

test "door drawn: what the last level leaves burns on its own frames, a crumb never" {
    const t = std.testing;
    const moves = [_]Fx.Move{ .burnt0, .burnt1, .burnt2, .crumb1 };
    for (moves, [_]usize{ 2, 11, 15, 0 }) |move, count| {
        const strip = Fx.strip(move, zombie_pack.levels, .right);
        const burning = zombie_door_places.left_fires(nth_left(strip.first));
        try t.expectEqual(count, burning.len);
    }
}
