//! the hud in one row: hearts, gauges, the left and right hand, card minis; toast and hints

const std = @import("std");
const cards = @import("../../cards.zig");
const Game = @import("../../Game.zig");
const Binder = @import("../../cards/Binder.zig");
const text = @import("../../ui/text.zig");
const ui_hint = @import("../../ui/hint.zig");
const motion = @import("../../ui/motion.zig");
const catalog = @import("../../items/catalog.zig");
const controls = @import("../../input/controls.zig");
const combat = @import("../../fight/combat.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const scene = @import("../scene.zig");
const Skilltree = @import("../../Skilltree.zig");
const keycaps = @import("keycaps.zig");
const player_health = @import("../../player/health.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const art_menu_cards = @import("../../art/menu/cards.zig");
const art_props = @import("../../art/props.zig");
const engine = @import("engine");
const items = @import("../../items.zig");
const Form = @import("../../player/Form.zig");

pub const max_hearts = Skilltree.heart_cap / player_health.heart;
pub const hud_margin = 4;
// the row sits 3 px over the margin: less empty screen above it (the user 2026-12-06, -14)
const row_y = hud_margin - 3;
const heart_w = 11;
const heart_h = 10;
const heart_pitch = 12;
const heart_bar_gap = 3;
const bar_pitch = 6;
const bar_count = 3;
const bar_stack_h = bar_pitch * bar_count + 1;
const hand_gap = 4;

fn bars_x_for(hearts: usize) i32 {
    return hud_margin + @as(i32, @intCast(hearts - 1)) * heart_pitch + heart_w + heart_bar_gap;
}

pub fn bar_pieces(vessel: u16) usize {
    return player_health.bar_middles(vessel) + 2;
}

fn bars_w_for(vessel: u16) u32 {
    const pieces = bar_pieces(vessel);
    var w: u32 = 0;
    for (0..pieces) |i| w += art_hud.stamina.width[piece_kind(i, pieces)];
    return w;
}

// the left hand's x after the bars; the right hand's sign beside it, the minis after that
fn left_x_for(hearts: usize, vessel: u16) i32 {
    return bars_x_for(hearts) + @as(i32, @intCast(bars_w_for(vessel))) + hand_gap;
}

fn sign_x_for(hearts: usize, vessel: u16) i32 {
    return left_x_for(hearts, vessel) + engine.layout.tile_px + hand_gap;
}

fn minis_x_for(hearts: usize, vessel: u16) i32 {
    return sign_x_for(hearts, vessel) + engine.layout.tile_px + mini_gap;
}

const hearts_y = row_y + (bar_stack_h - heart_h) / 2;
const count_w = 7;
const digit_dy = engine.layout.tile_px - art_font.cap - 2;
const shadow_dy = 14;

const chip_v = [3][2]f32{ .{ -0.8, -1.6 }, .{ 0.9, -1.3 }, .{ 0.2, -2.0 } };
const chip_fall = 0.22;

const mini_gap = 6;
const mini_pitch = 12;
const mini_dy = 1;

// the pickup toast: one slim row, the icon and its line on a plate as tall as the hud's row
const toast_min_w = 40;
const toast_pad = 4;
const toast_icon_gap = 1;
const toast_h = 22;
const toast_icon_dy = (toast_h - engine.layout.tile_px) / 2;
const toast_text_dy = (toast_h - art_font.line) / 2;
const toast_y = row_y + engine.layout.tile_px + 6;
const pips_dy = engine.layout.tile_px;
const pip_pitch = 5;
const pip_dx = 2;
const hint_y = toast_y + toast_h + 2;
const hint_key_dy = 6;
const blink_ticks = 16;

pub fn fps(out: []engine.layout.Sprite, view_w: f32, rate: f32) usize {
    var buf: [16]u8 = undefined;
    const line = std.fmt.bufPrint(&buf, "{d:.0} fps", .{rate}) catch return 0;
    const w: f32 = @floatFromInt(text.layout.line_px(line));
    return lettering.text_at(out, line, view_w - hud_margin - w, hud_margin, .{});
}

pub fn draw(out: []engine.layout.Sprite, game: *const Game, glyphs: bool, view_h: f32) usize {
    const h = &game.ui.hud;
    var n: usize = 0;
    const hearts = game.skilltree.max_health / player_health.heart;
    for (0..hearts) |i| {
        var x: f32 = @floatFromInt(hud_margin + i * heart_pitch);
        var y: f32 = hearts_y;
        const hit = i == h.heart and h.heart_t < motion.heart_flash + motion.heart_chips;
        if (hit and h.heart_t == motion.heart_flash) y += 1;
        const heart_look = player_health.look(game.vitals.health, i);
        if (heart_look == .half) {
            out[n] = engine.cell.hud(x, y, art_hud.heart_empty);
            n += 1;
        }
        const c = switch (heart_look) {
            .full => art_hud.heart_full,
            .full_cracked => art_hud.heart_full_cracked,
            .half => art_hud.heart_half,
            .cracked => art_hud.heart_cracked,
            .empty => art_hud.heart_empty,
        };
        out[n] = engine.cell.hud(x, y, c);
        n += 1;
        if (!hit) continue;
        if (h.heart_t < motion.heart_flash) {
            out[n] = engine.cell.hud(x, y, art_hud.heart_flash);
            n += 1;
            continue;
        }
        x += heart_w / 2;
        y += heart_h / 2;
        const age: f32 = @floatFromInt(h.heart_t - motion.heart_flash);
        for (chip_v, 0..) |v, k| {
            const cx = x + v[0] * age;
            const cy = y + v[1] * age + chip_fall * age * age / 2;
            out[n] = engine.cell.hud(@round(cx), @round(cy), art_hud.heart_chips[k % 2]);
            n += 1;
        }
    }

    const bars_x = bars_x_for(hearts);
    n += stamina_bar(out[n..], bars_x, row_y, game);
    n += mana_bar(out[n..], bars_x, row_y + bar_pitch, game);
    const vessel = game.skilltree.vessel;
    const wolf_share = game.vitals.wolf_time / Game.wolf_max;
    const wolf_y = row_y + 2 * bar_pitch;
    const wolf_box = art_hud.stamina.wolf_box;
    const wolf_fill = art_hud.stamina.wolf_fill;
    n += gauge_in(out[n..], bars_x, wolf_y, bar_pieces(vessel), wolf_share, wolf_box, wolf_fill);

    n += left_hand(out[n..], game, @floatFromInt(left_x_for(hearts, vessel)));
    const sign = h.sign(@backingInt(game.player.weapon));
    if (shows_sign(game.player.shape()) and sign.class < art_hud.weapon_sign.len) {
        const sign_cell = art_hud.weapon_sign[sign.class][@backingInt(sign.pose)];
        const sign_x: f32 = @floatFromInt(sign_x_for(hearts, vessel));
        out[n] = engine.cell.hud(sign_x, row_y + shadow_dy, art_hud.ground_shadow[0]);
        out[n + 1] = engine.cell.hud(sign_x, row_y, sign_cell);
        n += 2;
    }

    n += minis(out[n..], game, @floatFromInt(minis_x_for(hearts, vessel)));
    n += toast(out[n..], game, view_h);
    n += hint(out[n..], game, glyphs);
    return n;
}

// only a form that holds the right hand's classes shows their sign: the wolf's claws are none
// and the sword there would mislead
fn shows_sign(shape: *const Form) bool {
    return shape.armed and shape.weapon == null and !shape.arms;
}

// the active left quickslot's item over three marks (empty, filled, active); it blinks when
// the morph key found no ring there
fn left_hand(out: []engine.layout.Sprite, game: *const Game, x0: f32) usize {
    const inv = &game.inventory;
    var n: usize = 0;
    const refused = game.hint == .no_ring or game.hint == .cold_ring;
    const blink = refused and game.hint_t < blink_ticks and game.hint_t / 4 % 2 == 0;
    if (inv.held()) |held| if (!blink) {
        out[n] = engine.cell.hud(x0, row_y + shadow_dy, art_hud.ground_shadow[1]);
        n += 1;
        n += stack(out[n..], x0, row_y, held, inv.count_of(held), 0);
    };
    for (inv.left, 0..) |slot, k| {
        const mark: usize = if (k == inv.left_at) 2 else @intFromBool(slot != null);
        const x = x0 + @as(f32, @floatFromInt(pip_dx + k * pip_pitch));
        out[n] = engine.cell.hud(x, row_y + pips_dy, art_props.items.pips[if (blink) 0 else mark]);
        n += 1;
    }
    return n;
}

// the key a hint's line starts with (its words are the language's, after the key)
const hint_keys = std.enums.EnumArray(ui_hint.Hint, ?controls.Action).init(.{
    .ring = .morph,
    .scroll = .swap,
    .cycle = .left_hand,
    .use = .interact,
    .no_ring = .morph,
    .cold_ring = null,
});

fn entry_of(act: controls.Action) controls.Entry {
    inline for (comptime std.enums.values(controls.Action)) |a| if (a == act) {
        return comptime controls.entry(text.lang, a);
    };
    unreachable;
}

fn slide_px(ticks: u32, width: u32) ?u32 {
    if (ticks >= motion.toast_ticks) return null;
    if (ticks < motion.toast_in) return width * (motion.toast_in - ticks) / motion.toast_in;
    if (ticks < motion.toast_in + motion.toast_hold) return 0;
    return width * (ticks - motion.toast_in - motion.toast_hold + 1) / motion.toast_out;
}

// the one line hint under the toast: the key (or pad glyph) and what it does now
fn hint(out: []engine.layout.Sprite, game: *const Game, glyphs: bool) usize {
    const act = hint_keys.get(game.hint);
    const words = text.lang.hints.get(game.hint);
    const key_w: u32 = if (act) |a| keycaps.caps_px(entry_of(a), .world, glyphs) + 4 else 0;
    const w = plate.even(@max(toast_min_w, toast_pad + key_w + text.layout.line_px(words) +
        plate.inset));
    const out_px = slide_px(game.hint_t, w + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    var n = plate.draw(out, x, hint_y, .{ .w = w, .h = toast_h }, false);
    if (act) |a| {
        const kx = x + toast_pad;
        n += keycaps.caps(out[n..], entry_of(a), .world, glyphs, kx, hint_y + hint_key_dy);
    }
    const tx = x + toast_pad + @as(f32, @floatFromInt(key_w));
    n += lettering.text_at(out[n..], words, tx, hint_y + toast_text_dy, .{ .tick = game.tick });
    return n;
}

fn minis(out: []engine.layout.Sprite, game: *const Game, x0: f32) usize {
    if (game.cards.worn_count() == 0) return 0;
    const ctx = game.card_context();
    for (0..Binder.slots) |k| {
        const x = x0 + @as(f32, @floatFromInt(k * mini_pitch));
        const y: f32 = row_y + mini_dy;
        const card = game.cards.worn[k] orelse {
            out[k] = art_menu_cards.mini_empty(x, y);
            continue;
        };
        const frame: usize = @backingInt(cards.info(card).frame());
        out[k] = switch (game.cards.mini_of(@intCast(k), ctx)) {
            .empty => art_menu_cards.mini_empty(x, y),
            .down => art_menu_cards.mini_back(x, y),
            .lit => art_menu_cards.mini(frame, true, x, y),
            .dim => art_menu_cards.mini(frame, false, x, y),
        };
    }
    return Binder.slots;
}

fn stamina_bar(out: []engine.layout.Sprite, bars_x: i32, y: f32, game: *const Game) usize {
    const S = art_hud.stamina;
    const h = &game.ui.hud;
    const pieces = bar_pieces(game.skilltree.vessel);
    const fill = player_health.bar_fill(game.vitals.stamina, game.skilltree.vessel);
    const x0: f32 = @floatFromInt(bars_x + @as(i32, motion.shake(h.red)));
    var n = bar_boxes(out, pieces, x0, y, if (h.red > 0) S.red_box else S.box);
    if (h.trail > fill) n += bar_px(out[n..], pieces, x0, y, h.trail, S.trail, S.trail_cut);
    n += bar_px(out[n..], pieces, x0, y, fill, S.fill, S.fill_cut);
    return n;
}

fn mana_bar(out: []engine.layout.Sprite, bars_x: i32, y: f32, game: *const Game) usize {
    const S = art_hud.stamina;
    const red = game.ui.hud.mana_red;
    const pieces = bar_pieces(game.skilltree.vessel);
    const fill = player_health.bar_fill(game.vitals.mana, game.skilltree.vessel);
    const x0: f32 = @floatFromInt(bars_x + @as(i32, motion.shake(red)));
    const n = bar_boxes(out, pieces, x0, y, if (red > 0) S.red_box else S.box);
    return n + bar_px(out[n..], pieces, x0, y, fill, S.mana_fill, S.mana_cut);
}

fn bar_boxes(out: []engine.layout.Sprite, pieces: usize, x0: f32, y: f32, box: [3]u32) usize {
    var x = x0;
    for (0..pieces) |i| {
        const kind = piece_kind(i, pieces);
        out[i] = engine.cell.hud(x, y, box[kind]);
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return pieces;
}

fn piece_kind(i: usize, pieces: usize) usize {
    if (i == 0) return 0;
    if (i + 1 == pieces) return 2;
    return 1;
}

fn bar_px(
    out: []engine.layout.Sprite,
    pieces: usize,
    x0: f32,
    y: f32,
    px: u8,
    whole: [3]u32,
    cuts: [3][3]u32,
) usize {
    var n: usize = 0;
    var x = x0;
    var at: u8 = 0;
    for (0..pieces) |i| {
        const kind = piece_kind(i, pieces);
        const w = art_hud.stamina.fill_px[kind];
        if (px <= at) break;
        out[n] = engine.cell.hud(x, y, if (px >= at + w) whole[kind] else cuts[kind][px - at - 1]);
        n += 1;
        at += w;
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return n;
}

fn gauge_in(
    out: []engine.layout.Sprite,
    bars_x: i32,
    y: f32,
    pieces: usize,
    share: f32,
    box: [3]u32,
    fill: [3]u32,
) usize {
    const pieces_f: f32 = @floatFromInt(pieces);
    var n: usize = 0;
    var x: f32 = @floatFromInt(bars_x);
    for (0..pieces) |i| {
        const kind = piece_kind(i, pieces);
        out[n] = engine.cell.hud(x, y, box[kind]);
        n += 1;
        if (share * pieces_f >= @as(f32, @floatFromInt(i)) + 0.5) {
            out[n] = engine.cell.hud(x, y, fill[kind]);
            n += 1;
        }
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return n;
}

pub fn stack(
    out: []engine.layout.Sprite,
    x: f32,
    y: f32,
    it: items.Id,
    count: u8,
    lift: f32,
) usize {
    out[0] = engine.cell.hud(x, y - lift, catalog.table.get(it).icon);

    if (count <= 1) return 1;
    const digits = [1]u8{'0' + @as(u8, @min(count, 9))};
    return 1 + lettering.text_at(
        out[1..],
        &digits,
        x + engine.layout.tile_px + 1,
        y + digit_dy,
        .{},
    );
}

comptime {
    @setEvalBranchQuota(1_000_000);
    const bottom = hint_y + toast_h + hud_margin;
    if (bottom > @import("engine").frame.min_view_h) {
        @compileError("the hud under the smallest view");
    }
    var hearts_n: usize = 3;
    while (hearts_n <= max_hearts) : (hearts_n += 1) {
        var vessel: u16 = player_health.start_vessel;
        while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
            const minis_x = minis_x_for(hearts_n, vessel);
            const hearts_end = hud_margin + (hearts_n - 1) * heart_pitch + heart_w;
            if (minis_x < hearts_end) @compileError("the card minis over the hearts");
            const edge = minis_x + Binder.slots * mini_pitch + hud_margin;
            if (edge > scene.min_view_w) @compileError("the hud row off the narrowest view");
            const fill = player_health.bar_fill_total(vessel);
            if (fill > std.math.maxInt(u8)) @compileError("fill over u8");
        }
    }
    const digit_space: text.layout.Space = .{ .w = count_w, .h = engine.layout.tile_px };
    for ("0123456789") |digit| {
        digit_space.require_at(1, digit_dy, &.{digit}, .{}, "stack digit");
    }

    const icon_w = toast_pad + engine.layout.tile_px + toast_icon_gap;
    const toast_room = scene.min_view_w - 2 * hud_margin;
    const text_space: text.layout.Space = .{
        .w = toast_room - icon_w - plate.rim.right,
        .h = toast_h - plate.rim.top - plate.rim.bottom,
        .edge = 0,
    };
    for (text.languages) |l| for (l.items.values) |named| {
        const line = std.fmt.comptimePrint(l.bag.toast, .{ 255, named.name });
        text_space.require_at(0, toast_text_dy - plate.rim.top, line, .{ .bold = .gild }, "toast");
    };
    // a hint's plate grows to its words: key and words stay inside the narrowest view
    for (text.languages) |l| for (std.enums.values(ui_hint.Hint)) |h| {
        const words = l.hints.get(h);
        text.layout.check(words);
        const key_w: u32 = if (hint_keys.get(h)) |a| @max(
            keycaps.caps_px(controls.entry(l, a), .world, false),
            keycaps.caps_px(controls.entry(l, a), .world, true),
        ) + 4 else 0;
        const hint_w: u32 = toast_pad + key_w + text.layout.line_px(words) + plate.inset;
        if (hint_w > toast_room) @compileError("a hint wider than the narrowest view: " ++ words);
    };
}

// the bag covers the toast's place under the hearts, so with the bag out the toast sits in
// the view's lower left corner, under the bag's lowest edge
pub fn toast(out: []engine.layout.Sprite, game: *const Game, view_h: f32) usize {
    const h = &game.ui.hud;
    const it: items.Id = @fromBackingInt(@intCast(h.toast_item));
    var buf: [32]u8 = undefined;
    const line = std.fmt.bufPrint(
        &buf,
        text.lang.bag.toast,
        .{ h.toast_n, text.lang.items.get(it).name },
    ) catch
        return 0;
    const icon_w = toast_pad + engine.layout.tile_px + toast_icon_gap;
    const w = plate.even(@max(toast_min_w, icon_w + text.layout.line_px(line) + plate.inset));
    const out_px = h.toast_out_px(w + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    const y = if (game.ui.bag.shown()) view_h - hud_margin - toast_h else toast_y;
    var n = plate.draw(out, x, y, .{ .w = w, .h = toast_h }, false);
    out[n] = engine.cell.hud(x + toast_pad, y + toast_icon_dy, catalog.table.get(it).icon);
    n += 1;
    const setting: lettering.Ink = .{ .bold = .gild, .tick = game.tick };
    n += lettering.text_at(out[n..], line, x + icon_w, y + toast_text_dy, setting);
    return n;
}

test "the weapon sign: the class in hand by the bars, a swap flips it in 6 ticks" {
    const t = std.testing;
    var g = Game.init();
    g.step(.empty);
    var buf: [128]engine.layout.Sprite = undefined;
    const hearts = g.skilltree.max_health / player_health.heart;
    const at: f32 = @floatFromInt(sign_x_for(hearts, g.skilltree.vessel));
    const sign_cell = struct {
        fn of(list: []const engine.layout.Sprite, x: f32) u32 {
            for (list) |s| if (s.x == x and s.y == row_y) return s.cell;
            return engine.cell.empty;
        }
    }.of;
    const first = buf[0..draw(&buf, &g, false, scene.view_h)];
    const sword = art_hud.weapon_sign[@backingInt(combat.Weapon.hedgecutter)];
    const moon = art_hud.weapon_sign[@backingInt(combat.Weapon.moon)];
    try t.expectEqual(sword[0], sign_cell(first, at));
    var swap: controls.Actions = .empty;
    swap.insert(.swap);
    g.step(swap);
    try t.expectEqual(combat.Weapon.moon, g.player.weapon);
    const want = [_]u32{ sword[1], sword[1], sword[2], moon[2], moon[1], moon[1], moon[0] };
    for (want) |c| {
        try t.expectEqual(c, sign_cell(buf[0..draw(&buf, &g, false, scene.view_h)], at));
        g.step(.empty);
    }
}

test "a bar per px: whole pieces, then the last one cut" {
    const t = std.testing;
    const S = art_hud.stamina;
    const vessel = player_health.start_vessel;
    const pieces = bar_pieces(vessel);
    const total = player_health.bar_fill_total(vessel);
    var buf: [bar_pieces(Skilltree.vessel_cap)]engine.layout.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), bar_px(&buf, pieces, 0, 0, 0, S.fill, S.fill_cut));
    const first = S.fill_px[0] + 1;
    try t.expectEqual(@as(usize, 2), bar_px(&buf, pieces, 0, 0, first, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[0], buf[0].cell);
    try t.expectEqual(S.fill_cut[1][0], buf[1].cell);
    try t.expectEqual(@as(f32, @floatFromInt(S.width[0])), buf[1].x);
    try t.expectEqual(pieces, bar_px(&buf, pieces, 0, 0, total, S.fill, S.fill_cut));
    try t.expectEqual(S.fill[2], buf[pieces - 1].cell);
    try t.expectEqual(total, player_health.bar_fill(vessel, vessel));
    try t.expectEqual(@as(u8, 0), player_health.bar_fill(-1, vessel));
}

test "stamina px: every vessel, whole bar at full, monotone, never past the bar" {
    const t = std.testing;
    var vessel: u16 = player_health.start_vessel;
    while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
        const total = player_health.bar_fill_total(vessel);
        try t.expectEqual(total, player_health.bar_fill(@floatFromInt(vessel), vessel));
        try t.expectEqual(@as(u8, 0), player_health.bar_fill(0, vessel));
        try t.expectEqual(total, player_health.bar_fill(@floatFromInt(vessel + 50), vessel));
        var last: u8 = 0;
        for (0..vessel + 1) |stamina| {
            const px = player_health.bar_fill(@floatFromInt(stamina), vessel);
            try t.expect(px >= last and px <= total);
            last = px;
        }
    }
}

test "the hud at every max: hearts, bar pieces, trail, red box and flash at each length" {
    const t = std.testing;
    var buf: [256]engine.layout.Sprite = undefined;
    var health_max: u16 = Skilltree.start_health;
    while (health_max <= Skilltree.heart_cap) : (health_max += player_health.heart) {
        var vessel: u16 = player_health.start_vessel;
        while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
            var g = Game.init_plain();
            g.skilltree.max_health = health_max;
            g.skilltree.vessel = vessel;
            g.vitals.health = health_max;
            g.vitals.stamina = @floatFromInt(vessel);
            g.step(.empty);
            const pieces = bar_pieces(vessel);

            const full = buf[0..draw(&buf, &g, false, scene.view_h)];
            var hearts_seen: usize = 0;
            var fills: usize = 0;
            for (full) |s| {
                if (s.cell == art_hud.heart_full) hearts_seen += 1;
                if (s.cell == art_hud.stamina.fill[0] or s.cell == art_hud.stamina.fill[1] or
                    s.cell == art_hud.stamina.fill[2]) fills += 1;
            }
            try t.expectEqual(@as(usize, health_max / player_health.heart), hearts_seen);
            try t.expect(fills >= pieces);

            g.hurt(player_health.half_heart, .{ 0, 0 });
            g.vitals.stamina = @as(f32, @floatFromInt(vessel)) / 2;
            g.step(.empty);
            g.ui.hud.red = 3;
            const part = buf[0..draw(&buf, &g, false, scene.view_h)];
            var edge: f32 = 0;
            var box_cells: usize = 0;
            var trail_cells: usize = 0;
            for (part) |s| {
                edge = @max(edge, s.x);
                for (art_hud.stamina.red_box) |cell| box_cells += @intFromBool(s.cell == cell);
                for (art_hud.stamina.trail) |cell| trail_cells += @intFromBool(s.cell == cell);
            }
            try t.expectEqual(pieces, box_cells);
            try t.expect(trail_cells > 0);
            try t.expect(edge < scene.min_view_w);
        }
    }
}

test "the weapon sign only in a form that holds the right hand: human yes, wolf and cyborg no" {
    for (std.enums.values(Form.FormId)) |id| {
        try std.testing.expectEqual(id == .human, shows_sign(Form.forms.getPtrConst(id)));
    }
}

test "the card minis: three worn stay right of the hearts and hands at every heart count" {
    const t = std.testing;
    var buf: [256]engine.layout.Sprite = undefined;
    var health_max: u16 = Skilltree.start_health;
    while (health_max <= Skilltree.heart_cap) : (health_max += player_health.heart) {
        var g = Game.init_plain();
        g.skilltree.max_health = health_max;
        g.vitals.health = health_max;
        for (&g.cards.worn, 0..) |*w, k| w.* = std.enums.values(cards.Id)[k];
        const hearts = health_max / player_health.heart;
        const all = buf[0..draw(&buf, &g, false, scene.view_h)];
        var last_heart: f32 = 0;
        for (all) |s| if (s.cell == art_hud.heart_full) {
            last_heart = @max(last_heart, s.x + heart_w);
        };
        const sign_end = sign_x_for(hearts, g.skilltree.vessel) + engine.layout.tile_px;
        const x0: f32 = @floatFromInt(minis_x_for(hearts, g.skilltree.vessel));
        const n = minis(&buf, &g, x0);
        try t.expectEqual(@as(usize, Binder.slots), n);
        for (buf[0..n]) |s| {
            try t.expect(s.x >= last_heart and s.x >= @as(f32, @floatFromInt(sign_end)));
        }
    }
}
