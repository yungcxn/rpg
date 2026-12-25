//! a giant he walks behind turns into its own shadow; one whose root sinks out of view thins away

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
// px its foot sinks below the view until its trunk is gone: then its root is out too
const sinks_for = piece.giant_step;
// of them the first, where the trunk stays whole and one that hides him turns into shade: short
// enough that he seldom stops where it is half gone
const whole_for = sinks_for / 2;

/// takes the giants before him out of `trees`, a frame's by foot, and gives their pieces in shade,
/// in their order: to be drawn before him. `him`: px, the middle of his feet; `bottom`: the view's
pub fn take(
    trees: *[]woods.Item,
    him: @Vector(2, i32),
    bottom: i32,
    out: *[most]layout.Sprite,
) []layout.Sprite {
    var middles: [most]Giant = undefined;
    const giants = hiding(trees.*, him, bottom, &middles);
    if (giants.len == 0) return out[0..0];

    var taken: usize = 0;
    var kept: usize = 0;
    for (trees.*) |item| {
        const giant = if (taken < most) giant_of(item, giants) else null;
        const share = if (giant) |of| row_share(of.share, up_of(item)) else 0;
        if (share == 0) {
            trees.*[kept] = item;
            kept += 1;
            continue;
        }
        const left = left_of(@as(i32, item.foot) - bottom);
        const thins = left < 1 and is_trunk(item.art);
        const shown = if (thins) @min(share, row_share(left, up_of(item))) else share;
        out[taken] = faded(woods.sprite(item), shown, .{ .thins = thins });
        taken += 1;
    }
    trees.* = trees.*[0..kept];
    return out[0..taken];
}

/// a tree of the wood as it stands in a view that ends at `bottom`, px
pub fn standing(item: woods.Item, bottom: i32) layout.Sprite {
    const sprite = woods.sprite(item);
    if (!is_trunk(item.art)) return sprite;
    return trunk(sprite, item.foot, up_of(item), bottom);
}

/// a piece of a trunk over its root, its lowest row `up` px over the trunk's foot
pub fn trunk(sprite: layout.Sprite, foot: i32, up: i32, bottom: i32) layout.Sprite {
    const left = left_of(foot - bottom);
    if (left == 1) return sprite;
    return faded(sprite, row_share(left, up), .{ .thins = true, .stays = true });
}

const tile = layout.tile_px;

const Giant = struct { middle: i32, foot: u16, share: f32 };

// those he stands behind, each by its root: it is there as soon as any of its giant is
fn hiding(
    trees: []const woods.Item,
    him: @Vector(2, i32),
    bottom: i32,
    out: *[most]Giant,
) []Giant {
    var n: usize = 0;
    for (trees) |item| {
        if (!is_root(item.art) or item.foot <= him[1] or n == out.len) continue;
        const middle = middle_of(item);
        const inside = trunk_half + his_half - @as(i32, @intCast(@abs(middle - him[0])));
        if (inside <= 0) continue;
        const sunk = part(@as(i32, item.foot) - bottom, whole_for);
        const share = @max(part(inside, reach), sunk);
        out[n] = .{ .middle = middle, .foot = item.foot, .share = share };
        n += 1;
    }
    return out[0..n];
}

fn giant_of(item: woods.Item, giants: []const Giant) ?Giant {
    if (!is_giant(item.art)) return null;
    for (giants) |giant| {
        if (item.foot != giant.foot or @abs(middle_of(item) - giant.middle) > trunk_half) continue;
        return giant;
    }
    return null;
}

// px a piece's lowest row lies over its giant's foot
fn up_of(item: woods.Item) i32 {
    const height = @as(i32, piece.shapes.getPtrConst(item.art).h) - @as(i32, item.cut) * tile;
    return @max(0, @as(i32, item.foot) - item.y - height);
}

// 16ths of a piece's lowest row for a share of the giant: the higher it lies, the later its px come
fn row_share(of: f32, up: i32) u5 {
    const foot_row: i32 = @intFromFloat(@round(of * whole));
    const row = foot_row - @divFloor(up, layout.fade_rows);
    return @intCast(std.math.clamp(row, 0, std.math.maxInt(u5)));
}

/// what is left of a trunk whose foot lies `sunk` px below the view, 1 to 0
pub fn left_of(sunk: i32) f32 {
    return 1 - part(sunk - whole_for, sinks_for - whole_for);
}

fn part(px: i32, of: i32) f32 {
    const share = @as(f32, @floatFromInt(px)) / @as(f32, @floatFromInt(of));
    return std.math.clamp(share, 0, 1);
}

fn faded(sprite: layout.Sprite, share: u5, how: layout.Fade) layout.Sprite {
    var drawn: layout.Cell = @bitCast(sprite.cell);
    drawn.shimmer = true;
    drawn.ticks = share;
    drawn.tint = @bitCast(how);
    var out = sprite;
    out.cell = @bitCast(drawn);
    return out;
}

fn middle_of(item: woods.Item) i32 {
    return @as(i32, item.x) + @divFloor(piece.shapes.getPtrConst(item.art).w, 2);
}

fn is_giant(art: piece.Art) bool {
    return @backingInt(art) >= @backingInt(piece.Art.root_red) and
        @backingInt(art) <= @backingInt(piece.Art.band_b);
}

// what stands over its root up to the top of the view, not a stump's cut face
fn is_trunk(art: piece.Art) bool {
    return is_giant(art) and !is_root(art) and art != .disc;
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
        try t.expectEqual(0, take(&trees, him, 500, &out).len);
        try t.expectEqual(list.len, trees.len);
    }

    // half behind it: the higher a piece lies, the less of it is shade
    var trees: []woods.Item = &list;
    const half = take(&trees, .{ middle + 40, 390 }, 500, &out);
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

test "a trunk thins step by step as its root sinks out of the view, he behind it or not" {
    const t = std.testing;
    const middle = 500;
    const foot = 400;
    const list = [_]woods.Item{
        .{ .x = middle - 64, .y = 352, .art = .root_red, .foot = foot },
        .{ .x = middle - 48, .y = 304, .art = .mid_red, .foot = foot },
        .{ .x = middle - 48, .y = 208, .art = .mid_red, .foot = foot },
    };
    try t.expectEqual(woods.sprite(list[1]).cell, standing(list[1], foot).cell);

    for (list[1..]) |item| {
        var last_side: u5 = std.math.maxInt(u5);
        var last_behind: u5 = std.math.maxInt(u5);
        for (0..sinks_for + 1) |sunk| {
            const bottom = foot - @as(i32, @intCast(sunk));
            const side: layout.Cell = @bitCast(standing(item, bottom).cell);
            if (sunk > whole_for) {
                try t.expect(last_side >= side.ticks);
                if (sunk > whole_for + 1) try t.expect(last_side - side.ticks <= 2);
                last_side = side.ticks;
            }
            var copy = list;
            var trees: []woods.Item = &copy;
            var out: [most]layout.Sprite = undefined;
            const shades = take(&trees, .{ middle, foot - 100 }, bottom, &out);
            for (shades) |one| {
                const drawn: layout.Cell = @bitCast(one.cell);
                if (one.y != woods.sprite(item).y) continue;
                try t.expect(last_behind >= drawn.ticks);
                last_behind = drawn.ticks;
            }
        }
        try t.expectEqual(0, last_side);
        try t.expectEqual(0, last_behind);
    }
    // the root goes out by itself
    try t.expectEqual(woods.sprite(list[0]).cell, standing(list[0], foot - 30).cell);
}
