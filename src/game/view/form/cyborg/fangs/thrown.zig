//! what the fangs' moves throw up: earth, grass, the ring's pieces, the scars, the clash

const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const Sorted = @import("engine:Sorted.zig");
const fixed = @import("engine:fixed.zig");
const cyborg_ink = @import("../../../../art/form/cyborg/ink.zig");
const torn_earth = @import("../../../../art/form/cyborg/fangs/torn_earth.zig");
const fang_blade = @import("../../../../art/form/cyborg/fangs/fang_blade.zig");
const teeth = @import("../../../../art/form/cyborg/fangs/teeth.zig");
const lines = @import("../../../../art/form/cyborg/fangs/lines.zig");
const Fangs = @import("../../../../system/weapon/Fangs.zig");

const hit_ticks = 64;
const over_foe = 0.02;

/// where slung ones landed, broke on another or were clapped together
pub fn clashes(pen: anytype, run: *const Fangs, tick: u32) void {
    for (&run.clash.hits) |*hit| {
        if (!hit.live or tick - hit.tick >= hit_ticks) continue;
        const age = (tick - hit.tick) / 2;
        const at: [2]f64 = .{ hit.x, hit.y };
        if (hit.kind == .lands) {
            for ([2]f64{ -9, 9 }) |go| {
                fang_blade.dust(pen, at[0] + go, at[1], age, 2.6, go, hit.tick % 64);
            }
            continue;
        }
        torn_earth.clash(pen, at, age, .{
            .level = hit.level,
            .way = if (hit.left) -1 else 1,
            .seed = hit.tick % 64,
            .floor = at[1] + 4,
        });
        if (hit.kind == .claps) for ([2]f64{ 1, -1 }) |way| {
            teeth.jaws(pen, .{ at[0], at[1] - 9 }, way, age, .{
                .ground = at[1] + 8,
                .size = 25,
                .teeth = 4,
                .open = 0.36,
            }, teeth.looks[hit.level]);
        };
    }
}

/// grass and clods beside the furrow, off every third of its spots
pub fn ploughed(pen: anytype, run: *const Fangs, tick: u32) void {
    for (&run.spots, 0..) |*spot, k| {
        if (k % 3 != 0 or !spot.live or tick - spot.tick >= 26) continue;
        const before = &run.spots[(k + run.spots.len - 1) % run.spots.len];
        const went = spot.x - before.x;
        if (!before.live or @abs(went) < 1 or @abs(went) > 16) continue;
        const way: f64 = if (went > 0) 1 else -1;
        const fast = @min(1.6, @abs(went) / 4);
        torn_earth.ploughed(pen, .{ spot.x, spot.y }, way, fast, (tick - spot.tick) / 2, k);
    }
}

/// each half turn: grass before and behind his feet, the level's pieces off the ring's edge
pub fn mown(pen: anytype, ring: lines.Ring) void {
    const feet: [2]f64 = .{ ring.at[0], ring.ground };
    if (ring.last) {
        fang_blade.dust(pen, feet[0] + 6, feet[1], ring.age, 3.2, 8, 3);
        return;
    }
    if (ring.slowing) return;
    for (0..2) |half| {
        const age = cyborg_ink.since(ring.age, half * ring.pace / 2) orelse continue;
        const way: f64 = if (half == 0) 1 else -1;
        const seed = ring.turn * 2 + half;
        const dir: f64 = if (half == 0) -55 else -125;
        torn_earth.mown(pen, .{ feet[0] + 12 * way, feet[1] - 1 }, age + 1, seed, feet[1] + 1);
        const edge: [2]f64 = .{ feet[0] + ring.r * way, feet[1] - 9 };
        torn_earth.flung_off(pen, edge, age, ring.level, dir, seed * 3, feet[1] + 1);
    }
}

/// the cuts the ring left, lit until he stops, each over its own foe
pub fn scars(sorted: *Sorted, layer: *Layer, game: *const Game, cam: [2]f32) void {
    const ring = &game.runs.fangs.ring;
    var marked = ring.scarred.iterator(.{});
    while (marked.next()) |i| {
        if (!game.mobs.alive(i)) continue;
        layer.begin(cam);
        const at = fixed.to_float(game.mobs.middle(i));
        const deg: f64 = if (i % 2 == 0) -24 else 22;
        torn_earth.scar(layer.pen(), .{ at[0], at[1] }, deg, (game.tick - ring.since) / 2);
        const bottom = fixed.float_of(game.mobs.pos[i][1]) + game.mobs.size_px(i);
        layer.put(sorted, bottom + over_foe);
    }
}

/// earth his start throws back
pub fn started(pen: anytype, from: [2]f64, way: [2]f32, age: usize) void {
    const go: f64 = if (way[0] < 0) 9 else -9;
    fang_blade.dust(pen, from[0], from[1], age, 3.3, go, 5);
}
