//! a small foe under an arm of the deep: pressed flat it rises again, held up it leans to and fro

const trig = @import("engine:trig.zig");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../../Game.zig");
const view_mob = @import("../../../mob.zig");
const bare_ground = @import("../bare_ground.zig");
const her_room = @import("her_room.zig");
const Lookout = @import("Lookout.zig");
const nested_runs = @import("nested_runs.zig");
const number = @import("../../../../art/base/number.zig");
const BodyPx = @import("../../../../art/base/BodyPx.zig");
const Pressed = @import("../../../../system/weapon/Captain/Pressed.zig");
const underfoot = @import("../../../../art/form/pirate/pistol/underfoot.zig");

/// what one costs at most, one that is drawn as it stands counted in
pub const most_sprites = 200;

// how high it is pressed, and what it gets back a strip frame once it may rise
const deepest = 0.55;
const rises = 0.09;
const rise_frames = 5;

const Bend = struct {
    /// 1: as high as it is
    high: f64 = 1,
    /// px to the side a px of height
    leans: f64 = 0,

    fn none(bend: Bend) bool {
        return bend.high == 1 and bend.leans == 0;
    }
};

fn bend_of(game: *const Game, i: usize) Bend {
    const captain = &game.runs.captain;
    const now = Lookout.now(game);
    if (captain.arms.lift_of(i) != null) {
        const t: f64 = @floatFromInt(now / 2);
        return .{ .leans = 0.25 * trig.sin(t * 0.9) };
    }
    return .{ .high = pressed(&captain.pressed, @intCast(i), now) };
}

fn pressed(list: *const Pressed, mob: u8, now: u32) f64 {
    if (list.left(mob, now) > 0) return deepest;
    var high: f64 = 1;
    for (&list.list) |*one| {
        if (one.mob != mob or one.until == 0) continue;
        const risen: f64 = @floatFromInt((now - one.until) / 2 + 1);
        if (risen < rise_frames) high = @min(high, deepest + rises * risen);
    }
    return high;
}

/// whether add() draws it in place of its sprite
pub fn bends(game: *const Game, i: usize) bool {
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    return !bend_of(game, i).none() and view_mob.skins(game, i, &skins) == 0 and
        !@as(layout.Size, @bitCast(view_mob.sprite(game, i).size)).second_page;
}

/// in place of `sprite`, the foe px by px as an arm bends it; false: it is as it is
pub fn add(sorted: *Sorted, game: *const Game, i: usize, sprite: layout.Sprite, key: f32) bool {
    if (!bends(game, i)) return false;
    const bend = bend_of(game, i);
    const stands: layout.Size = @bitCast(view_mob.sprite(game, i).size);
    const body: BodyPx = .of(sprite);
    const shown: layout.Cell = @bitCast(sprite.cell);
    const map = palette.map_of(@fromBackingInt(@intCast(shown.tint)));
    const feet: f64 = @floatFromInt(body.h - @as(usize, @intCast(@max(0, stands.feet_up))));
    const middle = @as(f64, @floatFromInt(body.w)) / 2 + stands.feet_x;
    const wide = 2 - bend.high;
    const at = [2]f64{ body.corner[0] + middle, body.corner[1] + feet };
    const layer = &her_room.layer;
    layer.begin(.{
        @floatCast(at[0] - layout.max_art[0] / 2),
        @floatCast(at[1] - layout.max_art[1] / 2),
    });
    // drawn so it throws no shadow of the sun
    underfoot.oval(bare_ground.on(layer.pen(), .{ at[0], key }), .{ at[0], key }, 7);
    const pen = layer.lit_pen();
    const across = @ceil(middle * wide);
    var up: f64 = 1;
    while (up <= @ceil(feet * bend.high)) : (up += 1) {
        const row = feet - @max(1, number.half_even(up / bend.high));
        if (row < 0) continue;
        const aside = number.half_even(up * bend.leans);
        var x = -across;
        while (x < across) : (x += 1) {
            const column = middle + number.half_even((x + 0.5) / wide - 0.5);
            if (column < 0 or column >= @as(f64, @floatFromInt(body.w))) continue;
            const color = body.at(@intFromFloat(column), @intFromFloat(row));
            if (color == .clear) continue;
            pen.put(at[0] + x + aside, at[1] - up, map[@backingInt(color)]);
        }
    }
    nested_runs.put(layer, null, sorted, key);
    return true;
}
