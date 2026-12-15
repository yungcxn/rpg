//! helpers the game tests share

const std = @import("std");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const entities_objects = @import("../entities/objects.zig");
const entities_interactables = @import("../entities/interactables.zig");
const world_grid = @import("../world/grid.zig");
const overworld = @import("../overworld.zig");
const world_ground = @import("../world/ground.zig");
const input_controls = @import("../input/controls.zig");
const world_lighting = @import("../world/lighting.zig");
const recipes = @import("recipes");
const fight_classes = @import("../fight/classes.zig");
const Game = @import("../Game.zig");
const entities_mobs_kinds = @import("../entities/mobs/kinds.zig");
const entities_mobs_types = @import("../entities/mobs/types.zig");
const items = @import("../items.zig");
const WeaponsBlow = @import("weapons/Blow.zig");
const WeaponsContext = @import("weapons/Context.zig");

/// what a weapon system's hook reads of `game`
pub fn context(game: *Game) WeaponsContext {
    return .{ .scene = game.make_scene(), .knocks = &game.runs.knocks };
}

/// a plain blow landed on mob `mob` from `from`, as a cut hook gets it
pub fn blow(mob: usize, from: @Vector(2, f32)) WeaponsBlow {
    return .{ .mob = mob, .from = from, .back = false, .taken = 1, .breaks = false };
}

pub fn press(action: input_controls.Action) input_controls.Actions {
    var acts: input_controls.Actions = .empty;
    acts.insert(action);
    return acts;
}

// `item` added and cycled into the left hand
pub fn hold(game: *Game, item: items.Id) void {
    _ = game.inventory.add(item, 1);
    for (0..4) |_| {
        if (game.inventory.held() == item) return;
        game.step(press(.left_hand));
        game.step(.empty);
    }
}

pub fn mob_target(game: *Game, dx: f32) @Vector(2, f32) {
    game.mobs.n = 1;
    still(game, 0);
    const middle = game.mobs.middle(0);
    game.player.place(.{ middle[0] - dx, middle[1] - 26 });
    game.player.dir = .right;
    return middle;
}

// mobs of `kinds` on `homes` behind the game's own cover: the world every hand made test stands in
pub fn arena(game: *Game, homes: []const [2]f32, kinds: []const entities_mobs_types.Kind) void {
    game.mobs = .init(homes, kinds);
}

// mob `i` stands still: a recover that never runs out
pub fn still(game: *Game, i: usize) void {
    game.mobs.state[i] = .recover;
    game.mobs.timer[i] = 60_000;
}

// the player's feet middle on `at`
pub fn feet_at(game: *Game, at: @Vector(2, f32)) void {
    game.player.place(at);
    game.player.place(at + at - game.player.feet_middle());
}

pub fn until_lunge(game: *Game) void {
    const home = overworld.baked.mob_homes[0];
    game.player.place(.{ home[0] + 24, home[1] - 14 });
    game.player.dir = .left;
    for (0..200) |_| {
        if (game.mobs.state[0] == .lunge) return;
        game.step(.empty);
    }
}

pub const grazer = entities_mobs_kinds.table.get(.grazer);

pub const light1 = fight_classes.spec(.hedgecutter, .light1);

pub fn first_object(kind: entities_objects.Object) usize {
    return std.mem.indexOfScalar(entities_objects.Object, overworld.baked.obj_kind, kind).?;
}

// the player a tile below `p`, facing up at it
pub fn face_from_below(game: *Game, spot: @Vector(2, f32)) void {
    game.player.place(.{ spot[0], spot[1] + engine_shaders_layout.tile_px - 24 + 1 });
    game.player.dir = .up;
}

// `a` pressed for a tick, then released
pub fn tap(game: *Game, action: input_controls.Action) void {
    game.step(.initOne(action));
    game.step(.empty);
}

pub const Ground = union(enum) { surface: world_ground.Surface, shallow };

// the feet middle of the first tile starting `len` open tiles of `ground` to its right: tests
// find their ground, so a map edit moves them and never breaks them
pub fn ground_run(game: *const Game, ground: Ground, len: usize) @Vector(2, f32) {
    const baked = &overworld.baked;
    for (0..world_grid.h) |y| for (0..world_grid.w - len) |x| {
        const row = y * world_grid.w + x;
        const fits = for (row..row + len) |i| {
            if (game.solid[i]) break false;
            const ok = switch (ground) {
                .shallow => baked.shallow[i],
                .surface => |surface| !baked.shallow[i] and baked.surface[i] == surface,
            };
            if (!ok) break false;
        } else true;
        if (!fits) continue;
        const tile: f32 = engine_shaders_layout.tile_px;
        const at: @Vector(2, f32) = .{ @floatFromInt(x), @floatFromInt(y) };
        return (at + @as(@Vector(2, f32), @splat(0.5))) * @as(@Vector(2, f32), @splat(tile));
    };
    unreachable;
}

// the feet middle just below the well's foot, in its reach
pub fn by_well() @Vector(2, f32) {
    const kinds = overworld.baked.interactable_kind;
    const at = std.mem.indexOfScalar(entities_interactables.Interactable, kinds, .well).?;
    const well_foot = entities_interactables.foot(.well, overworld.baked.interactable_pos[at]);
    return .{ well_foot[0] + well_foot[2] / 2, well_foot[1] + well_foot[3] + 4 };
}

pub const Heard = std.enums.EnumArray(recipes.Id, u32);

// how many ticks each sound played over `ticks` of `a`
pub fn heard_over(game: *Game, actions: input_controls.Actions, ticks: usize) Heard {
    var counts: Heard = .initFill(0);
    for (0..ticks) |_| {
        game.step(actions);
        var played = game.sounds.iterator();
        while (played.next()) |entry| counts.getPtr(entry.sound).* += 1;
    }
    return counts;
}

// a wall tile `tiles` tiles from mob 0's middle along `way`
pub fn wall_by(game: *Game, way: @Vector(2, f32), tiles: f32) void {
    const middle = game.mobs.middle(0);
    const px = tiles * engine_shaders_layout.tile_px;
    game.solid[overworld.tile_index(.{ middle[0] + way[0] * px, middle[1] + way[1] * px })] = true;
}

pub const night_walk_ticks = 300;

// a night walk in the rain with the lantern: running, turning, rolls and swings, so mobs,
// particles, clouds, sounds and the swing state all move (determinism and dump tests)
pub fn night_walk() Game {
    var game = Game.init();
    game.teleport(26, 30);
    game.day_tick = 22 * world_lighting.ticks_per_hour;
    hold(&game, .lantern);
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    return game;
}

pub fn night_walk_input(i: usize) input_controls.Actions {
    var run = press(.right);
    run.insert(.run);
    var in: input_controls.Actions = if (i < night_walk_ticks / 2) run else .empty;
    if (i % 11 < 3) in.insert(.up);
    if (i % 50 == 10) in = press(.roll);
    if (i % 70 == 30) in = press(.attack);
    return in;
}
