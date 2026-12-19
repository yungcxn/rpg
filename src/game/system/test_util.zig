//! helpers the game tests share

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const entity_object = @import("../entity/object.zig");
const interactable = @import("../entity/interactable.zig");
const world_grid = @import("../world/grid.zig");
const game_overworld = @import("../overworld.zig");
const world_ground = @import("../world/ground.zig");
const input_control = @import("../input/control.zig");
const lighting = @import("../world/lighting.zig");
const recipe = @import("recipe");
const class = @import("../fight/class.zig");
const Game = @import("../Game.zig");
const mob_kind = @import("../entity/mob/kind.zig");
const entity_mob = @import("../entity/mob.zig");
const game_item = @import("../item.zig");
const Blow = @import("weapon/Blow.zig");
const Context = @import("weapon/Context.zig");

pub fn context(game: *Game) Context {
    return .of(game.make_scene(), &game.runs.knocks);
}

/// as a cut hook gets it
pub fn blow(mob: u8, from: @Vector(2, f32)) Blow {
    const at = fixed.from_floats(from);
    return .{ .mob = mob, .from = at, .back = false, .taken = 1, .breaks = false };
}

pub fn press(action: input_control.Action) input_control.Actions {
    var acts: input_control.Actions = .empty;
    acts.insert(action);
    return acts;
}

// `id` added and cycled into the left hand
pub fn hold(game: *Game, id: game_item.Id) void {
    _ = game.inventory.add(id, 1);
    for (0..4) |_| {
        if (game.inventory.held() == id) return;
        game.step(press(.left_hand));
        game.step(.empty);
    }
}

pub fn mob_target(game: *Game, dx: f32) @Vector(2, f32) {
    game.mobs.n = 1;
    still(game, 0);
    const middle = fixed.to_float(game.mobs.middle(0));
    game.player.place(fixed.from_floats(.{ middle[0] - dx, middle[1] - 26 }));
    game.player.dir = .right;
    return middle;
}

// mobs of `kinds` on `homes` behind the game's own cover: the world every hand made test stands in
pub fn arena(game: *Game, homes: []const [2]i32, kinds: []const entity_mob.Kind) void {
    game.mobs = .init(homes, kinds);
}

// mob `i` stands still: a recover that never runs out
pub fn still(game: *Game, i: usize) void {
    game.mobs.state[i] = .recover;
    game.mobs.timer[i] = 60_000;
}

// FIXME wpx: blow, mob_target, feet_at, ground_run, by_well take or give float px and
//   every caller bridges (test_interact, test_onlooker, test_health, test_ground, test_special,
//   test_mob, test_swing, heart_piece); fix: subpixel or whole px helpers, fixed.from_px
// the player's feet middle on `at`
pub fn feet_at(game: *Game, at: @Vector(2, f32)) void {
    game.player.place(fixed.from_floats(at));
    const feet = fixed.to_float(game.player.feet_middle());
    game.player.place(fixed.from_floats(at + at - feet));
}

pub fn until_lunge(game: *Game) void {
    const home = game_overworld.built.mob_homes[0];
    game.player.place(fixed.from_px(.{ home[0] + 24, home[1] - 14 }));
    game.player.dir = .left;
    for (0..200) |_| {
        if (game.mobs.state[0] == .lunge) return;
        game.step(.empty);
    }
}

pub const grazer = mob_kind.table.get(.grazer);

pub const light1 = class.spec(.hedgecutter, .light1);

pub fn first_object(kind: entity_object.Id) u16 {
    return @intCast(
        std.mem.indexOfScalar(entity_object.Id, game_overworld.built.obj_kind, kind).?,
    );
}

// FIXME wpx: a stale line above the doc comment; fix: delete it
// the player a tile below `spot`, facing up at it
/// facing up at the tile whose corner is the whole px `spot`
pub fn face_from_below(game: *Game, spot: [2]i32) void {
    const below = spot[1] + layout.tile_px - 24 + 1;
    game.player.place(fixed.from_px(.{ spot[0], below }));
    game.player.dir = .up;
}

// then released
pub fn tap(game: *Game, action: input_control.Action) void {
    game.step(.initOne(action));
    game.step(.empty);
}

pub const Ground = union(enum) { surface: world_ground.Surface, shallow };

// the feet middle of the first tile starting `len` open tiles of `ground` to its right: tests
// find their ground, so a map edit moves them and never breaks them
pub fn ground_run(game: *const Game, ground: Ground, len: usize) @Vector(2, f32) {
    const baked = &game_overworld.built;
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
        const tile: f32 = layout.tile_px;
        const at: @Vector(2, f32) = .{ @floatFromInt(x), @floatFromInt(y) };
        return (at + @as(@Vector(2, f32), @splat(0.5))) * @as(@Vector(2, f32), @splat(tile));
    };
    unreachable;
}

// the feet middle just below the well's foot, in its reach
pub fn by_well() @Vector(2, f32) {
    const kinds = game_overworld.built.interactable_kind;
    const at = std.mem.indexOfScalar(interactable.Kind, kinds, .well).?;
    const well_foot = interactable.foot(.well, game_overworld.built.interactable_pos[at]);
    const middle = well_foot[0] + @divFloor(well_foot[2], 2);
    const below = @Vector(2, i32){ middle, well_foot[1] + well_foot[3] + 4 };
    return @floatFromInt(below);
}

pub const Heard = std.enums.EnumArray(recipe.Id, u32);

// how many ticks each sound played over `ticks` of `actions`
pub fn heard_over(game: *Game, actions: input_control.Actions, ticks: usize) Heard {
    var counts: Heard = .initFill(0);
    for (0..ticks) |_| {
        game.step(actions);
        var played = game.sounds.iterator();
        while (played.next()) |entry| counts.getPtr(entry.sound).* += 1;
    }
    return counts;
}

// a wall tile `tiles` tiles from mob 0's middle along `way`
pub fn wall_by(game: *Game, way: @Vector(2, i32), tiles: i32) void {
    const by = way * @as(@Vector(2, i32), @splat(tiles * layout.tile_px));
    game.solid[game_overworld.tile_index(fixed.px(game.mobs.middle(0)) + by)] = true;
}

pub const night_walk_ticks = 300;

// a night walk in the rain with the lantern: running, turning, rolls and swings, so mobs,
// particles, clouds, sounds and the swing state all move (determinism and dump tests)
pub fn night_walk() Game {
    var game = Game.init();
    game.teleport(26, 30);
    game.day_tick = 22 * lighting.ticks_per_hour;
    hold(&game, .lantern);
    game.weather_forced = .{ .kind = .rain, .strength = 1 };
    return game;
}

pub fn night_walk_input(i: usize) input_control.Actions {
    var run = press(.right);
    run.insert(.run);
    var in: input_control.Actions = if (i < night_walk_ticks / 2) run else .empty;
    if (i % 11 < 3) in.insert(.up);
    if (i % 50 == 10) in = press(.roll);
    if (i % 70 == 30) in = press(.attack);
    return in;
}
