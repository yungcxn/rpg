//! what a foe the pirate marked wears: the x stamped on him, its fire; how he shakes, is squashed

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const layout = @import("engine:shader/layout.zig");
const Ground = @import("../Ground.zig");
const hand = @import("../hand.zig");
const Sorted = @import("engine:Sorted.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Glimpse = @import("Glimpse.zig");
const Game = @import("../../../../Game.zig");
const Layer = @import("../../../fight/Layer.zig");
const view_mob = @import("../../../mob.zig");
const pressed_body = @import("../pressed_body.zig");
const number = @import("../../../../art/base/number.zig");
const BodyPx = @import("../../../../art/base/BodyPx.zig");
const entity_mob = @import("../../../../entity/mob.zig");
const mob_kind = @import("../../../../entity/mob/kind.zig");
const Brands = @import("../../../../system/weapon/Cutlass/Brands.zig");
const mark = @import("../../../../art/form/pirate/pistol/mark.zig");
const Blaze = @import("../../../../art/form/pirate/pistol/Blaze.zig");
const quarters = @import("../../../../art/form/pirate/pistol/quarters.zig");

// over the foe and his wounds, under what strikes him
const over = 1;
// strip frames from the last ball he lived through to his fire, and back from there to that ball
const burns_after = 7;
const kept_after = 2;

/// a heavy one: his x is bigger, no blow squashes him as deep
pub fn is_big(kind: entity_mob.Kind) bool {
    return mob_kind.table.get(kind).heft == .big;
}

const Outline = std.EnumArray(SheetStrip.Dir, Blaze.Body);

// as the fire asks for them, out of each kind's own walking picture
const outlines = measured: {
    @setEvalBranchQuota(20_000_000);
    var out: std.EnumArray(entity_mob.Kind, Outline) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var ways: Outline = .initUndefined();
        for (std.enums.values(SheetStrip.Dir)) |dir| {
            const standing = view_mob.standing.getPtrConst(kind).get(dir);
            ways.set(dir, outline_of(standing, is_big(kind)));
        }
        out.set(kind, ways);
    }
    break :measured out;
};

// px from his feet to the middle of the x: 9 on the crab, 12 on the banger, as high as he is
const middles = measured: {
    @setEvalBranchQuota(100_000);
    var out: std.EnumArray(entity_mob.Kind, f64) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var top: i8 = 0;
        const seen = outlines.getPtrConst(kind).getPtrConst(.right);
        for (seen.tops) |own| top = @min(top, own orelse 0);
        const high: f64 = @floatFromInt(-@as(i32, top));
        out.set(kind, number.half_even(high * 0.43));
    }
    break :measured out;
};

/// each small kind's own walking picture as the ball that kills it cuts it up; a big one falls as
/// it always does: none of it
pub const cuts = cut: {
    @setEvalBranchQuota(100_000_000);
    const Ways = std.EnumArray(SheetStrip.Dir, [4]quarters.Quarter);
    var out: std.EnumArray(entity_mob.Kind, Ways) = .initUndefined();
    for (std.enums.values(entity_mob.Kind)) |kind| {
        var ways: Ways = .initFill(quarters.uncut);
        if (!is_big(kind)) for (std.enums.values(SheetStrip.Dir)) |dir| {
            const body = view_mob.standing.getPtrConst(kind).get(dir);
            ways.set(dir, quarters.cut_up(body, middles.getPtrConst(kind).*));
        };
        out.set(kind, ways);
    }
    break :cut out;
};

/// the sprites his four quarters are at most, their shades with them
pub fn weight_of(kind: entity_mob.Kind, dir: SheetStrip.Dir) u32 {
    const shade = 4;
    var sprites: u32 = 0;
    for (cuts.getPtrConst(kind).getPtrConst(dir)) |*quarter|
        sprites += quarter.turns.sprites() + shade;
    return sprites;
}

/// the sprites of the x mob i wears and of the fire round him at most
pub fn worn_by(game: *const Game, i: usize) u32 {
    if (game.statuses.stacks(.mob(i), .x_mark) == 0) return 0;
    const brand = &game.runs.cutlass.brands.of[i];
    const now = Glimpse.now(game);
    if (brand.kept_at > now) return if (brand.hot_at > now) 115 else 150;
    return if (is_big(game.mobs.kind[i])) 350 else 235;
}

fn outline_of(comptime sprite: layout.Sprite, comptime big: bool) Blaze.Body {
    const body: BodyPx = .of(sprite);
    const picture = body.picture();
    const left: i32 = @intFromFloat(body.corner[0]);
    const top: i32 = @intFromFloat(body.corner[1]);
    var out: Blaze.Body = .{ .tops = @splat(null), .flanks = @splat(null) };
    // the columns no row has shown yet
    var bare = ~@as(@Int(.unsigned, body.w), 0);
    for (picture, 0..) |row, y| {
        var first = BodyPx.shown(row) & bare;
        bare &= ~first;
        while (first != 0) : (first &= first - 1) {
            const place = @as(i32, @ctz(first)) + left + Blaze.widest;
            if (place >= 0 and place < out.tops.len) out.tops[place] = top + @as(i32, y);
        }
    }
    for (Blaze.flanks_of(big), &out.flanks) |wanted, *sides| {
        const row = @as(i32, wanted orelse continue) - top;
        if (row < 0 or row >= body.h) continue;
        const seen = BodyPx.shown(picture[row]);
        if (seen == 0) continue;
        const last = @as(i32, body.w) - 1 - @clz(seen);
        sides.* = .{ @as(i32, @ctz(seen)) + left, last + left };
    }
    return out;
}

/// the x and the fire over mob i, drawn where it stands: whoever lifts its bar lifts them too
pub fn add(sorted: *Sorted, game: *const Game, i: usize, key: f32) void {
    const now = Glimpse.now(game);
    const shown = game.runs.cutlass.brands.shown(&game.statuses, i, now) orelse return;
    const kind = game.mobs.kind[i];
    const middle = fixed.float_of(game.mobs.middle(i)[0]) + shakes(game, i);
    const big = is_big(kind);
    var layer: Layer = undefined;
    // a view of its own round him: thrown up he may be seen while the place he stands on is not
    layer.begin(.{ middle - layout.max_art[0] / 2, key - layout.max_art[1] / 2 });
    layer.floats = Ground.Sea.at(game, .{ middle, key }).wet;
    const pen = layer.pen();
    if (shown.burns) if (shown.kept) |kept| if (kept >= burns_after) {
        const blaze: Blaze = .{
            .at = .{ middle, key },
            .body = outlines.getPtrConst(kind).getPtrConst(SheetStrip.facing(game.mobs.face[i])),
            .big = big,
            .squashed = squash_of(game, i),
        };
        blaze.draw(pen, kept - burns_after, Glimpse.now(game) / 2);
    };
    mark.draw(pen, .{
        .at = .{ middle, key - middles.get(kind) },
        .big = big,
        .parts = shown.parts,
        .since = shown.since,
        .hot = shown.hot,
        .kept = if (shown.kept) |kept| if (kept < mark.kept_life) kept else null else null,
        .beat = shown.beat,
        .burns = shown.burns,
        .t = Glimpse.now(game) / 2,
    });
    layer.put(sorted, key + over);
}

/// about to be shot he shakes, px to a side
pub fn shakes(game: *const Game, i: usize) f32 {
    const brand = &game.runs.cutlass.brands.of[i];
    if (brand.hot_at > Glimpse.now(game) or game.statuses.stacks(.mob(i), .x_mark) == 0) return 0;
    return if (Glimpse.now(game) / 2 % 2 == 0) -1 else 1;
}

const first_blow = [_]f64{ 0.82, 0.84, 0.92 };
const whole_blow = [_]f64{ 0.7, 0.74, 0.84, 0.94, 1.05 };
const kneels = 5;
const knees = 10;
const rises = 8;
const deepest = 0.675;

/// how high he is, 1: as he is
fn squash_of(game: *const Game, i: usize) f64 {
    const parts = game.statuses.stacks(.mob(i), .x_mark);
    if (parts == 0) return 1;
    const brand = &game.runs.cutlass.brands.of[i];
    const now = Glimpse.now(game);
    if (Brands.frames(brand.kept_at, now + 2 * kept_after)) |since| return knelt(since);
    const struck = Brands.frames(brand.struck_at, now) orelse return 1;
    if (struck < mark.bites_after) return 1;
    const curve: []const f64 = if (parts == 1) &first_blow else &whole_blow;
    if (struck - mark.bites_after >= curve.len) return 1;
    const deep = 1 - curve[struck - mark.bites_after];
    return 1 - if (is_big(game.mobs.kind[i])) deep * 0.5 else deep;
}

// he lived through the skull: down on a knee, and up again
fn knelt(since: u32) f64 {
    const step: f64 = @floatFromInt(since + 1);
    if (since < kneels) return 1 - 0.065 * step;
    if (since < kneels + knees) return deepest;
    if (since >= kneels + knees + rises) return 1;
    const k = (step - kneels - knees) / rises;
    return number.mix(deepest, 1, k * k * (3 - 2 * k));
}

/// in place of `sprite`, the foe as a blow squashes him, px by px; false: he is as he is
pub fn squashed(
    sorted: *Sorted,
    game: *const Game,
    i: usize,
    sprite: layout.Sprite,
    key: f32,
) bool {
    if (!game.runs.cutlass.awake) return false;
    const high = squash_of(game, i);
    var skins: [view_mob.most_skins]layout.Sprite = undefined;
    const size: layout.Size = @bitCast(sprite.size);
    if (high == 1 or size.second_page or view_mob.skins(game, i, &skins) > 0) return false;

    var layer: Layer = undefined;
    pressed_body.lay(&layer, game, sprite, size, .{ .high = high }, key);
    const middle = fixed.float_of(game.mobs.middle(i)[0]);
    hand.put_standing(&layer, sorted, key, key, Ground.Sea.at(game, .{ middle, key }).wet);
    return true;
}
