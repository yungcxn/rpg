//! what Dreck was wiped off on: the streak over a foe's own px, moving as it moves

const std = @import("std");
const palette = @import("palette");
const layout = @import("engine:shader/layout.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const BladeBeat = @import("../../art/weapon/BladeBeat.zig");
const Cutout = @import("../../art/weapon/Cutout.zig");
const wiped = @import("../../art/weapon/dreck/wiped.zig");
const Splash = @import("../../art/weapon/dreck/Splash.zig");
const stain = @import("../../art/weapon/dreck/stain.zig");
const flying = @import("../../art/weapon/dreck/flying.zig");
const base_sheet = @import("../../art/base/sheet.zig");
const Dreck = @import("../../system/weapon/Dreck.zig");
const Innards = @import("../../art/weapon/dreck/Innards.zig");
const entrails = @import("../../art/weapon/dreck/entrails.zig");
const haul = @import("../../art/weapon/dreck/haul.zig");
const grain = @import("../../art/base/grain.zig");
const stored = @import("../../art/base/stored.zig");
const player_pack = @import("../../art/player/pack.zig");
const player_look = @import("../../player/look.zig");
const wield = @import("../../player/wield.zig");
const Gutting = @import("../../system/weapon/Dreck/Gutting.zig");
const Player = @import("../../Player.zig");
const key_bias = @import("../key_bias.zig");
const FightSeen = @import("Seen.zig");
const Layer = @import("Layer.zig");

/// a foe's streak at most, the test below finds the worst
const max_streak = 420;
/// what flies and lies at once, the test below finds the worst
const max_splash = 1500;
/// every streak at once and all that flies and lies
pub const max_sprites = Dreck.streaks_most * max_streak + max_splash + max_ropes + max_leaned;
/// both ropes, the test below finds the worst
const max_ropes = 1800;
const max_leaned = 200;

// under whoever stands in it
const flat_key = -20;

pub fn add(sorted: *Sorted, seen: FightSeen) void {
    const splash = &seen.runs.dreck.splash;
    if (!splash.clean()) splashed(sorted, seen, splash);
    for (&seen.runs.dreck.gutting.ropes, 0..) |*rope, nth| {
        if (rope.live) roped(sorted, seen, rope, nth);
    }
}

// apart: two canvases on the stack only while a rope is out
noinline fn roped(sorted: *Sorted, seen: FightSeen, rope: *const Innards, nth: usize) void {
    const gutting = &seen.runs.dreck.gutting;
    const player = seen.player;
    const feet = fixed.px_float(player.feet_middle());
    const hauled = if (gutting.holds(nth)) wield.shown(player) else null;
    const frame = if (hauled) |now| now.hauls else null;
    const nodes = rope.strand(0);
    const near = nodes[0].at;
    const far = nodes[nodes.len - 1].at;
    const middle = [2]f64{
        @round((near[0] + far[0]) / 2),
        @round((near[1] - near[2] + far[1] - far[2]) / 2),
    };
    var lead: [4][2]f64 = undefined;
    const shouldered = frame != null and wield.hooked_view(player) == .side and
        (frame.?.rope == .taut or frame.?.rope == .trails);
    if (shouldered) {
        const way: f64 = if (player.dir == .left) -1 else 1;
        const over = haul.over_shoulder(frame.?.tilt);
        for (&lead, over[0..lead.len]) |*at, px| {
            at.* = .{ feet[0] + way * px[0], feet[1] - px[1] };
        }
    }
    var ends: entrails.Ends = .{};
    var cutout: Cutout = undefined;
    cutout.begin();
    entrails.draw(&cutout, rope, .{
        .middle = middle,
        .lead = if (shouldered) &lead else &.{},
        .taut = frame != null and frame.?.rope == .taut,
        .trembles = frame != null and frame.?.trembles,
    }, &ends);
    if (!rope.loose) {
        const at = [2]f64{ far[0] - middle[0], far[1] - far[2] - middle[1] };
        entrails.wound(&cutout, rope.kind, at);
    }
    var layer: Layer = undefined;
    const lying = rope.slapped;
    if (lying) lies_on(sorted, &layer, seen, rope, &cutout, middle);
    layer.begin(seen.cam);
    // thrown it hangs on the knife as that is drawn now, a tick on
    const thrown = frame != null and frame.?.rope == .whips;
    const hook = if (thrown) Gutting.hook_at(player) else near;
    // by night only what is wet on it catches a light, else nobody sees what he hauls at
    cutout.stamp(layer.pen().in_light(&.{ .snow, .peach }), .{
        middle[0] + @round(hook[0] - near[0]),
        middle[1] + @round(hook[1] - hook[2] - near[1] + near[2]),
    });
    const standing: f64 = if (rope.loose) near[1] else @max(near[1], far[1]);
    const over_him: f32 = if (player.dir == .up) -0.6 else 0.7;
    const in_air = @as(f32, @floatCast(@max(standing, feet[1]))) + over_him;
    layer.put(sorted, if (lying) @as(f32, @floatCast(rope.rests_at[1])) + flat_key else in_air);
    if (ends.n == 0) return;
    cutout.begin();
    for (ends.at[0..ends.n]) |end| entrails.spark(&cutout, end.at, rope.age, end.size);
    layer.begin(seen.cam);
    cutout.stamp(layer.lit_pen(), middle);
    layer.put(sorted, in_air + 4);
}

// the ground under it: a shade for cables; for guts a wet stain, wider than they are, which stays a
// moment longer
fn lies_on(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    rope: *const Innards,
    cutout: *const Cutout,
    middle: [2]f64,
) void {
    layer.begin(seen.cam);
    const back = @as(f32, @floatCast(rope.rests_at[1])) + flat_key - 1;
    if (rope.kind == .cables) {
        if (rope.gone() > 0) return;
        const pen = layer.pen();
        for (cutout.from[0]..cutout.to[0]) |row| for (cutout.from[1]..cutout.to[1]) |column| {
            if (cutout.px[row][column] == .clear) continue;
            pen.shade(
                middle[0] + to_float(column) - Cutout.middle,
                middle[1] + to_float(row) - Cutout.middle + 1,
            );
        };
        return layer.put(sorted, back);
    }
    const sinks = @max(0, rope.gone() - 0.55) * 2.2;
    const pen = layer.lit_pen();
    for (rope.strand(0)) |node| {
        var down: f64 = -2;
        while (down <= 3) : (down += 1) {
            var across: f64 = -3;
            while (across <= 3) : (across += 1) {
                const x = @round(node.at[0] + across);
                const y = @round(node.at[1] + down);
                const dry = 0.3 + 0.06 * (across * across + down * down);
                if (dry >= 1 or grain.soft(x - middle[0], y - middle[1], 21) < dry) continue;
                if (sinks > 0 and grain.soft(x - middle[0], y - middle[1], 17) <= sinks) continue;
                pen.put(x, y, .wine);
            }
        }
    }
    layer.put(sorted, back);
}

/// him as he throws his weight into the haul: his own frame pushed forward; false: he stands
pub fn add_leaned(sorted: *Sorted, player: *const Player, figure: layout.Sprite, key: f32) bool {
    const shown = wield.shown(player) orelse return false;
    const frame = shown.hauls orelse return false;
    if (@abs(frame.tilt) < 0.8) return false;
    return leaned(sorted, player, figure, frame.tilt, key);
}

noinline fn leaned(
    sorted: *Sorted,
    player: *const Player,
    figure: layout.Sprite,
    tilt: f64,
    key: f32,
) bool {
    const tile: layout.Cell = @bitCast(player_look.shown_cell(player));
    const body = player_pack.table.shown(player.level, .{ tile.tx, tile.ty }) orelse return false;
    var px: stored.Px = undefined;
    px.read(body.body, body.foot);
    const at = stored.stand(figure);
    var layer: Layer = undefined;
    layer.begin(.{ @floor(at[0]) - 64, @floor(at[1]) - 64 });
    const pen = layer.pen();
    const way: f64 = if (player.dir == .left) -1 else 1;
    const across = @as(i32, @intCast(px.tiles_wide)) * layout.tile_px;
    for (0..px.rows) |row| {
        const y = px.top + @as(i32, @intCast(row));
        const up: f64 = @floatFromInt(@max(0, -y));
        const aside = @round(way * tilt * up / 20);
        // bent so far his head comes lower
        const lower: f64 = if (up > 12 and @abs(tilt) > 3) 1 else 0;
        var column = px.left;
        while (column < px.left + across) : (column += 1) {
            const color = px.at(if (tile.flip) -1 - column else column, y);
            if (color == .clear) continue;
            pen.put(
                @round(at[0]) + @as(f64, @floatFromInt(column)) + aside,
                @round(at[1]) + @as(f64, @floatFromInt(y)) + lower,
                color,
            );
        }
    }
    layer.put(sorted, key);
    return true;
}

// apart: its layer and canvas are on the stack only while something flies or lies
noinline fn splashed(sorted: *Sorted, seen: FightSeen, splash: *const Splash) void {
    var layer: Layer = undefined;
    layer.begin(seen.cam);
    var back = std.math.inf(f32);
    for (&splash.stains.items) |*lying| {
        if (!lying.live()) continue;
        back = @min(back, lying.at[1]);
        stain.draw(layer.lit_pen(), lying);
    }
    if (back < std.math.inf(f32)) layer.put(sorted, back + flat_key);

    var cutout: Cutout = undefined;
    for (&splash.blisters.items) |*blister| {
        if (!blister.live() or blister.waits > 0) continue;
        cutout.begin();
        flying.blister(&cutout, blister);
        stamped(sorted, &layer, seen, &cutout, .{ blister.at[0], blister.at[1] }, blister.at[1]);
    }
    for (&splash.clots.items) |*clot| {
        if (!clot.live()) continue;
        cutout.begin();
        flying.clot(&cutout, clot);
        const at = [2]f64{ clot.at[0], clot.at[1] - clot.up };
        stamped(sorted, &layer, seen, &cutout, at, clot.at[1] + 1);
    }
    for (&splash.gushes.items) |*gush| {
        if (!gush.live()) continue;
        // about the middle of what still flies
        const middle = middle_of(gush) orelse continue;
        cutout.begin();
        flying.gush(&cutout, gush, middle);
        const at = [2]f64{ gush.at[0] + middle[0], gush.at[1] + middle[1] };
        stamped(sorted, &layer, seen, &cutout, at, gush.at[1] + 3);
    }
}

fn middle_of(gush: *const Splash.Gush) ?[2]f64 {
    var sum: [2]f64 = .{ 0, 0 };
    var n: f64 = 0;
    for (&gush.chains) |*chain| for (chain.lobes[0..chain.n]) |lobe| {
        if (lobe.down) continue;
        const place = lobe.place(gush);
        sum = .{ sum[0] + place[0], sum[1] - place[1] };
        n += 1;
    };
    return if (n == 0) null else .{ @round(sum[0] / n), @round(sum[1] / n) };
}

fn stamped(
    sorted: *Sorted,
    layer: *Layer,
    seen: FightSeen,
    cutout: *const Cutout,
    at: [2]f64,
    key: f32,
) void {
    layer.begin(seen.cam);
    cutout.stamp(layer.lit_pen(), .{ @round(at[0]), @round(at[1]) });
    layer.put(sorted, key);
}

pub fn hand(_: *Sorted, _: FightSeen, _: layout.Sprite, _: f32) bool {
    return false;
}

/// the streak on foe `i`, drawn as `body` at `key` now
pub fn add_worn(
    sorted: *Sorted,
    dreck: *const Dreck,
    i: usize,
    body: layout.Sprite,
    key: f32,
) void {
    const own = dreck.streak_on(i) orelse return;
    worn(sorted, own, body, key);
}

// apart: its layer is on the stack only while there is a streak
noinline fn worn(sorted: *Sorted, own: *const Dreck.Streak, body: layout.Sprite, key: f32) void {
    const shown: layout.Cell = @bitCast(body.cell);
    const size: layout.Size = @bitCast(body.size);
    if (size.second_page) return;
    const look: Look = .{
        .from = .{ @as(usize, shown.tx) * layout.tile_px, @as(usize, shown.ty) * layout.tile_px },
        .size = .{ @as(usize, size.w) * layout.tile_px, @as(usize, size.h) * layout.tile_px },
        .flip = shown.flip,
        .map = palette.map_of(@fromBackingInt(@intCast(shown.tint))),
    };
    const feet = [2]f64{
        @floatFromInt(@as(i32, size.w) * (layout.tile_px / 2) + size.feet_x),
        @floatFromInt(@as(i32, size.h) * layout.tile_px - size.feet_up),
    };
    const box = look.inked() orelse return;
    const on: wiped.Body = .{
        .left = to_float(box[0][0]) - feet[0],
        .right = to_float(box[1][0]) - feet[0],
        .top = to_float(box[0][1]) - feet[1],
        .bottom = to_float(box[1][1]) - feet[1],
    };
    const seen: wiped.Seen = .{
        .level = own.level,
        .rightward = own.rightward,
        .drawn = own.drawn(),
        .age = @floatFromInt(own.age / BladeBeat.film_ticks),
        .gone = own.gone(),
    };
    const at = [2]f64{ @floor(body.x), @floor(body.y) };
    var layer: Layer = undefined;
    layer.begin(.{ @floatCast(at[0]), @floatCast(at[1]) });
    const pen = layer.lit_pen();
    for (box[0][1]..box[1][1] + 1) |row| for (box[0][0]..box[1][0] + 1) |column| {
        const under = look.color(column, row);
        if (under == .clear) continue;
        const x = to_float(column);
        const y = to_float(row);
        const wet = wiped.color(on, seen, x - feet[0], y - feet[1]) orelse continue;
        pen.put(at[0] + x, at[1] + y, if (own.level < 2) wiped.over(wet, under) else wet);
    };
    layer.put(sorted, key + key_bias.wiped_on);
}

const Look = struct {
    from: [2]usize,
    size: [2]usize,
    flip: bool,
    map: [16]palette.Color,

    fn color(look: Look, column: usize, row: usize) palette.Color {
        const across = if (look.flip) look.size[0] - 1 - column else column;
        const index = base_sheet.pixel(look.from[0] + across, look.from[1] + row);
        return if (index == 0) .clear else look.map[index];
    }

    // its first and last inked column and row
    fn inked(look: Look) ?[2][2]usize {
        var first = look.size;
        var last: [2]usize = .{ 0, 0 };
        for (0..look.size[1]) |row| for (0..look.size[0]) |column| {
            if (look.color(column, row) == .clear) continue;
            first = .{ @min(first[0], column), @min(first[1], row) };
            last = .{ @max(last[0], column), @max(last[1], row) };
        };
        return if (first[0] > last[0]) null else .{ first, last };
    }
};

fn to_float(n: usize) f64 {
    return @floatFromInt(n);
}

test "dreck: a streak covers a foe's own px alone, however big, and stays in its room" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const test_util = @import("../../system/test_util.zig");
    const view_mob = @import("../mob.zig");
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 12);
    var most: usize = 0;
    var buffers: Sorted.Buffers(max_streak, 0) = .{};
    for (std.enums.values(@TypeOf(game.mobs.kind[0]))) |kind| {
        game.mobs.kind[0] = kind;
        if (game.mobs.row(0).beam != null) continue;
        errdefer std.debug.print("M {t}\n", .{kind});
        const body = view_mob.sprite(&game, 0);
        for (0..3) |level| {
            var sorted = buffers.sorted();
            const own: Dreck.Streak = .{ .level = @intCast(level), .age = 60, .life = 300 };
            worn(&sorted, &own, body, 100);
            try t.expect(sorted.n > 8);
            most = @max(most, sorted.n);
            for (sorted.items[0..sorted.n]) |item| {
                const size: layout.Size = @bitCast(body.size);
                try t.expect(item.s.x >= @floor(body.x) and
                    item.s.x < body.x + @as(f32, @floatFromInt(size.w)) * layout.tile_px);
            }
        }
    }
    errdefer std.debug.print("M most {d}\n", .{most});
    try t.expect(most <= max_streak * 3 / 4 and most > max_streak / 4);
}

test "dreck: level 3 without end into one foe, all that flies and lies has its room" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    const fight = @import("../fight.zig");
    const test_util = @import("../../system/test_util.zig");
    var buffers: Sorted.Buffers(max_splash * 2, 256) = .{};
    var most: usize = 0;
    for (1..4) |blade| {
        var game = Game.init_plain();
        _ = test_util.mob_target(&game, 18);
        game.player.weapon = .dreck;
        game.skilltree.set_blade_level(.dreck, @intCast(blade));
        for (0..420) |k| {
            game.mobs.hp[0] = 9000;
            game.vitals.stamina = 9000;
            game.step(test_util.press(if (k < 300) .attack else .heavy));
            const feet = fixed.px_float(game.player.feet_middle());
            var sorted = buffers.sorted();
            const cam = [2]f32{ feet[0] - 213, feet[1] - 120 };
            add(&sorted, fight.seen(&game, cam, .{ 427, 240 }));
            most = @max(most, sorted.n);
        }
    }
    errdefer std.debug.print("M most {d}\n", .{most});
    try t.expect(most > max_splash / 4 and most < max_splash * 3 / 4);
}
