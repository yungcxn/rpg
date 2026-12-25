//! the humming line: the spark on its wire and a loose rope at every second pole

const Sorted = @import("engine:Sorted.zig");
const Game = @import("../../../Game.zig");
const palette = @import("palette");
const game_overworld = @import("../../../overworld.zig");
const things_mast = @import("../../../overworld/things/mast.zig");
const spark = @import("../../../overworld/things/spark.zig");
const rope = @import("../../../overworld/things/rope.zig");
const AirMark = @import("AirMark.zig");

pub const max_sprites = 64;

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    var mark: AirMark = .{ .sorted = sorted, .room = max_sprites, .cam = cam, .view = view };
    const strength = game.weather_now().gusts();
    for (game_overworld.built.moving.line, 0..) |span, i| {
        const x: f32 = @floatFromInt(@divTrunc(span.from[0] + span.to[0], 2));
        const y: f32 = @floatFromInt(@divTrunc(span.from[1] + span.to[1], 2));
        if (!mark.sees(x, y, @floatFromInt(span.long))) continue;
        add_spark(&mark, span, game.tick);
        if (rope.hangs(span)) add_rope(&mark, span, i, game.tick, strength);
    }
}

fn add_spark(mark: *AirMark, span: things_mast.Span, tick: u32) void {
    const ahead = spark.first(span.begin, tick) - span.begin;
    const key: f32 = @floatFromInt(span.key);
    for (0..spark.long) |i| {
        const behind: i32 = @intCast(i);
        const way = ahead - behind;
        if (way < 0 or way >= span.long) continue;
        const color: palette.Color = if (spark.is_snow(behind)) .snow else .sky;
        const spot = span.at(@floatFromInt(way));
        mark.put_keyed(.{ .color = color, .light = .glows }, spot, key + 0.5);
    }
}

// a px of it so far down: it bends a little, its end leads
fn bent(root: [2]f32, end: f32, down: f32, long: f32) [2]f32 {
    const share = down / long;
    return .{ root[0] - end * share * (0.6 + 0.4 * share), root[1] + down };
}

fn add_rope(mark: *AirMark, span: things_mast.Span, index: usize, tick: u32, strength: f32) void {
    const root = rope.root(span);
    const key = @as(f32, @floatFromInt(span.foot[1])) + 0.5;
    const long = rope.long(index);
    const px_long: f32 = @floatFromInt(long);
    const end = rope.swung(index, span, tick, strength);
    var ink: usize = 1;
    while (ink < long) : (ink += 2) {
        const at = bent(root, end, @floatFromInt(ink), px_long);
        mark.put_keyed(.{ .shape = .plus, .color = .ink }, at, key);
    }
    const knot = bent(root, end, px_long, px_long);
    mark.put_keyed(.{ .shape = .plus, .color = .ink }, knot, key);
    var core: usize = 0;
    while (core < long) : (core += 2) {
        const at = bent(root, end, @floatFromInt(core), px_long);
        mark.put_keyed(.{ .shape = .tall, .color = .sand }, at, key + 0.05);
    }
    mark.put_keyed(.{ .shape = .dot, .color = .orange }, knot, key + 0.05);
}
