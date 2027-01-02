//! helpers the game tests share

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const hurt = @import("fight/hurt.zig");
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
const Player = @import("../Player.zig");
const combat = @import("../fight/combat.zig");
const Arm = @import("../art/form/cyborg/arm_band.zig").Arm;
const Mobs = @import("../entity/Mobs.zig");
const mob_kind = @import("../entity/mob/kind.zig");
const entity_mob = @import("../entity/mob.zig");
const game_item = @import("../item.zig");
const Blow = @import("weapon/Blow.zig");
const Context = @import("weapon/Context.zig");

pub fn context(game: *Game) Context {
    return .of(game.make_scene(), &game.runs.knocks);
}

/// as a cut hook gets it
/// a blow from `from` (subpixels)
pub fn blow(mob: u8, from: @Vector(2, i32)) Blow {
    return .{ .mob = mob, .from = from, .back = false, .went_in = true, .breaks = false };
}

/// a small blow from his right goes in, as any foe's does
pub fn strike_him(game: *Game) void {
    const from = game.player.feet_middle() + fixed.from_px(.{ 20, 0 });
    hurt.take(game.make_scene(), 1, from);
}

pub fn press(action: input_control.Action) input_control.Actions {
    var acts: input_control.Actions = .empty;
    acts.insert(action);
    return acts;
}

/// `fighter` in hand at `level`, whatever form it is of
pub fn wields(game: *Game, fighter: combat.Weapon, level: u2) void {
    const player = &game.player;
    game.skilltree.arms_undrawn = true;
    game.skilltree.set_blade_level(fighter, level);
    player.sets.levels = game.skilltree.vampire_sets();
    player.hats.levels = game.skilltree.hat_levels();
    player.beast.held.levels = game.skilltree.beast_levels();
    player.alien.held.levels = game.skilltree.alien;
    player.zombie.body = @intCast(game.skilltree.level(.thorn));
    player.zombie.held.levels = game.skilltree.zombie_levels();
    const of_forms = .{
        .{ .vampire, "sets" },  .{ .pirate, "hats" }, .{ .wolf, "beast" }, .{ .alien, "alien" },
        .{ .zombie, "zombie" },
    };
    inline for (of_forms) |of| {
        const held = if (@hasField(@FieldType(Player, of[1]), "held"))
            &@field(player, of[1]).held
        else
            &@field(player, of[1]);
        for (std.enums.values(@FieldType(@TypeOf(held.*), "set"))) |set| {
            const was = held.set;
            held.set = set;
            if (held.weapon() == fighter) {
                player.form = of[0];
                return;
            }
            held.set = was;
        }
    }
    if (std.meta.stringToEnum(Arm, @tagName(fighter))) |arm| {
        player.form = .cyborg;
        player.arms.held = arm;
        return;
    }
    std.debug.assert(class.by_weapon.getPtrConst(fighter).bag);
    player.weapon = fighter;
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

pub fn mob_target(game: *Game, dx: i32) @Vector(2, i32) {
    game.mobs.n = 1;
    still(game, 0);
    const middle = game.mobs.middle(0);
    game.player.place(middle + fixed.from_px(.{ -dx, -26 }));
    game.player.dir = .right;
    return middle;
}

// mobs of `kinds` on `homes` behind the game's own cover: the world every hand made test stands in
pub fn arena(game: *Game, homes: []const [2]i32, kinds: []const entity_mob.Kind) void {
    game.mobs = .init(homes, kinds);
}

// mob `i` is a `kind` now, with the row of its own such a one keeps
pub fn become(game: *Game, i: usize, kind: entity_mob.Kind) void {
    game.mobs.kind[i] = kind;
    game.mobs.join_tables(i);
}

// mob `i` stands still: a recover that never runs out
pub fn still(game: *Game, i: usize) void {
    game.mobs.state[i] = .recover;
    game.mobs.timer[i] = 60_000;
}

/// the player's feet middle on `at` (subpixels)
pub fn feet_at(game: *Game, at: @Vector(2, i32)) void {
    game.player.place(at);
    game.player.place(at + at - game.player.feet_middle());
}

/// shallow water all round, for `feet_at`
pub fn open_sea() @Vector(2, i32) {
    const grids = game_overworld.grids;
    const w = world_grid.w;
    outer: for (w * 4..grids.high.len - w * 4) |i| {
        if (i % w < 4 or i % w > w - 10) continue;
        for (0..9) |x| {
            if (!grids.shallow.isSet(i + x) or grids.solid.isSet(i + x)) continue :outer;
        }
        return Mobs.tile_mid(.{ @intCast(i % w), @intCast(i / w) });
    }
    unreachable;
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

/// the big foe the weapons are tested on: what lifts, drags or throws stops at it
pub const big: entity_mob.Kind = .ogre;
pub const grazer = mob_kind.table.get(.grazer);

pub const light1 = class.spec(.hedgecutter, .light1);

pub fn first_object(kind: entity_object.Id) u16 {
    return @intCast(
        std.mem.indexOfScalar(entity_object.Id, game_overworld.built.obj_kind, kind).?,
    );
}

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
pub fn ground_run(game: *const Game, ground: Ground, len: usize) @Vector(2, i32) {
    const grids = game_overworld.grids;
    for (0..world_grid.h) |y| for (0..world_grid.w - len) |x| {
        const row = y * world_grid.w + x;
        const fits = for (row..row + len) |i| {
            if (game.solid.isSet(i)) break false;
            const ok = switch (ground) {
                .shallow => grids.shallow.isSet(i),
                .surface => |surface| !grids.shallow.isSet(i) and grids.surface[i] == surface,
            };
            if (!ok) break false;
        } else true;
        if (!fits) continue;
        const tile: @Vector(2, i32) = @splat(layout.tile_px);
        const at: @Vector(2, i32) = .{ @intCast(x), @intCast(y) };
        return fixed.from_px(at * tile + tile / @as(@Vector(2, i32), @splat(2)));
    };
    unreachable;
}

// the feet middle just below the well's foot, in its reach
pub fn by_well() @Vector(2, i32) {
    const kinds = game_overworld.built.interactable_kind;
    const at = std.mem.indexOfScalar(interactable.Kind, kinds, .well).?;
    const well_foot = interactable.foot(.well, game_overworld.built.interactable_pos[at]);
    const middle = well_foot[0] + @divFloor(well_foot[2], 2);
    const below = @Vector(2, i32){ middle, well_foot[1] + well_foot[3] + 4 };
    return fixed.from_px(below);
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
    game.solid.set(game_overworld.tile_index(fixed.px(game.mobs.middle(0)) + by));
}

pub const night_walk_ticks = 300;

// a night walk in the rain with the lantern: running, turning, rolls and swings, so mobs,
// particles, clouds, sounds and the swing state all move (determinism and dump tests)
pub fn night_walk() Game {
    var game = Game.init();
    game.teleport(26, 30);
    game.counters.day_tick = 22 * lighting.ticks_per_hour;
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

/// his feet are smaller than a tile: where they fit he goes from tile to tile
pub fn goes_round(solid: *const world_grid.Tiles.Solid, from: [2]i32, to: [2]i32) !bool {
    const gpa = std.testing.allocator;
    var seen: world_grid.Tiles.Solid = solid.*;
    var open: std.ArrayList([2]i32) = .empty;
    defer open.deinit(gpa);
    try open.append(gpa, from);
    while (open.pop()) |at| {
        if (at[0] == to[0] and at[1] == to[1]) return true;
        if (world_grid.Tiles.is_solid_in(&seen, at[0], at[1])) continue;
        seen.set(@intCast(at[1] * world_grid.w + at[0]));
        for ([_][2]i32{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |way| {
            try open.append(gpa, .{ at[0] + way[0], at[1] + way[1] });
        }
    }
    return false;
}
