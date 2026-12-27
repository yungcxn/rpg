//! what shines on the cyborg's bodies of levels 2 and 3 at any hour: slots, chest fire, lens

const std = @import("std");
const daylight = @import("engine:daylight.zig");
const shader_hash = @import("engine:shader/hash.zig");
const Sorted = @import("engine:Sorted.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const WornPx = @import("../../../art/form/cyborg/WornPx.zig");
const worn_pack = @import("../../../art/form/cyborg/worn_pack.zig");
const cyborg_band = @import("../../../art/form/cyborg_band.zig");
const player_look = @import("../../../player/look.zig");
const base_run = @import("../../../art/base/run.zig");
const stored = @import("../../../art/base/stored.zig");
const player_form_cyborg = @import("../../../player/form/cyborg.zig");

/// the most px of one picture that shine
const most = 48;
/// he is drawn a second time over a foe under his boots (saber.zig)
pub const max_sprites = 2 * most;

/// over his body as the sheet's `sheet_cell` has it, standing where the figure `placed` does
pub fn add(
    sorted: *Sorted,
    game: *const Game,
    sheet_cell: u32,
    placed: layout.Sprite,
    key: f32,
) void {
    const player = &game.player;
    if (player.drawn_id() != .cyborg or game.statuses.is_stiff(.player)) return;
    const shown = player_form_cyborg.shining(player, sheet_cell) orelse return;
    var px: stored.Px = undefined;
    px.read(@intCast(shown.body), shown.foot);
    var left: usize = most;
    const pen: Pen = .{
        .sorted = sorted,
        .stands = stored.stand(placed),
        .flip = @as(layout.Cell, @bitCast(sheet_cell)).flip,
        .tick = game.tick,
        .key = key,
        .left = &left,
    };
    px.draw(pen, &as_is, std.math.minInt(i16), std.math.maxInt(i16));
}

const as_is = blk: {
    var map: [16]palette.Color = undefined;
    for (&map, 0..) |*to, i| to.* = @fromBackingInt(@intCast(i));
    break :blk map;
};

const Pen = struct {
    sorted: *Sorted,
    stands: [2]f32,
    flip: bool,
    tick: u32,
    key: f32,
    left: *usize,

    pub fn put(pen: Pen, x: f64, y: f64, drawn: palette.Color) void {
        if (pen.left.* == 0) return;
        pen.left.* -= 1;
        const column: i32 = @intFromFloat(x);
        const row: i32 = @intFromFloat(y);
        const across: f32 = @floatFromInt(if (pen.flip) -1 - column else column);
        const down: f32 = @floatFromInt(row - base_run.row);
        const dot = cell.sprite(
            pen.stands[0] + across,
            pen.stands[1] + down,
            cell.at(base_run.tx, base_run.ty),
            1,
            1,
        );
        const color = burnt(drawn, column, row, pen.tick);
        pen.sorted.add_keyed(cell.unlit(cell.tinted(dot, @backingInt(color))), pen.key);
    }
};

/// a tongue of the fire climbs a px in so many ticks
const lick_ticks = 5;
/// the metal round a slot is slower: it swells and cools
const swell_ticks = 22;

// the fire of his chest climbs behind its bars, the slots swell now and then, the lens is steady
fn burnt(drawn: palette.Color, x: i32, y: i32, tick: u32) palette.Color {
    return switch (drawn) {
        .peach => switch (spot(x, y +% @as(i32, @intCast(tick / lick_ticks))) % 8) {
            0, 1, 2 => .orange,
            3 => .peach,
            else => .sand,
        },
        .orange => if (spot(x, y +% @as(i32, @intCast(tick / swell_ticks * 7))) % 6 == 0)
            .sand
        else
            .orange,
        .clear, .ink, .wine, .navy, .red, .rust, .green, .lime, .sand => drawn,
        .purple, .blue, .pink, .sky, .snow => drawn,
    };
}

fn spot(x: i32, y: i32) u32 {
    return shader_hash.lowbias32(shader_hash.scramble(@bitCast(x)) +% @as(u32, @bitCast(y)));
}

// a warm one lays a mesh of red dots on dark grass and drowns the fire that throws it
const glow_color = 0x565656;
const glow_up = 9;

/// by night what burns on him lies on the ground round him, less when his back is turned
pub fn light(player: *const Player, sun: [3]f32, figure: layout.Sprite) ?layout.Light {
    if (player.drawn_id() != .cyborg or player.arms.deep > 0) return null;
    // the change puts it on him and takes it off: it lights once it is seen
    const changes = player.mode == .morph;
    if (changes and player_form_cyborg.shining(player, player_look.shown_cell(player)) == null)
        return null;
    const radius: f32 = switch (player_form_cyborg.body_level(player)) {
        2 => if (player.dir == .up) 12 else 18,
        3 => if (player.dir == .up) 16 else 28,
        else => return null,
    };
    const stands = stored.stand(figure);
    return .{
        .x = stands[0],
        .y = stands[1] - 1,
        .radius = radius,
        .color = daylight.by_night(glow_color, sun),
        .height = glow_up,
    };
}

test "furnace: what shines lies on the body of its level, as he stands and turned over" {
    const t = std.testing;
    var game = Game.init_plain();
    const player = &game.player;
    player.form = .cyborg;
    const after_dash = cyborg_band.dash_tx + 4 * cyborg_band.dash_w;
    var buffers: Sorted.Buffers(most, 0) = .{};
    var seen: usize = 0;
    for (worn_pack.table.tile) |key| for ([_]bool{ false, true }) |flip| {
        const at: layout.Cell = .{ .tx = @truncate(key), .ty = @intCast(key >> 8), .flip = flip };
        for (worn_pack.first..worn_pack.levels + 1) |level| {
            player.chassis = @intCast(level);
            const shown = player_form_cyborg.shining(player, @bitCast(at)) orelse continue;
            var own: stored.Px = undefined;
            own.read(@intCast(shown.body), shown.foot);
            // the arms' cells are three tiles wide, the drawn band's two, its dash three
            const in_block = at.tx % cyborg_band.facing_tiles;
            const dashes = in_block >= cyborg_band.dash_tx and in_block < after_dash;
            const wide: u8 = if (at.ty == cyborg_band.band_row and !dashes) 2 else 3;
            const placed = cell.sprite(200, 100, @bitCast(at), wide, 3);
            var body: WornPx = undefined;
            body.read(@intCast(level), placed);
            var sorted = buffers.sorted();
            add(&sorted, &game, @bitCast(at), placed, 0);
            if (sorted.n == 0 or sorted.n == most) {
                std.debug.print("{d} px shine at {any}, level {d}\n", .{ sorted.n, at, level });
                return error.TestUnexpectedResult;
            }
            seen += 1;
            for (sorted.items[0..sorted.n]) |dot| {
                const x: usize = @intFromFloat(dot.s.x - 200);
                const y: usize = @intFromFloat(dot.s.y + base_run.row - 100);
                try t.expect(body.at(x, y) != .clear);
                try t.expect(@as(layout.Size, @bitCast(dot.s.size)).unlit);
            }
        }
    };
    try t.expect(seen > 1000);
}

test "furnace: level 1 shows nothing, the fire moves, by day it lights no ground" {
    const t = std.testing;
    var game = Game.init_plain();
    const player = &game.player;
    player.form = .cyborg;
    const figure = player_look.sprite_at(player, 0);
    const night = [3]f32{ 0.05, 0.05, 0.1 };
    try t.expectEqual(null, player_form_cyborg.shining(player, figure.cell));
    try t.expectEqual(null, light(player, night, figure));
    player.chassis = 2;
    const less = light(player, night, figure).?;
    player.chassis = 3;
    const more = light(player, night, figure).?;
    try t.expect(more.radius > less.radius and more.color != 0);
    try t.expectEqual(0, light(player, .{ 1, 1, 1 }, figure).?.color);
    var changed = false;
    for (1..lick_ticks * 8) |tick| {
        changed = changed or burnt(.peach, 0, -10, @intCast(tick)) != burnt(.peach, 0, -10, 0);
        try t.expectEqual(palette.Color.sand, burnt(.sand, 0, -20, @intCast(tick)));
    }
    try t.expect(changed);
}
