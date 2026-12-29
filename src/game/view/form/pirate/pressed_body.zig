//! a foe drawn px by px as a blow or an arm bends it, its shade under it

const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const Ground = @import("Ground.zig");
const number = @import("../../../art/base/number.zig");
const BodyPx = @import("../../../art/base/BodyPx.zig");
const underfoot = @import("../../../art/form/pirate/pistol/underfoot.zig");

pub const Bend = struct {
    /// 1: as high as it is; pressed flat it gets as much broader
    high: f64 = 1,
    /// as broad as it is if not as `high` makes it
    wide: ?f64 = null,
    /// px to the side a px of height
    leans: f64 = 0,

    pub fn none(bend: Bend) bool {
        return bend.high == 1 and bend.wide == null and bend.leans == 0;
    }
};

/// onto a clean `layer`: `sprite` bent, its feet where `stands` has them, on the line `key`
pub fn lay(
    layer: *Layer,
    game: *const Game,
    sprite: layout.Sprite,
    stands: layout.Size,
    bend: Bend,
    key: f32,
) void {
    const at = feet_of(sprite, stands);
    const corner = [2]f32{
        @floatCast(at[0] - layout.max_art[0] / 2),
        @floatCast(at[1] - layout.max_art[1] / 2),
    };
    layer.begin(corner);
    // drawn so it throws no shadow of the sun
    const ground: Ground = .of(game, corner);
    underfoot.oval(ground.shade(layer.pen()), .{ at[0], key }, 7);
    draw(layer.lit_pen(), sprite, at, at, bend);
}

/// the px of the world its feet are at as `stands` has them
pub fn feet_of(sprite: layout.Sprite, stands: layout.Size) [2]f64 {
    const body: BodyPx = .of(sprite);
    const feet: f64 = @floatFromInt(body.h - @as(usize, @intCast(@max(0, stands.feet_up))));
    const middle = @as(f64, @floatFromInt(body.w)) / 2 + stands.feet_x;
    return .{ body.corner[0] + middle, body.corner[1] + feet };
}

/// px from its feet to its highest px
pub fn tall(sprite: layout.Sprite, stands: layout.Size) f64 {
    var body: BodyPx = .of(sprite);
    const highest = body.next() orelse return 0;
    return @max(0, feet_of(sprite, stands)[1] - highest.y);
}

/// `sprite` bent, no shade under it: what of it is round `from` comes round `at`
pub fn draw(
    pen: Layer.Pen,
    sprite: layout.Sprite,
    from: [2]f64,
    at: [2]f64,
    bend: Bend,
) void {
    const body: BodyPx = .of(sprite);
    const middle = from[0] - body.corner[0];
    const feet = from[1] - body.corner[1];
    const shown: layout.Cell = @bitCast(sprite.cell);
    const map = palette.map_of(@fromBackingInt(@intCast(shown.tint)));
    const wide = bend.wide orelse 2 - bend.high;
    const columns: f64 = @floatFromInt(body.w);
    const rows: f64 = @floatFromInt(body.h);
    const across = @ceil(@max(middle, columns - middle) * wide);
    var up: f64 = 1;
    while (up <= @ceil(feet * bend.high)) : (up += 1) {
        const row = feet - @max(1, number.half_even(up / bend.high));
        if (row < 0 or row >= rows) continue;
        const aside = number.half_even(up * bend.leans);
        var x = -across;
        while (x < across) : (x += 1) {
            const column = middle + number.half_even((x + 0.5) / wide - 0.5);
            if (column < 0 or column >= columns) continue;
            const color = body.at(@intFromFloat(column), @intFromFloat(row));
            if (color == .clear) continue;
            pen.put(at[0] + x + aside, at[1] - up, map[@backingInt(color)]);
        }
    }
}
