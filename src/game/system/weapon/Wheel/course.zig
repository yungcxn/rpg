//! ground px for the wheel: ahead and across, what is free, who is met

const fixed = @import("engine:fixed.zig");
const vecmath = @import("engine:vecmath.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Player = @import("../../../Player.zig");
const fight_hit = @import("../../fight/hit.zig");
const world_grid = @import("../../../world/grid.zig");
const Scene = @import("../../Scene.zig");
const foe = @import("../foe.zig");
const Wheel = @import("../Wheel.zig");

const line_px = 14;
const swift = 6.0;

// the first foe ahead on his line
pub fn on_line(scene: Scene, feet: [2]f32, dir: SheetStrip.Dir) ?usize {
    var best: ?usize = null;
    var near: f32 = Wheel.reach_px;
    for (0..scene.mobs.n) |i| {
        if (!scene.mobs.alive(i)) continue;
        const off = ahead_across(feet, fixed.px_float(scene.mobs.feet(i)), dir);
        if (off[0] < 4 or off[0] > near or @abs(off[1]) > line_px) continue;
        near = off[0];
        best = i;
    }
    return best;
}

// so far ahead over free ground, less where a wall stands
pub fn free_ahead(scene: Scene, feet: [2]f32, dir: SheetStrip.Dir, far: f32) [2]f32 {
    var gone: f32 = 0;
    while (gone < far) : (gone += 2) {
        const at = along(feet, dir, gone + 6);
        const x: i32 = @intFromFloat(at[0]);
        const y: i32 = @intFromFloat(at[1]);
        const box = [4]i32{ x - 2, y - 2, 4, 3 };
        const walled = world_grid.Tiles.first_solid_in(scene.solid, box) != null;
        if (walled and !fight_hit.gives_way(scene, box)) break;
    }
    return along(feet, dir, @min(far, gone));
}

pub fn touches(scene: Scene, i: usize, at: [2]f32, reach: f32) bool {
    const feet = fixed.px_float(scene.mobs.feet(i));
    const wide = if (foe.light(scene.mobs, i)) reach else reach + 6;
    return @abs(feet[0] - at[0]) < wide and @abs(feet[1] - at[1]) < 9;
}

// up the screen it must clear his head to be seen
pub fn before(dir: SheetStrip.Dir, px: f32) f32 {
    return if (dir == .up) px + 9 else px;
}

pub fn feet_of(player: *const Player) [2]f32 {
    return fixed.px_float(player.feet_middle());
}

pub fn along(from: [2]f32, dir: SheetStrip.Dir, far: f32) [2]f32 {
    const ahead = dir.ahead();
    return .{ from[0] + ahead[0] * far, from[1] + ahead[1] * far };
}

pub fn ahead_of(from: [2]f32, at: [2]f32, dir: SheetStrip.Dir) f32 {
    return ahead_across(from, at, dir)[0];
}

pub fn ahead_across(from: [2]f32, at: [2]f32, dir: SheetStrip.Dir) [2]f32 {
    const ahead = dir.ahead();
    const dx = at[0] - from[0];
    const dy = at[1] - from[1];
    return .{ dx * ahead[0] + dy * ahead[1], dx * ahead[1] - dy * ahead[0] };
}

// px a point lies off the way from a to b, past its ends off the ends
pub fn off_line(a: [2]f32, b: [2]f32, at: [2]f32) f32 {
    const way = [2]f32{ b[0] - a[0], b[1] - a[1] };
    const length = @max(1, way[0] * way[0] + way[1] * way[1]);
    const u = ((at[0] - a[0]) * way[0] + (at[1] - a[1]) * way[1]) / length;
    return apart(at, mix(a, b, @min(1, @max(0, u))));
}

pub fn unit(x: f32, y: f32, dir: SheetStrip.Dir) [2]f32 {
    const length = vecmath.len(@Vector(2, f32){ x, y });
    return if (length < 1) dir.ahead() else .{ x / length, y / length };
}

pub fn way_of(dir: SheetStrip.Dir) @Vector(2, i32) {
    return dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
}

pub fn way_ticks(far: f32) u32 {
    return @intFromFloat(@min(26, @max(8, far / swift)));
}

pub fn apart(a: [2]f32, b: [2]f32) f32 {
    return vecmath.len(@Vector(2, f32){ a[0] - b[0], a[1] - b[1] });
}

pub fn mix(a: [2]f32, b: [2]f32, u: f32) [2]f32 {
    return .{ a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u };
}

pub fn subpixels(at: [2]f32) @Vector(2, i32) {
    return fixed.from_floats(at);
}

pub fn share(age: u32, of: u32) f32 {
    return @min(1, @as(f32, @floatFromInt(age)) / @as(f32, @floatFromInt(@max(1, of))));
}
