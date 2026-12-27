//! the row on his back in the body shown now, whatever he holds, and the row that falls off him

const std = @import("std");
const SheetStrip = @import("engine:sheet/Strip.zig");
const layout = @import("engine:shader/layout.zig");
const Game = @import("../../../../Game.zig");
const player_form_cyborg = @import("../../../../player/form/cyborg.zig");
const player_look = @import("../../../../player/look.zig");
const Rockets = @import("../../../../system/weapon/Rockets.zig");
const fight_form_cyborg_rockets = @import("../../../../fight/form/cyborg/rockets.zig");
const arm_band = @import("../../../../art/form/cyborg/arm_band.zig");
const Hands = @import("../../../../art/form/cyborg/Hands.zig");
const back_fin = @import("../../../../art/form/cyborg/rockets/back_fin.zig");
const hull = @import("../../../../art/form/cyborg/rockets/hull.zig");
const rail = @import("../../../../art/form/cyborg/rockets/rail.zig");
const at_rest = @import("../at_rest.zig");
const hand_grip = @import("../hand_grip.zig");
const Purse = @import("../Purse.zig");

pub const tables = std.EnumArray(arm_band.Arm, *const Hands).init(.{
    .saber = &@import("../../../../art/form/cyborg/hands/saber.zig").hands,
    .buster = &@import("../../../../art/form/cyborg/hands/buster.zig").hands,
    .punch = &@import("../../../../art/form/cyborg/hands/punch.zig").hands,
    .staff = &@import("../../../../art/form/cyborg/hands/staff.zig").hands,
    .fangs = &@import("../../../../art/form/cyborg/hands/fangs.zig").hands,
    .iron = &@import("../../../../art/form/cyborg/hands/iron.zig").hands,
    .wheel = &@import("../../../../art/form/cyborg/hands/wheel.zig").hands,
    .umbrella = &@import("../../../../art/form/cyborg/hands/umbrella.zig").hands,
    .thrower = &@import("../../../../art/form/cyborg/hands/thrower.zig").hands,
    .pipe = &@import("../../../../art/form/cyborg/hands/pipe.zig").hands,
    .drill = &@import("../../../../art/form/cyborg/hands/drill.zig").hands,
    .fork = &@import("../../../../art/form/cyborg/hands/fork.zig").hands,
});

pub const row_most = 240;
const frame_ticks = Rockets.frame_ticks;
// past what else rests on his back, from the front and from behind
const past_all = 0.03;

/// his neck in the world and how far he leans, in the body shown now
const Bent = struct {
    feet: [2]f64,
    neck: [2]f64,
    lean: f64,
    dir: SheetStrip.Dir,
    // the pipes of his body's level stand on the shoulder of his arm
    piped: bool,
};

fn bent(game: *const Game, body: layout.Sprite) ?Bent {
    const player = &game.player;
    const dir = player_look.shown_dir(player);
    const own: struct { *const Hands, usize, [2]f64 } = seen: {
        const shown: layout.Cell = @bitCast(body.cell);
        if (player.in_hand()) |arm| {
            if (arm_band.bands.get(arm).spot_at(shown.tx, shown.ty)) |spot| {
                break :seen .{ tables.get(arm), spot, hand_grip.feet_of(body) };
            }
        }
        const index = at_rest.cell_of(shown.tx, shown.ty) orelse 0;
        break :seen .{ at_rest.hands, index, at_rest.feet_of(body) };
    };
    const hands, const spot, const feet = own;
    // an arm laid before its neck was: no fin is drawn
    if (hands.lean.len == 0) return null;
    return .{
        .feet = feet,
        .neck = hands.at(.neck, dir, spot),
        .lean = @floatFromInt(hands.lean[spot]),
        .dir = dir,
        .piped = player_form_cyborg.is_worn(player),
    };
}

fn place(how: Bent, seat: usize, count: usize, turn: usize) rail.Place {
    var own = switch (how.dir) {
        .right => rail.beside(how.neck, how.lean, seat, count),
        .left => left: {
            // a cell mirrors about the line left of its middle px
            const right = rail.beside(.{ -1 - how.neck[0], how.neck[1] }, how.lean, seat, count);
            break :left rail.Place{
                .at = .{ -1 - right.at[0], right.at[1] },
                .deg = 180 - right.deg,
            };
        },
        .down => rail.splayed(how.neck, .ahead, seat, count, turn),
        .up => rail.splayed(how.neck, if (how.piped) .away_piped else .away, seat, count, turn),
    };
    own.at = .{ how.feet[0] + own.at[0], how.feet[1] + own.at[1] };
    return own;
}

// all that says how the row is drawn
const Row = struct {
    corner: [2]i32,
    white: bool,
    level: u2,
    fins: [fight_form_cyborg_rockets.row_most]?back_fin.Fin,

    fn same(row: *const Row, other: *const Row) bool {
        const alike = @reduce(.And, @as(@Vector(2, i32), row.corner) == other.corner) and
            row.white == other.white and row.level == other.level;
        if (!alike) return false;
        for (&row.fins, &other.fins) |*own, *fin| {
            if (!std.meta.eql(own.*, fin.*)) return false;
        }
        return true;
    }
};

// the row as it was drawn last: he stands most of the time, so it is mostly the same
const Kept = struct {
    // that row and room for the one of this frame, by turns: neither is copied
    rows: [2]Row = undefined,
    last: u1 = 0,
    whole: bool = false,
    n: usize = 0,
    sprites: [row_most]layout.Sprite = undefined,
};
var kept: Kept = .{};

pub fn add(purse: *Purse, game: *const Game, body: layout.Sprite, feet_key: f32) void {
    const row = &game.runs.rockets;
    if (row.gone >= row.fins) return;
    const how = bent(game, body) orelse return;
    const count = @max(fight_form_cyborg_rockets.rows[row.level], row.fins);
    const frame = game.tick / frame_ticks;
    const white = at_rest.flashes(body);
    const now = &kept.rows[kept.last ^ 1];
    now.corner = purse.layer.corner;
    now.white = white;
    now.level = row.level;
    for (&now.fins) |*fin| fin.* = null;
    for (row.gone..row.fins) |seat| {
        if (game.tick < row.out[seat]) continue;
        const own = place(how, seat, count, row.volley);
        const fin: back_fin.Fin = .{
            .foot = own.at,
            .deg = own.deg,
            .age = (game.tick - row.out[seat]) / frame_ticks,
            .full = row.full != null and
                game.tick >= row.full_at + back_fin.whole * frame_ticks,
            .count = count,
            .beat = frame + seat,
            .glow = frame / 2 + seat,
            .seen = own.seen,
        };
        now.fins[seat] = fin.plain();
    }
    const key = if (how.dir == .up) feet_key + past_all else feet_key - past_all;
    const still = kept.whole and now.same(&kept.rows[kept.last]);
    if (still) return purse.again(kept.sprites[0..kept.n], key);
    kept.last ^= 1;

    var pen = purse.layer.pen();
    if (white) pen.remap = &at_rest.white;
    for (&now.fins) |*seat| if (seat.*) |*fin| {
        back_fin.draw(pen, hull.looks[row.level], fin.*);
    };
    const from = purse.sorted.n;
    kept.whole = purse.left >= row_most and purse.sorted.items.len - from >= row_most;
    purse.pay(key, row_most, .{});
    const drawn = purse.sorted.items[from..purse.sorted.n];
    kept.n = drawn.len;
    for (kept.sprites[0..drawn.len], drawn) |*own, item| own.* = item.s;
}

/// changed back: each springs out of his back, turns over, lies in the grass and goes out
pub fn fallen(purse: *Purse, game: *const Game) void {
    const shed = game.runs.rockets.shed orelse return;
    const ticks = game.tick -% shed.tick;
    if (ticks >= Rockets.shed_ticks) return;
    const back: f64 = switch (shed.dir) {
        .right => -1,
        .left => 1,
        .down, .up => 0,
    };
    for (0..shed.n) |i| back_fin.fallen(
        purse.layer.pen(),
        hull.looks[shed.level],
        .{ shed.feet[0], shed.feet[1] },
        back,
        i,
        @as(f64, @floatFromInt(ticks)) / frame_ticks,
    );
    purse.pay(shed.feet[1] + 1, row_most, .{});
}

test "on back: standing it is not drawn anew, and looks as if it were, whatever moves" {
    const t = std.testing;
    const Layer = @import("../../../fight/Layer.zig");
    const Sorted = @import("engine:Sorted.zig");
    const cull = @import("engine:cull.zig");
    const fixed = @import("engine:fixed.zig");
    const test_rockets = @import("../../../../system/weapon/test_rockets.zig");
    var layer: Layer = undefined;
    var buffers: [2]Sorted.Buffers(row_most, 0) = @splat(.{});
    var game = test_rockets.armed(.staff, 3, .right);
    test_rockets.fill(&game, 3);
    game.runs.rockets.full = null;
    game.runs.rockets.fins = 4;
    var stood: usize = 0;
    for (0..160) |tick| {
        const row = &game.runs.rockets;
        // still, a fin more, on the way, struck, full
        if (tick == 40) row.fins = 5;
        if (tick == 40) row.out[4] = game.tick;
        if (tick == 120) row.full = 2;
        row.ready = std.math.maxInt(u32);
        if (tick == 80) game.vitals.hurt_cool = 30;
        game.step(if (tick > 60 and tick < 76) .initOne(.right) else .empty);
        const body = player_look.framed(&game.player, player_look.sprite_at(&game.player, 1));
        const feet = fixed.px_float(game.player.feet_middle());
        var n: [2]usize = undefined;
        for (&buffers, &n, [2]bool{ false, true }) |*buffer, *own, anew| {
            var sorted = buffer.sorted();
            layer.begin(.{ feet[0] - 160, feet[1] - 90 });
            var purse: Purse = .{ .sorted = &sorted, .layer = &layer, .left = row_most };
            if (anew) kept.whole = false;
            const before = kept.last;
            add(&purse, &game, body, cull.bottom(body));
            stood += @intFromBool(!anew and before == kept.last);
            own.* = sorted.n;
        }
        try t.expectEqual(n[0], n[1]);
        for (buffers[0].items[0..n[0]], buffers[1].items[0..n[1]]) |a, b| {
            try t.expectEqual(a, b);
        }
    }
    errdefer std.debug.print("M stood {d}\n", .{stood});
    try t.expect(stood > 60 and stood < 130);
}

test "on back: in every cell of every arm, in every facing, each fin grows out of his body" {
    const t = std.testing;
    const base_sheet = @import("../../../../art/base/sheet.zig");
    const system_form_cyborg = @import("../../../../system/form/cyborg.zig");
    const cell_px = arm_band.cell * layout.tile_px;
    const near = 6;
    var each = system_form_cyborg.drawn.iterator();
    while (each.next()) |arm| {
        const hands = tables.get(arm);
        const band = arm_band.bands.get(arm);
        for (std.enums.values(SheetStrip.Dir)) |dir| for (0..hands.lean.len) |spot| {
            const facing: arm_band.Facing = switch (dir) {
                .right, .left => .right,
                .down => .down,
                .up => .up,
            };
            const at = band.at(facing, spot);
            const left = (band.tx + at[0] * arm_band.cell) * layout.tile_px;
            const top = (band.ty + at[1] * arm_band.cell) * layout.tile_px;
            const tx = left / layout.tile_px;
            const ty = top / layout.tile_px;
            const cell = arm_band.cell;
            if (!base_sheet.block_drawn(tx, ty, cell, cell)) continue;
            for ([_]bool{ false, true }) |piped| {
                const how: Bent = .{
                    .feet = .{ 24, 46 },
                    .neck = hands.at(.neck, dir, spot),
                    .lean = @floatFromInt(hands.lean[spot]),
                    .dir = dir,
                    .piped = piped,
                };
                for (0..5) |seat| {
                    const own = place(how, seat, 5, 0).at;
                    var nearest: f64 = cell_px;
                    for (0..cell_px) |y| for (0..cell_px) |x| {
                        const across = if (dir == .left) cell_px - 1 - x else x;
                        if (base_sheet.pixel(left + across, top + y) == 0) continue;
                        const off = [2]f64{ @floatFromInt(x), @floatFromInt(y) };
                        nearest = @min(nearest, @max(@abs(off[0] - own[0]), @abs(off[1] - own[1])));
                    };
                    errdefer std.debug.print("M {t} {t} cell {d} fin {d}: {d} px\n", .{
                        arm, dir, spot, seat, nearest,
                    });
                    try t.expect(nearest <= near);
                }
            }
        };
    }
}
