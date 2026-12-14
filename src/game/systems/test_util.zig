//! helpers the game tests share

const std = @import("std");
const engine = @import("engine");
const objects = @import("../entities/objects.zig");
const interactables = @import("../entities/interactables.zig");
const grid = @import("../world/overworld/grid.zig");
const overworld = @import("../world/overworld.zig");
const overworld_types = @import("../world/overworld/types.zig");
const controls = @import("../input/controls.zig");
const lighting = @import("../world/lighting.zig");
const recipes = @import("recipes");
const combat = @import("../fight/combat.zig");
const Game = @import("../Game.zig");
const mob_kinds = @import("../entities/mobs/kinds.zig");
const mob_types = @import("../entities/mobs/types.zig");
const items = @import("../items.zig");

pub fn press(a: controls.Action) controls.Actions {
    var acts: controls.Actions = .empty;
    acts.insert(a);
    return acts;
}

// `item` added and cycled into the left hand
pub fn hold(g: *Game, item: items.Id) void {
    _ = g.inventory.add(item, 1);
    for (0..4) |_| {
        if (g.inventory.held() == item) return;
        g.step(press(.left_hand));
        g.step(.empty);
    }
}

pub fn mob_target(g: *Game, dx: f32) @Vector(2, f32) {
    g.mobs.n = 1;
    still(g, 0);
    const m = g.mobs.middle(0);
    g.player.place(.{ m[0] - dx, m[1] - 26 });
    g.player.dir = .right;
    return m;
}

// mobs of `kinds` on `homes` behind the game's own cover: the world every hand made test stands in
pub fn arena(g: *Game, homes: []const [2]f32, kinds: []const mob_types.Kind) void {
    g.mobs = .init(homes, kinds);
    g.mobs.cover = .overworld;
}

// mob `i` stands still: a recover that never runs out
pub fn still(g: *Game, i: usize) void {
    g.mobs.state[i] = .recover;
    g.mobs.timer[i] = 60_000;
}

// the player's feet middle on `at`
pub fn feet_at(g: *Game, at: @Vector(2, f32)) void {
    g.player.place(at);
    g.player.place(at + at - g.player.feet_middle());
}

pub fn until_lunge(g: *Game) void {
    const h = overworld.baked.mob_homes[0];
    g.player.place(.{ h[0] + 24, h[1] - 14 });
    g.player.dir = .left;
    for (0..200) |_| {
        if (g.mobs.state[0] == .lunge) return;
        g.step(.empty);
    }
}

pub const grazer = mob_kinds.table.get(.grazer);

pub const light1 = combat.spec(.hedgecutter, .light1);

pub fn first_object(kind: objects.Object) usize {
    return std.mem.indexOfScalar(objects.Object, overworld.baked.obj_kind, kind).?;
}

// the player a tile below `p`, facing up at it
pub fn face_from_below(g: *Game, p: @Vector(2, f32)) void {
    g.player.place(.{ p[0], p[1] + engine.layout.tile_px - 24 + 1 });
    g.player.dir = .up;
}

// `a` pressed for a tick, then released
pub fn tap(g: *Game, a: controls.Action) void {
    g.step(.initOne(a));
    g.step(.empty);
}

pub const Ground = union(enum) { surface: overworld_types.Surface, shallow };

// the feet middle of the first tile starting `len` open tiles of `ground` to its right: tests
// find their ground, so a map edit moves them and never breaks them
pub fn ground_run(g: *const Game, ground: Ground, len: usize) @Vector(2, f32) {
    const w = &overworld.baked;
    for (0..grid.h) |y| for (0..grid.w - len) |x| {
        const row = y * grid.w + x;
        const fits = for (row..row + len) |i| {
            if (g.solid[i]) break false;
            const ok = switch (ground) {
                .shallow => w.shallow[i],
                .surface => |s| !w.shallow[i] and w.surface[i] == s,
            };
            if (!ok) break false;
        } else true;
        if (!fits) continue;
        const tile: f32 = engine.layout.tile_px;
        const at: @Vector(2, f32) = .{ @floatFromInt(x), @floatFromInt(y) };
        return (at + @as(@Vector(2, f32), @splat(0.5))) * @as(@Vector(2, f32), @splat(tile));
    };
    unreachable;
}

// the feet middle just below the well's foot, in its reach
pub fn by_well() @Vector(2, f32) {
    const kinds = overworld.baked.interactable_kind;
    const at = std.mem.indexOfScalar(interactables.Interactable, kinds, .well).?;
    const r = interactables.foot(.well, overworld.baked.interactable_pos[at]);
    return .{ r[0] + r[2] / 2, r[1] + r[3] + 4 };
}

pub const Heard = std.enums.EnumArray(recipes.Id, u32);

// how many ticks each sound played over `ticks` of `a`
pub fn heard_over(g: *Game, a: controls.Actions, ticks: usize) Heard {
    var n: Heard = .initFill(0);
    for (0..ticks) |_| {
        g.step(a);
        var it = g.sounds.iterator();
        while (it.next()) |e| n.getPtr(e.sound).* += 1;
    }
    return n;
}

// a wall tile `tiles` tiles from mob 0's middle along `way`
pub fn wall_by(g: *Game, way: @Vector(2, f32), tiles: f32) void {
    const m = g.mobs.middle(0);
    const px = tiles * engine.layout.tile_px;
    g.solid[overworld.tile_index(.{ m[0] + way[0] * px, m[1] + way[1] * px })] = true;
}

pub const night_walk_ticks = 300;

// a night walk in the rain with the lantern: running, turning, rolls and swings, so mobs,
// particles, clouds, sounds and the swing state all move (determinism and dump tests)
pub fn night_walk() Game {
    var g = Game.init();
    g.teleport(26, 30);
    g.day_tick = 22 * lighting.ticks_per_hour;
    hold(&g, .lantern);
    g.weather_forced = .{ .kind = .rain, .strength = 1 };
    return g;
}

pub fn night_walk_input(i: usize) controls.Actions {
    var run = press(.right);
    run.insert(.run);
    var in: controls.Actions = if (i < night_walk_ticks / 2) run else .empty;
    if (i % 11 < 3) in.insert(.up);
    if (i % 50 == 10) in = press(.roll);
    if (i % 70 == 30) in = press(.attack);
    return in;
}
