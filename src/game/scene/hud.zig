// the hud: hearts, stamina, mana and wolf gauges, the held item, the pickup toast
const std = @import("std");
const art = @import("../art.zig");
const tile_px = art.tile_px;
const world_mod = @import("../world.zig");
const Game = @import("../Game.zig");
const Cards = @import("../cards.zig");
const text = @import("../text.zig");
const ui = @import("../ui.zig");
const items = @import("../items.zig");
const input = @import("../input.zig");
const combat = @import("../combat.zig");
const ink = @import("ink.zig");
const plate = @import("plate.zig");

pub const hearts = 3;
pub const hud_margin = 4;
const heart_pitch = tile_px + 2;
const bar_gap = 2;
const slot_gap = 4;

const mana_dy = 7;

const chip_v = [3][2]f32{ .{ -0.8, -1.6 }, .{ 0.9, -1.3 }, .{ 0.2, -2.0 } };
const chip_fall = 0.22;

const mini_gap = 5;
const mini_pitch = 12;
const mini_dy = 1;

const weapon_sign_at = [2]f32{ 40, 25 };

const toast_min_w = 48;
const toast_pad = 4;
const toast_icon_gap = 3;
const toast_icon_dy = 2;
const toast_text_dy = 7;
const toast_h = plate.even(toast_text_dy + art.font.cap + art.font.descender + 5);
const toast_y = 48;

pub fn draw(out: []art.Sprite, game: *const Game) usize {
    const h = &game.ui.hud;
    var n: usize = 0;
    for (0..hearts) |i| {
        var x: f32 = @floatFromInt(hud_margin + i * heart_pitch);
        var y: f32 = hud_margin;
        const hit = i == h.heart and h.heart_t < ui.heart_flash + ui.heart_chips;
        if (hit and h.heart_t == ui.heart_flash) y += 1;
        const left = @as(i32, game.health) - @as(i32, @intCast(i * 2));
        if (left == 1) {
            out[n] = art.hud(x, y, art.heart_empty);
            n += 1;
        }
        const c = if (left >= 2)
            art.heart_full
        else if (left == 1)
            art.heart_half
        else
            art.heart_empty;
        out[n] = art.hud(x, y, c);
        n += 1;
        if (!hit) continue;
        if (h.heart_t < ui.heart_flash) {
            out[n] = art.hud(x, y, art.heart_flash);
            n += 1;
            continue;
        }
        x += tile_px / 2;
        y += tile_px / 2;
        const age: f32 = @floatFromInt(h.heart_t - ui.heart_flash);
        for (chip_v, 0..) |v, k| {
            const cx = x + v[0] * age;
            const cy = y + v[1] * age + chip_fall * age * age / 2;
            out[n] = art.hud(@round(cx), @round(cy), art.heart_chips[k % 2]);
            n += 1;
        }
    }

    const bar_y = hud_margin + tile_px + bar_gap;
    n += stamina_bar(out[n..], bar_y, game);
    const mana_share = game.mana / combat.max_mana;
    n += gauge_in(out[n..], bar_y + mana_dy, mana_share, art.stamina.box, art.stamina.mana_fill);
    const wolf_share = game.wolf_time / Game.wolf_max;
    const wolf_y = bar_y + 2 * mana_dy;
    n += gauge_in(out[n..], wolf_y, wolf_share, art.stamina.wolf_box, art.stamina.wolf_fill);
    const sign = h.sign(@backingInt(game.player.weapon));
    const sign_cell = art.weapon_sign[sign.class][@backingInt(sign.pose)];
    out[n] = art.hud(weapon_sign_at[0], weapon_sign_at[1], sign_cell);
    n += 1;
    const slot_x: f32 = @floatFromInt(hud_margin + hearts * heart_pitch + slot_gap);
    out[n] = art.hud(slot_x, hud_margin, art.items.slot);
    n += 1;

    if (game.inventory.held) |held| n += stack(out[n..], slot_x, hud_margin, held, 0, 0);
    n += minis(out[n..], game, slot_x + tile_px + mini_gap);
    n += toast(out[n..], game);
    return n;
}

fn minis(out: []art.Sprite, game: *const Game, x0: f32) usize {
    if (game.cards.worn_count() == 0) return 0;
    const ctx = game.card_context();
    for (0..Cards.slots) |k| {
        const x = x0 + @as(f32, @floatFromInt(k * mini_pitch));
        const y: f32 = hud_margin + mini_dy;
        const card = game.cards.worn[k] orelse {
            out[k] = art.card_parts.mini_empty(x, y);
            continue;
        };
        const frame: usize = @backingInt(Cards.info(card).frame());
        out[k] = switch (game.cards.mini_of(@intCast(k), ctx)) {
            .empty => art.card_parts.mini_empty(x, y),
            .down => art.card_parts.mini_back(x, y),
            .lit => art.card_parts.mini(frame, true, x, y),
            .dim => art.card_parts.mini(frame, false, x, y),
        };
    }
    return Cards.slots;
}

pub const stamina_px = Game.stamina_px;

fn stamina_bar(out: []art.Sprite, y: f32, game: *const Game) usize {
    const S = art.stamina;
    const h = &game.ui.hud;
    const fill = stamina_px(game.stamina);
    const box = if (h.red > 0) S.red_box else S.box;
    const x0: f32 = @floatFromInt(hud_margin + @as(i32, h.shake()));
    var n: usize = 0;
    var x = x0;
    for (0..S.pieces) |i| {
        const kind = piece_kind(i);
        out[n] = art.hud(x, y, box[kind]);
        n += 1;
        x += @floatFromInt(S.width[kind]);
    }

    if (h.trail > fill) n += bar_px(out[n..], x0, y, h.trail, S.trail, S.trail_cut);
    n += bar_px(out[n..], x0, y, fill, S.fill, S.fill_cut);
    return n;
}

fn piece_kind(i: usize) usize {
    return if (i == 0) 0 else if (i + 1 == art.stamina.pieces) 2 else 1;
}

fn bar_px(out: []art.Sprite, x0: f32, y: f32, px: u8, whole: [3]u32, cuts: [3][3]u32) usize {
    var n: usize = 0;
    var x = x0;
    var at: u8 = 0;
    for (0..art.stamina.pieces) |i| {
        const kind = piece_kind(i);
        const w = art.stamina.fill_px[kind];
        if (px <= at) break;
        out[n] = art.hud(x, y, if (px >= at + w) whole[kind] else cuts[kind][px - at - 1]);
        n += 1;
        at += w;
        x += @floatFromInt(art.stamina.width[kind]);
    }

    return n;
}

fn gauge_in(out: []art.Sprite, y: f32, share: f32, box: [3]u32, fill: [3]u32) usize {
    const pieces: f32 = art.stamina.pieces;
    var n: usize = 0;
    var x: f32 = hud_margin;
    for (0..art.stamina.pieces) |i| {
        const kind = piece_kind(i);
        out[n] = art.hud(x, y, box[kind]);
        n += 1;
        if (share * pieces >= @as(f32, @floatFromInt(i)) + 0.5) {
            out[n] = art.hud(x, y, fill[kind]);
            n += 1;
        }
        x += @floatFromInt(art.stamina.width[kind]);
    }

    return n;
}

pub fn stack(out: []art.Sprite, x: f32, y: f32, it: items.Item, count: u8, lift: f32) usize {
    out[0] = art.hud(x, y - lift, items.info.get(it).icon);

    if (count <= 1) return 1;
    const digits = [1]u8{'0' + @as(u8, @min(count, 9))};
    return 1 + ink.text_at(out[1..], &digits, x + tile_px + 1, y + tile_px - art.font.cap - 1, .{});
}

pub fn toast(out: []art.Sprite, game: *const Game) usize {
    const h = &game.ui.hud;
    const it: items.Item = @fromBackingInt(@intCast(h.toast_item));
    var buf: [32]u8 = undefined;
    const line = std.fmt.bufPrint(&buf, "*+{d}* {s}", .{ h.toast_n, items.info.get(it).name }) catch
        return 0;
    const icon_w = toast_pad + tile_px + toast_icon_gap;
    const w = plate.even(@max(toast_min_w, icon_w + text.line_px(line) + plate.inset));
    const out_px = h.toast_out_px(w + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    var n = plate.draw(out, x, toast_y, .{ .w = w, .h = toast_h }, false);
    out[n] = art.hud(x + toast_pad, toast_y + toast_icon_dy, items.info.get(it).icon);
    n += 1;
    const setting: ink.Ink = .{ .bold = .gild, .tick = game.tick };
    n += ink.text_at(out[n..], line, x + icon_w, toast_y + toast_text_dy, setting);
    return n;
}

test "the weapon sign: the class in hand by the bars, a swap flips it in 6 ticks" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(.empty);
    var buf: [128]art.Sprite = undefined;
    const sign_cell = struct {
        fn of(list: []const art.Sprite) u32 {
            for (list) |s| if (s.x == weapon_sign_at[0] and s.y == weapon_sign_at[1]) {
                return s.cell;
            };
            return art.empty;
        }
    }.of;
    try t.expectEqual(art.weapon_sign[0][0], sign_cell(buf[0..draw(&buf, &g)]));
    var swap: input.Actions = .empty;
    swap.insert(.swap);
    g.step(swap);
    try t.expectEqual(combat.Weapon.great, g.player.weapon);
    const want = [_]u32{
        art.weapon_sign[0][1], art.weapon_sign[0][1], art.weapon_sign[0][2],
        art.weapon_sign[1][2], art.weapon_sign[1][1], art.weapon_sign[1][1],
        art.weapon_sign[1][0],
    };
    for (want) |c| {
        try t.expectEqual(c, sign_cell(buf[0..draw(&buf, &g)]));
        g.step(.empty);
    }
}

test "stamina per px: whole pieces, then the last one cut" {
    const t = std.testing;
    const S = art.stamina;
    var buf: [S.pieces]art.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), bar_px(&buf, 0, 0, 0, S.fill, S.fill_cut));
    try t.expectEqual(@as(usize, 2), bar_px(&buf, 0, 0, S.fill_px[0] + 1, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[0], buf[0].cell);
    try t.expectEqual(S.fill_cut[1][0], buf[1].cell);
    try t.expectEqual(@as(f32, @floatFromInt(S.width[0])), buf[1].x);
    try t.expectEqual(@as(usize, S.pieces), bar_px(&buf, 0, 0, S.fill_total, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[2], buf[S.pieces - 1].cell);
    try t.expectEqual(@as(u8, S.fill_total), stamina_px(Game.max_stamina));
    try t.expectEqual(@as(u8, 0), stamina_px(-1));
}
