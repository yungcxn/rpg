//! a new level on the world: the wind's streaks, him half in the old coat and half in the new

const Rng = @import("engine:Rng.zig");
const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const Game = @import("../../Game.zig");
const player_pack = @import("../../art/player/pack.zig");
const Layer = @import("../fight/Layer.zig");
const Rise = @import("../../system/player/Rise.zig");
const body_ink = @import("../../art/form/pirate/body_ink.zig");
const player_look = @import("../../player/look.zig");
const stored = @import("../../art/base/stored.zig");
const blink = @import("../blink.zig");

const Color = palette.Color;

const streaks = 26;
/// a streak's px in runs along its wave, his body's
pub const max_sprites = streaks * 16 + 1100;
const over_all = 60;
const over_him = 2;
// of his run, the frame that leans on the wind
const lean_frame = 4;

/// true: he is drawn here, in both coats
pub fn add(
    sorted: *Sorted,
    game: *const Game,
    figure: layout.Sprite,
    feet_key: f32,
    cam: [2]f32,
) bool {
    const now = game.rise.frame(game.tick) orelse return false;
    const player = &game.player;
    var layer: Layer = undefined;
    layer.begin(cam);
    wind(layer.pen(), stored.stand(figure), now, game.rise.tick);
    layer.put(sorted, feet_key + over_all);
    layer.begin(cam);
    scraps(layer.lit_pen(), stored.stand(figure), now, game.rise);
    layer.put(sorted, feet_key + over_him);
    if (now >= Rise.braced[1] or player.drawn_id() != .human or blink.off(game)) return false;

    layer.begin(cam);
    const free = player.grip == null and !player.flinching();
    const leans = free and player.mode == .idle and now >= Rise.braced[0];
    const sheet_cell = if (leans)
        player_look.running(player, .left).cell(lean_frame)
    else
        player_look.shown_cell(player);
    const edge = Rise.edge(now);
    const from = game.rise.from;
    if (!half(&layer, sheet_cell, from, figure, .{ .edge = edge, .new = false })) return false;
    _ = half(&layer, sheet_cell, player.level, figure, .{ .edge = edge, .new = true });
    layer.put(sorted, feet_key);
    return true;
}

const Mask = struct {
    edge: f64,
    new: bool,

    pub fn keeps(mask: Mask, x: f64, y: f64) bool {
        return (x > mask.edge + 1.5 * trig.sin(y * 0.9)) == mask.new;
    }
};

// his body of one level, the px on its side of the edge
fn half(
    layer: *Layer,
    sheet_cell: u32,
    level: u3,
    figure: layout.Sprite,
    mask: Mask,
) bool {
    const tile: layout.Cell = @bitCast(sheet_cell);
    const body = player_pack.table.shown(level, .{ tile.tx, tile.ty }) orelse return false;
    var px: body_ink.Px = undefined;
    px.read(body.body, body.foot);
    const feet = stored.stand(figure);
    const pen: body_ink.Stood(Layer.Pen, Turned) = .{
        .pen = layer.lit_pen(),
        .feet = .{ feet[0], feet[1] },
        .mirrored = tile.flip,
        .mask = .{ .mask = mask, .flipped = tile.flip },
    };
    px.draw(pen, &body_ink.as_is, -64, 64);
    return true;
}

// the edge crosses the screen, whichever way he is turned
const Turned = struct {
    mask: Mask,
    flipped: bool,

    pub fn keeps(turned: Turned, x: f64, y: f64) bool {
        return turned.mask.keeps(if (turned.flipped) -1 - x else x, y);
    }
};

fn tones(level: u3) [2]Color {
    return switch (level) {
        1 => .{ .red, .pink },
        2, 3, 4 => .{ .rust, .red },
        0, 5, 6, 7 => .{ .red, .rust },
    };
}

// a torn bit of cloth as it turns
const Bit = []const [2]i8;
const bits = [4]Bit{
    &.{ .{ 0, 0 }, .{ 1, 0 }, .{ 2, 0 }, .{ 1, 1 }, .{ 2, 1 }, .{ 3, 1 } },
    &.{ .{ 0, 0 }, .{ 1, 0 }, .{ 1, 1 }, .{ 2, 1 } },
    &.{ .{ 0, 0 }, .{ 0, 1 }, .{ 1, 1 }, .{ 1, 2 }, .{ 0, 2 } },
    &.{ .{ 0, 1 }, .{ 1, 1 }, .{ 2, 0 }, .{ 3, 0 }, .{ 1, 0 } },
};
const scrap_frames = 26;

// scraps of the old coat on the wind: they turn as they go and lie a while
fn scraps(pen: anytype, feet: [2]f32, now: u32, rise: Rise) void {
    const cloth = tones(rise.from);
    var torn: u32 = Rise.first_scrap;
    while (torn < Rise.wipe_frames and torn <= now) : (torn += 2) {
        const age = now - torn + 1;
        if (age > scrap_frames) continue;
        var x = @as(f64, feet[0]) + 4;
        var y = @as(f64, feet[1]) + 1;
        var up = 6 + 13 * roll(rise.tick, torn, 0);
        var speed = 3.2 + 2 * roll(rise.tick, torn, 1);
        var rises = 0.5 + 0.8 * roll(rise.tick, torn, 2);
        const drift = 0.8 * roll(rise.tick, torn, 3) - 0.4;
        for (0..age) |_| {
            if (up <= 0) break;
            x += speed;
            y += drift;
            up = @max(0, up + rises);
            rises -= 0.12;
            speed *= 0.96;
        }
        const turn = if (up > 0) age / 3 + torn else torn;
        const bit = bits[turn % bits.len];
        const at = [2]f64{ @round(x), @round(y - up) };
        for (bit) |px| for ([_][2]i8{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |side| {
            pen.put(at[0] + float(px[0] + side[0]), at[1] + float(px[1] + side[1]), .ink);
        };
        for (bit) |px| pen.put(at[0] + float(px[0]), at[1] + float(px[1]), cloth[torn / 2 % 2]);
    }
}

fn roll(seed: u32, scrap: u32, which: u32) f64 {
    return float(Rng.hash(seed, scrap * 4 + which + 1000) % 1024) / 1024;
}

fn float(value: anytype) f64 {
    return @floatFromInt(value);
}

fn wind(pen: anytype, feet: [2]f32, now: u32, seed: u32) void {
    for (0..streaks) |k| {
        const salt: u32 = @intCast(k * 4);
        const from = @as(f64, @floatFromInt(Rng.hash(seed, salt) % 190)) - 104;
        const y = @as(f64, @floatFromInt(Rng.hash(seed, salt + 1) % 68)) - 40;
        const speed: f64 = @floatFromInt(3 + Rng.hash(seed, salt + 2) % 4);
        const waits = Rng.hash(seed, salt + 3) % 16 / 2;
        if (now < waits) continue;
        const x = @round(feet[0] + from + @as(f64, @floatFromInt(now - waits)) * speed * 1.5);
        const long: usize = @intFromFloat(speed * 3);
        for (0..long) |along| {
            const at = x + @as(f64, @floatFromInt(along));
            const wave = @round(1.6 * trig.sin(at * 0.06));
            pen.put(at, @round(feet[1]) + y + wave, if (along + 4 > long) .snow else .sky);
        }
    }
}
