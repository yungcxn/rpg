//! a giant he walks behind turns into its own shadow, from its foot up; no other tree does

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const piece = @import("../../overworld/woods/piece.zig");
const woods = @import("../../overworld/woods.zig");

/// room for the pieces of the giants that hide him at once: a cherry has 17 in the tallest view
pub const most = 64;

// px from a trunk's middle to its bark's edge, and half of what shows of him
const trunk_half = 40;
const his_half = 8;
// px he goes on behind it until all of it is shade
const reach = 16;
// what the foot's lowest row has once all of the tallest view's rows are whole, in 16ths
const whole = layout.mix_whole + layout.max_view[1] / layout.fade_rows;

/// takes the giants before him out of `trees`, a frame's by foot, and gives their pieces in shade,
/// in their order: to be drawn before him. `him`: px, the middle of his feet
pub fn take(trees: *[]woods.Item, him: @Vector(2, i32), out: *[most]layout.Sprite) []layout.Sprite {
    var middles: [most]Giant = undefined;
    const giants = hiding(trees.*, him, &middles);
    if (giants.len == 0) return out[0..0];

    var taken: usize = 0;
    var kept: usize = 0;
    for (trees.*) |item| {
        const share = if (taken < most) share_of(item, giants) else 0;
        if (share == 0) {
            trees.*[kept] = item;
            kept += 1;
            continue;
        }
        out[taken] = woods.sprite(item);
        var drawn: layout.Cell = @bitCast(out[taken].cell);
        drawn.shimmer = true;
        drawn.ticks = share;
        out[taken].cell = @bitCast(drawn);
        taken += 1;
    }
    trees.* = trees.*[0..kept];
    return out[0..taken];
}

const tile = layout.tile_px;

const Giant = struct { middle: i32, foot: u16, share: f32 };

// those he stands behind, each by its root: it is there as soon as any of its giant is
fn hiding(trees: []const woods.Item, him: @Vector(2, i32), out: *[most]Giant) []Giant {
    var n: usize = 0;
    for (trees) |item| {
        if (!is_root(item.art) or item.foot <= him[1] or n == out.len) continue;
        const middle = middle_of(item);
        const inside = trunk_half + his_half - @as(i32, @intCast(@abs(middle - him[0])));
        if (inside <= 0) continue;
        const share = @min(1, @as(f32, @floatFromInt(inside)) / reach);
        out[n] = .{ .middle = middle, .foot = item.foot, .share = share };
        n += 1;
    }
    return out[0..n];
}

// 16ths of the px of a piece's lowest row in shade: the higher it lies, the later
fn share_of(item: woods.Item, giants: []const Giant) u5 {
    if (!is_giant(item.art)) return 0;
    for (giants) |giant| {
        if (item.foot != giant.foot or @abs(middle_of(item) - giant.middle) > trunk_half) continue;
        const height = @as(i32, piece.shapes.getPtrConst(item.art).h) - @as(i32, item.cut) * tile;
        const up = @max(0, @as(i32, item.foot) - item.y - height);
        const foot_row: i32 = @intFromFloat(@round(giant.share * whole));
        const row = foot_row - @divFloor(up, layout.fade_rows);
        return @intCast(std.math.clamp(row, 0, std.math.maxInt(u5)));
    }
    return 0;
}

fn middle_of(item: woods.Item) i32 {
    return @as(i32, item.x) + @divFloor(piece.shapes.getPtrConst(item.art).w, 2);
}

fn is_giant(art: piece.Art) bool {
    return @backingInt(art) >= @backingInt(piece.Art.root_red) and
        @backingInt(art) <= @backingInt(piece.Art.band_b);
}

fn is_root(art: piece.Art) bool {
    return is_giant(art) and @backingInt(art) < @backingInt(piece.Art.mid_red);
}

test "only the giant before him turns, foot first, and the other trees stay in their order" {
    const t = std.testing;
    const middle = 500;
    var list = [_]woods.Item{
        .{ .x = middle - 32, .y = 300, .art = .his, .foot = 380 },
        .{ .x = middle - 64, .y = 352, .art = .root_red, .foot = 400 },
        .{ .x = middle - 48, .y = 304, .art = .mid_red, .foot = 400 },
        .{ .x = middle - 48, .y = 208, .art = .mid_red, .foot = 400 },
        .{ .x = middle + 100, .y = 352, .art = .root_red, .foot = 400 },
        .{ .x = middle - 32, .y = 330, .art = .oak, .foot = 410 },
    };
    var out: [most]layout.Sprite = undefined;

    for ([_][2]i32{ .{ middle, 405 }, .{ middle + 49, 390 } }) |him| {
        var trees: []woods.Item = &list;
        try t.expectEqual(0, take(&trees, him, &out).len);
        try t.expectEqual(list.len, trees.len);
    }

    // half behind it: the higher a piece lies, the less of it is shade
    var trees: []woods.Item = &list;
    const half = take(&trees, .{ middle + 40, 390 }, &out);
    var shares: [3]u5 = undefined;
    try t.expectEqual(3, half.len);
    for (half, &shares) |one, *share| {
        const drawn: layout.Cell = @bitCast(one.cell);
        try t.expect(drawn.shimmer);
        share.* = drawn.ticks;
    }
    try t.expect(shares[0] > shares[1] and shares[1] > shares[2]);
    try t.expectEqual(3, trees.len);
    try t.expectEqual(piece.Art.his, trees[0].art);
    try t.expectEqual(piece.Art.root_red, trees[1].art);
    try t.expectEqual(piece.Art.oak, trees[2].art);
}
