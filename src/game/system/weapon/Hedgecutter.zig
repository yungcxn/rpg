//! Hedgecutter in play: Hedge wall, its level 3 perk, brambles a honing finisher raises

// kb/design/weapons.txt class perks: the brambles stand 5 s, mobs cannot pass them and snag on them
// for thorn damage once a wall; the player walks through (the agent's pick, 2026-12-09)
const std = @import("std");
const engine_fixed = @import("engine:fixed.zig");
const EntityMobs = @import("../../entity/Mobs.zig");
const half_tile = engine_shader_layout.tile_px / 2;
const overworld = @import("../../overworld.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const art_ground = @import("../../art/ground.zig");
const art_prop = @import("../../art/prop.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const world_grid = @import("../../world/grid.zig");
const Context = @import("Context.zig");

const Hedgecutter = @This();

pub const max = 4;
pub const tiles = 3;
pub const ticks = 5 * engine_shader_layout.ticks_per_second;
// the look by age: two rise frames, the bramble, then it dries, sags and leaves stubs
pub const rise_frame = 4;
const dry_from = ticks - 60;
pub const sag_from = ticks - 24;
// the stubs no longer hold a mob
pub const stubs_from = ticks - 10;
pub const thorn_hp = 10;
const rise_clods = 4;
const snag_bits = 6;
const wither_bits = 3;

pub const Wall = struct {
    at: [tiles][2]u8 = @splat(.{ 0, 0 }),
    // the brambles risen, and those whose tile still has a mob on it
    up: std.StaticBitSet(tiles) = .empty,
    waiting: std.StaticBitSet(tiles) = .empty,
    // the wall's age as each bramble rose
    rose: [tiles]u16 = @splat(0),
    age: u16 = ticks,
    snagged: EntityMobs.Set = .empty,

    pub fn stands(self: Wall) bool {
        return self.age < ticks;
    }

    pub const live = stands;

    pub fn holds(self: Wall) bool {
        return self.age < stubs_from;
    }
};

walls: @import("engine:data/Pool.zig").Pool(Wall, max) = .{},

/// the swing's first blow landed: with the level 3 node a honing finisher raises the wall
pub fn landed(self: *Hedgecutter, context: Context, box: [4]i32) void {
    const scene = context.scene;
    if (scene.edge.honed and scene.skilltree.has_class_art(.hedgecutter)) self.raise(scene, box);
}

pub fn holding(self: *const Hedgecutter) bool {
    for (self.walls.items) |wall| if (wall.holds()) return true;
    return false;
}

pub fn fence(self: *const Hedgecutter, solid: *world_grid.Tiles.Solid) void {
    for (self.walls.items) |wall| {
        if (!wall.holds()) continue;
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| solid[tile_index(wall.at[k])] = true;
    }
}

/// `solid` as the mobs meet it: while a wall holds, a copy in `out` with its brambles set
pub fn fenced(
    self: *const Hedgecutter,
    solid: *const world_grid.Tiles.Solid,
    out: *world_grid.Tiles.Solid,
) *const world_grid.Tiles.Solid {
    if (!self.holding()) return solid;
    out.* = solid.*;
    self.fence(out);
    return out;
}

/// a honing finisher's blade `box` lays the line across the way the player faces, on the free
/// tiles; a bramble whose tile has a mob on it snags it and rises once it is knocked clear
pub fn raise(self: *Hedgecutter, scene: Scene, box: [4]i32) void {
    const tile_size: engine_fixed.Vec = @splat(engine_shader_layout.tile_px);
    const center = @divFloor(engine_fixed.px(engine_fixed.middle(box)), tile_size);
    const across: [2]i32 = switch (scene.player.dir) {
        .left, .right => .{ 0, 1 },
        .up, .down => .{ 1, 0 },
    };
    var wall: Wall = .{ .age = 0 };
    for (0..tiles) |k| {
        const side: i32 = @as(i32, @intCast(k)) - 1;
        const tile = [2]i32{ center[0] + across[0] * side, center[1] + across[1] * side };
        const inside = tile[0] >= 0 and tile[1] >= 0 and tile[0] < world_grid.w and
            tile[1] < world_grid.h;
        if (!inside) continue;
        const at = [2]u8{ @intCast(tile[0]), @intCast(tile[1]) };
        wall.at[k] = at;
        const i = tile_index(at);
        if (!scene.solid[i] and !overworld.baked.shallow[i]) wall.waiting.set(k);
    }
    if (wall.waiting.count() == 0) return;
    rise_clear(scene, &wall);
    self.walls.take().* = wall;
}

/// waiting brambles rise on cleared tiles; a mob pressing on a holding bramble snags, once a wall
pub fn after_mobs(self: *Hedgecutter, context: Context) void {
    const scene = context.scene;
    for (&self.walls.items) |*wall| {
        if (!wall.stands()) continue;
        wall.age += 1;
        if (wall.age == dry_from) wither(scene, wall);
        if (!wall.holds()) continue;
        if (wall.age < dry_from) rise_clear(scene, wall);
        var up_tiles = wall.up.iterator(.{});
        while (up_tiles.next()) |k| _ = mob_on(scene, wall, grown(tile_box(wall.at[k])));
    }
}

fn rise_clear(scene: Scene, wall: *Wall) void {
    var waiting = wall.waiting.iterator(.{});
    while (waiting.next()) |k| {
        const box = tile_box(wall.at[k]);
        if (mob_on(scene, wall, box)) continue;
        wall.waiting.unset(k);
        wall.up.set(k);
        wall.rose[k] = wall.age;
        scene.parts.burst(.clod, bramble_foot(box), 1, rise_clods, 1.2, 1.3);
        scene.play_at(.hedge_rise, (box[0] + half_tile) * engine_fixed.one);
    }
}

// snags each unsnagged mob whose feet touch `box`; true when one was there
fn mob_on(scene: Scene, wall: *Wall, box: [4]i32) bool {
    var found = false;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i) or !engine_fixed.overlaps(box, scene.mobs.base_of(i))) continue;
        found = true;
        if (wall.snagged.isSet(i)) continue;
        wall.snagged.set(i);
        snag(scene, i, engine_fixed.middle(box));
    }
    return found;
}

fn snag(scene: Scene, i: usize, from: engine_fixed.Vec) void {
    const middle = scene.mobs.middle(i);
    const shown = engine_fixed.to_float(middle);
    const foot = engine_fixed.float_of(scene.mobs.foot_y(i));
    scene.parts.burst(.leaf_rust, .{ shown[0], foot }, foot - shown[1], snag_bits, 1.1, 1.2);
    scene.play_at(.thorn_snag, middle[0]);
    if (fight_hit.drain(scene, i, thorn_hp, .blow)) return;
    _ = scene.mobs.stagger(i, from);
}

// the risen brambles shed dry bits and crackle, heard at the first
fn wither(scene: Scene, wall: *const Wall) void {
    var up_tiles = wall.up.iterator(.{});
    while (up_tiles.next()) |k| {
        scene.parts.burst(.leaf_rust, bramble_foot(tile_box(wall.at[k])), 8, wither_bits, 0.5, 0.4);
    }
    const first = wall.up.findFirstSet() orelse return;
    scene.play_at(.hedge_wither, (tile_box(wall.at[first])[0] + half_tile) * engine_fixed.one);
}

/// the cell bramble `k` shows at its age; the middle one is mirrored
pub fn cell(wall: Wall, k: usize) u32 {
    const since_rose = wall.age - wall.rose[k];
    const look: u32 = look: {
        if (since_rose < rise_frame) break :look art_prop.things.hedge_rise[0];
        if (since_rose < 2 * rise_frame) break :look art_prop.things.hedge_rise[1];
        if (wall.age < dry_from) break :look art_ground.flora.brambles[0];
        if (wall.age < sag_from) break :look art_prop.things.hedge_dry;
        if (wall.age < stubs_from) break :look art_prop.things.hedge_sag;
        break :look art_prop.things.hedge_stubs;
    };
    var out: engine_shader_layout.Cell = @bitCast(look);
    out.flip = k == tiles / 2;
    return @bitCast(out);
}

pub fn tile_box(at: [2]u8) [4]i32 {
    const tile = engine_shader_layout.tile_px;
    return .{ @as(i32, at[0]) * tile, @as(i32, at[1]) * tile, tile, tile };
}

// where a bramble's bits burst from: its tile's foot, a px above the tile's bottom
fn bramble_foot(box: [4]i32) @Vector(2, f32) {
    return @floatFromInt(engine_fixed.Vec{ box[0] + half_tile, box[1] + 15 });
}

fn grown(box: [4]i32) [4]i32 {
    return .{ box[0] - 1, box[1] - 1, box[2] + 2, box[3] + 2 };
}

fn tile_index(at: [2]u8) usize {
    return @as(usize, at[1]) * world_grid.w + at[0];
}
