//! the zombie's plough on the view: its shade, itself, its streaks, its ropes, the strap over him

const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const Plough = @import("../../../system/weapon/Plough.zig");
const number = @import("../../../art/base/number.zig");
const ploughshare = @import("../../../art/form/zombie/ploughshare.zig");
const ploughshare_px = @import("../../../art/form/zombie/ploughshare_px.zig");
const ZombieShape = @import("../../../art/form/zombie/Shape.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const player_form_zombie_plough = @import("../../../player/form/zombie/plough.zig");
const bearing = @import("../../../player/form/zombie/bearing.zig");
const Layer = @import("../../fight/Layer.zig");
const laid = @import("laid.zig");
const TellySeen = @import("TellySeen.zig");
const blink = @import("../../blink.zig");

// the rule: Plough.draw of agent/workfiles/art/zombie/plough.py, Share.traces of game/furrow.py
const Was = Plough.Share.Was;

pub const max_sprites = 1200;
/// its shade
pub const max_ground = 90;

/// `feet`: where his picture stands on this frame, `key` its row
pub const Seen = struct {
    game: *const Game,
    player: *const Player,
    run: *const Plough,
    /// his feet as the run has them
    stood: [2]f32,
    feet: [2]f32,
    key: f32,
    cam: [2]f32,

    fn frame(self: *const Seen) u32 {
        return @truncate(self.game.tick / 2);
    }

    /// the row on the sorted list of what stands at `y` px of the view
    fn row(self: *const Seen, y: f64) f64 {
        return y + self.key - self.feet[1];
    }

    // px between where he is and where he is drawn between two ticks
    fn shift(self: *const Seen) [2]f64 {
        return .{ self.feet[0] - self.stood[0], self.feet[1] - self.stood[1] };
    }
};

fn whole(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

pub fn add(sorted: *Sorted, seen: Seen) void {
    const share = &seen.run.share;
    const now: Was = .{ .at = share.at, .lies = share.lies, .wheel = share.wheel };
    var layer: Layer = undefined;
    var shape: ZombieShape = undefined;
    ploughshare_px.draw(&shape, &now.lies, .{ .frame = seen.frame(), .wheel = now.wheel });
    layer.begin(seen.cam);
    draw_shade(layer.pen(), &shape, &now);
    layer.put(sorted, TellySeen.on_ground);
    ploughshare_px.sink(&shape, &now.lies);

    const key = seen.row(share.at[1]);
    add_streaks(sorted, &layer, seen, &now, key - 1.5);
    const at = [2]f64{
        number.half_even(share.at[0]),
        number.half_even(share.at[1]) - number.half_even(share.lies.lift),
    };
    laid.put(sorted, &layer, seen.cam, &shape, at, key, false);
    add_ropes(sorted, &layer, seen, key);
}

// under all of it, slanted as it lies
fn draw_shade(pen: Layer.Pen, shape: *const ZombieShape, now: *const Was) void {
    const high = 30;
    if (now.lies.lift >= high) return;
    var from: i32 = 0;
    var to: i32 = 0;
    var each = shape.drawn();
    while (each.next()) |px| {
        from = @min(from, px.x);
        to = @max(to, px.x);
    }
    const thinner: i32 = whole(@min(5, now.lies.lift / 5));
    const way = now.lies.turned().yaw;
    const slants = if (@abs(way[0]) > 0.5) way[1] / way[0] * ploughshare.slant * 0.9 else 0;
    const under: i32 = if (now.lies.level < 3) 4 else 5;
    const x = number.half_even(now.at[0]);
    const y = number.half_even(now.at[1]);
    var across = from + 2 + thinner;
    while (across < to - 1 - thinner) : (across += 1) {
        const down = number.half_even(@as(f64, @floatFromInt(across)) * slants);
        var line: i32 = -1;
        while (line < under) : (line += 1) {
            const frays: f64 = if (line == 0 or line == 1) 0 else 0.35;
            if (number.noise(@divFloor(across, 2), line, 3) <= frays) continue;
            pen.shade(
                x + @as(f64, @floatFromInt(across)),
                y + down + @as(f64, @floatFromInt(line)),
            );
        }
    }
}

// it leaves itself behind for a moment, torn into streaks
fn add_streaks(sorted: *Sorted, layer: *Layer, seen: Seen, now: *const Was, key: f64) void {
    const share = &seen.run.share;
    if (share.traces < 2) return;
    const before = share.trail[0 .. share.traces - 1];
    var bands: ZombieShape = undefined;
    bands.clear();
    for (before, 0..) |*was, nth| {
        var part: ZombieShape = undefined;
        const ago: u32 = @intCast(before.len - nth);
        const clock: ploughshare_px.Clock = .{ .frame = seen.frame() -| ago, .wheel = was.wheel };
        ploughshare_px.draw(&part, &was.lies, clock);
        ploughshare_px.sink(&part, &was.lies);
        const goes = [2]i32{
            whole(was.at[0] - now.at[0]),
            whole(was.at[1] - now.at[1] - was.lies.lift),
        };
        ploughshare_px.draw_streak(
            &bands,
            &part,
            now.lies.level,
            nth,
            goes,
            whole(was.at[0]),
        );
    }
    const at = [2]f64{ number.half_even(now.at[0]), number.half_even(now.at[1]) };
    laid.put(sorted, layer, seen.cam, &bands, at, key, false);
}

fn add_ropes(sorted: *Sorted, layer: *Layer, seen: Seen, key: f64) void {
    const share = &seen.run.share;
    const level = share.lies.level;
    const told = player_form_zombie_plough.told(seen.player);
    const off = seen.shift();
    var tied = share.tied(.{ seen.stood[0], seen.stood[1] });
    tied[0] -= off[0];
    tied[1] -= off[1];
    const from = [3]f64{ told.at[0], 0, -told.at[1] };
    // the picture has room for it round its own middle
    const middle = [2]f64{
        number.half_even((from[0] + tied[0]) / 2),
        number.half_even((from[1] + tied[1]) / 2),
    };
    const feet = [2]f64{ number.half_even(seen.feet[0]), number.half_even(seen.feet[1]) };
    const tight = 1.3;
    for (0..ploughshare.strands(level)) |nth| {
        var strand = ploughshare.strand(nth, from, tied);
        for ([_]*[3]f64{ &strand.from, &strand.to }) |spot| {
            for (spot[0..2], middle) |*own, px| own.* -= px;
        }
        var shape: ZombieShape = undefined;
        shape.clear();
        ploughshare_px.draw_rope(&shape, level, &.{
            .strand = strand,
            .sag = share.sag,
            .hums = share.sag < tight and share.streaks > 0,
            .frame = seen.frame(),
        });
        const at = [2]f64{ feet[0] + middle[0], feet[1] + middle[1] };
        laid.put(sorted, layer, seen.cam, &shape, at, @max(key, seen.key) - 0.4, false);
    }
}

/// from his shoulder into his fist, on him
pub fn add_strap(sorted: *Sorted, seen: Seen) void {
    const player = seen.player;
    const told = player_form_zombie_plough.told(player);
    if (!seen.run.held or !told.held) return;
    const left = player_form_zombie_plough.looks_left(player);
    const side: f64 = if (left) -1 else 1;
    var shape: ZombieShape = undefined;
    shape.clear();
    ploughshare_px.draw_strap(
        &shape,
        seen.run.share.lies.level,
        .{ side * told.over[0], told.over[1] },
        .{ side * told.fist[0], told.fist[1] },
        player_form_zombie_plough.looks(player) == .right,
    );
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var pen = layer.lit_pen();
    if (player_form_zombie.flashes(player)) pen.remap = &laid.struck;
    laid.lay(&shape, pen, seen.feet, left);
    // from behind it lies under the sword in his back
    const over: f32 = if (player_form_zombie_plough.looks(player) == .up) 0.02 else 0.2;
    layer.put(sorted, seen.key + over);
}

const light_color = 0xffc850;

/// the last one's ribs by night, as they stand open
pub fn light(game: *const Game, sun: [3]f32) ?layout.Light {
    if (!game.runs.plough.held) return null;
    if (game.player.drawn_id() != .zombie or blink.under(game)) return null;
    const comes = &game.bearers.comes;
    const own = held_light(game, sun) orelse return null;
    return if (comes.is_up()) bearing.lit(own, comes.off(), comes.left) else own;
}

pub fn held_light(game: *const Game, sun: [3]f32) ?layout.Light {
    const share = &game.runs.plough.share;
    if (share.lies.level < 3 or share.lies.live <= 0) return null;
    const color = daylight.by_night(light_color, sun);
    if (color == 0) return null;
    return .{
        .x = @floatCast(share.at[0]),
        .y = @floatCast(share.at[1]),
        .radius = @floatCast(14 + 22 * share.lies.live),
        .color = color,
        .height = 12,
    };
}

test {
    _ = @import("test_plough_drawn.zig");
}
