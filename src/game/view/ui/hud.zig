//! the hud in one row: hearts, gauges, the left and right hand, card minis; toast and hints

const std = @import("std");
const game_card = @import("../../card.zig");
const Game = @import("../../Game.zig");
const Binder = @import("../../card/Binder.zig");
const ui_text = @import("../../ui/text.zig");
const hint = @import("../../ui/hint.zig");
const motion = @import("../../ui/motion.zig");
const item_catalog = @import("../../item/catalog.zig");
const input_control = @import("../../input/control.zig");
const controls_menu = @import("../../ui/controls_menu.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const camera = @import("../camera.zig");
const Skilltree = @import("../../Skilltree.zig");
const keycap = @import("keycap.zig");
const health = @import("../../player/health.zig");
const hp = @import("../../fight/hp.zig");
const art_font = @import("../../art/font.zig");
const art_hud = @import("../../art/hud.zig");
const menu_card = @import("../../art/menu/card.zig");
const prop = @import("../../art/prop.zig");
const draw = @import("engine:draw.zig");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
const Run = @import("engine:sheet/Run.zig");
const game_item = @import("../../item.zig");
const fight_form = @import("../../fight/form.zig");
const weapon_set = @import("../../fight/form/vampire/weapon_set.zig");
const fight_form_pirate = @import("../../fight/form/pirate.zig");
const arm_band = @import("../../art/form/cyborg/arm_band.zig");
const Player = @import("../../Player.zig");
const fight_form_cyborg = @import("../../fight/form/cyborg.zig");
const Inventory = @import("../../player/Inventory.zig");

const max_hearts = Skilltree.heart_cap / hp.heart;
const hud_margin = 4;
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
    return health.bar_middles(vessel) + 2;
}

fn bars_w_for(vessel: u16) u32 {
    const pieces = bar_pieces(vessel);
    var width: u32 = 0;
    for (0..pieces) |i| width += art_hud.stamina.width[Run.slot(i, pieces)];
    return width;
}

// the left hand's x after the bars; the right hand's sign beside it, the minis after that
fn left_x_for(hearts: usize, vessel: u16) i32 {
    return bars_x_for(hearts) + @as(i32, @intCast(bars_w_for(vessel))) + hand_gap;
}

fn sign_x_for(hearts: usize, vessel: u16) i32 {
    return left_x_for(hearts, vessel) + layout.tile_px + hand_gap;
}

fn minis_x_for(hearts: usize, vessel: u16) i32 {
    return sign_x_for(hearts, vessel) + layout.tile_px + mini_gap;
}

const hearts_y = row_y + (bar_stack_h - heart_h) / 2;
const count_w = 7;
const digit_dy = layout.tile_px - art_font.cap - 2;
const shadow_dy = 14;

const chip_v = [3][2]f32{ .{ -0.8, -1.6 }, .{ 0.9, -1.3 }, .{ 0.2, -2.0 } };
const chip_fall = 0.22;

const set_name_ticks = 100;
const set_name_dy = layout.tile_px + 2;

const mini_gap = 6;
const mini_pitch = 12;
const mini_dy = 1;

// the pickup toast: one slim row, the icon and its line on a plate as tall as the hud's row
const toast_min_w = 40;
const toast_pad = 4;
const toast_icon_gap = 1;
const toast_h = 22;
// under the bag, clear of it
const toast_low = 1;
const toast_icon_dy = (toast_h - layout.tile_px) / 2;
const toast_text_dy = (toast_h - art_font.line) / 2;
const toast_y = row_y + layout.tile_px + 6;
const pips_dy = layout.tile_px;
const pip_pitch = 5;
const pip_dx = 2;
const hint_y = toast_y + toast_h + 2;
const hint_key_dy = 6;
const blink_ticks = 16;

pub fn fps(out: []layout.Sprite, view_w: f32, rate: f32) usize {
    var buf: [16]u8 = undefined;
    // an integer: the float formatter is ~1300 instructions, run every windowed frame
    const whole: u16 = @intFromFloat(@min(@round(rate), std.math.maxInt(u16)));
    const line = std.fmt.bufPrint(&buf, "{d} fps", .{whole}) catch return 0;
    const width: f32 = @floatFromInt(ui_text.layout.line_px(line));
    return lettering.text_at(out, line, view_w - hud_margin - width, hud_margin, .{});
}

/// each bag class's signs by its tag and level (art/hud.zig weapon_sign): full, half and edge
/// on; a class drawn once shows it at every level; the vampire's sets and the cyborg's arms
/// have theirs, the other forms' own classes none
const signs = signs: {
    const bag = std.enums.values(combat.Weapon)[0..class.in_hand];
    const drawn = std.meta.fieldNames(@TypeOf(art_hud.weapon_sign)).len;
    if (drawn != bag.len) @compileError("art/hud.zig weapon_sign: a sign per bag class");
    var out: std.EnumArray(combat.Weapon, ?[3][3]u32) = .initFill(null);
    for (bag) |weapon| {
        const sign = @field(art_hud.weapon_sign, @tagName(weapon));
        const every_level: [3][3]u32 = if (@TypeOf(sign) == [3]u32) @splat(sign) else sign;
        out.set(weapon, every_level);
    }
    for (std.meta.fieldNames(@TypeOf(art_hud.set_sign))) |set| {
        out.set(@field(combat.Weapon, set), @splat(@field(art_hud.set_sign, set)));
    }
    break :signs out;
};

/// the cell of `weapon`'s sign at its level in `pose`; null for a class with none
pub fn sign_cell(
    weapon: combat.Weapon,
    skilltree: *const Skilltree,
    pose: motion.Pose,
) ?u32 {
    const levels = signs.getPtrConst(weapon).* orelse return null;
    return levels[skilltree.blade_gain(weapon)][@backingInt(pose)];
}

pub fn sprites(
    out: []layout.Sprite,
    game: *const Game,
    glyphs: bool,
    view_h: f32,
) usize {
    const hud = &game.ui.hud;
    var n: usize = 0;
    const hearts = game.skilltree.max_health / hp.heart;
    for (0..hearts) |i| {
        var x: f32 = @floatFromInt(hud_margin + i * heart_pitch);
        var y: f32 = hearts_y;
        const hit = i == hud.heart and hud.heart_t < motion.heart_flash + motion.heart_chips;
        if (hit and hud.heart_t == motion.heart_flash) y += 1;
        const heart_look = health.look(game.vitals.health, i);
        if (heart_look == .half) {
            out[n] = cell.hud(x, y, art_hud.heart_empty);
            n += 1;
        }
        const heart_cell = switch (heart_look) {
            .full => art_hud.heart_full,
            .full_cracked => art_hud.heart_full_cracked,
            .half => art_hud.heart_half,
            .cracked => art_hud.heart_cracked,
            .empty => art_hud.heart_empty,
        };
        out[n] = cell.hud(x, y, heart_cell);
        n += 1;
        if (!hit) continue;
        if (hud.heart_t < motion.heart_flash) {
            out[n] = cell.hud(x, y, art_hud.heart_flash);
            n += 1;
            continue;
        }
        x += heart_w / 2;
        y += heart_h / 2;
        const age: f32 = @floatFromInt(hud.heart_t - motion.heart_flash);
        for (chip_v, 0..) |velocity, chip| {
            const chip_x = x + velocity[0] * age;
            const chip_y = y + velocity[1] * age + chip_fall * age * age / 2;
            out[n] = cell.hud(
                @round(chip_x),
                @round(chip_y),
                art_hud.heart_chips[chip % 2],
            );
            n += 1;
        }
    }

    const bars_x = bars_x_for(hearts);
    const vessel = game.skilltree.vessel;
    n += stamina_bar(out[n..], bars_x, row_y, &game.ui.hud, &game.vitals, vessel);
    n += mana_bar(out[n..], bars_x, row_y + bar_pitch, &game.ui.hud, &game.vitals, vessel);
    const form_y = row_y + 2 * bar_pitch;
    const form_box = art_hud.stamina.form_box;
    const form_fill = art_hud.stamina.form_fill;
    const form_time = game.vitals.form_time;
    n += gauge_in(out[n..], bars_x, form_y, bar_pieces(vessel), form_time, form_box, form_fill);

    const left_x: f32 = @floatFromInt(left_x_for(hearts, vessel));
    n += left_hand(out[n..], &game.inventory, game.hint_id, game.hint_t, left_x);
    const sign = hud.sign(game.player.wielded());
    const shown = shows_sign(&game.player);
    const sheet_cell = if (shown) sign_cell(sign.class, &game.skilltree, sign.pose) else null;
    if (sheet_cell) |sign_now| {
        const sign_x: f32 = @floatFromInt(sign_x_for(hearts, vessel));
        out[n] = cell.hud(sign_x, row_y + shadow_dy, art_hud.ground_shadow[0]);
        out[n + 1] = cell.hud(sign_x, row_y, sign_now);
        n += 2;
    }
    n += set_name(out[n..], game, @floatFromInt(sign_x_for(hearts, vessel)));

    const minis_x: f32 = @floatFromInt(minis_x_for(hearts, vessel));
    if (game.cards.worn_count() > 0) {
        n += minis(out[n..], &game.cards, game.card_context(), minis_x);
    }
    n += toast(out[n..], &game.ui, game.tick, view_h);
    n += hint_line(out[n..], game.hint_id, game.hint_t, game.tick, glyphs);
    return n;
}

// a vampire's set, a pirate's hat or an arm just swapped to by its name under its sign, for a while
fn set_name(out: []layout.Sprite, game: *const Game, x: f32) usize {
    const held = game.player.wielded();
    const name = name: {
        if (weapon_set.id_of(held)) |set| break :name ui_text.lang.sets.get(set);
        if (fight_form_pirate.hat_of(held)) |hat| break :name ui_text.lang.hats.get(hat);
        if (fight_form_cyborg.arm_of(held)) |arm| break :name ui_text.lang.arms.get(arm);
        return 0;
    };
    if (game.ui.hud.flip_t >= set_name_ticks) return 0;
    return lettering.text_at(out, name, x, row_y + set_name_dy, .{ .plain = .gild });
}

// a form that holds the right hand's classes shows their sign, the vampire and the pirate their
// set's, the cyborg his arm's: the wolf wears his weapons, all of them to be seen on
// him, the alien's body is his, the zombie's sticks in him
// to be fixed in ui-redo (ui-hud): worn on the body is no reason to hide it from the hud
fn shows_sign(player: *const Player) bool {
    const shape = player.shape();
    if (shape.sets == .wolf or shape.sets == .alien or shape.sets == .zombie) return false;
    if (shape.sets != .none or player.in_hand() != null) return true;
    return shape.armed and shape.weapon == null and !shape.arms;
}

// the active left quickslot's item over three marks (empty, filled, active); it blinks when
// the morph key found no ring there
fn left_hand(
    out: []layout.Sprite,
    inventory: *const Inventory,
    shown_hint: hint.Id,
    hint_t: u8,
    left_x: f32,
) usize {
    var n: usize = 0;
    const refused = shown_hint == .no_ring or shown_hint == .cold_ring;
    const blink = refused and hint_t < blink_ticks and hint_t / 4 % 2 == 0;
    if (inventory.held()) |held| if (!blink) {
        out[n] = cell.hud(left_x, row_y + shadow_dy, art_hud.ground_shadow[1]);
        n += 1;
        n += stack(out[n..], left_x, row_y, held, inventory.counts().get(held), 0);
    };
    for (inventory.left, 0..) |slot, index| {
        const active = index == inventory.active_quickslot;
        const mark: usize = if (active) 2 else @intFromBool(slot != null);
        const x = left_x + @as(f32, @floatFromInt(pip_dx + index * pip_pitch));
        const pip = if (blink) 0 else mark;
        out[n] = cell.hud(x, row_y + pips_dy, prop.items.pips[pip]);
        n += 1;
    }
    return n;
}

// the key a hint's line starts with (its words are the language's, after the key)
const hint_keys = std.enums.EnumArray(hint.Id, ?input_control.Action).init(.{
    .ring = .morph,
    .scroll = .swap,
    .cycle = .left_hand,
    .use = .interact,
    .no_ring = .morph,
    .cold_ring = null,
});

fn entry_of(act: input_control.Action) controls_menu.Entry {
    inline for (comptime std.enums.values(input_control.Action)) |action| if (action == act) {
        return comptime controls_menu.entry(ui_text.lang, action);
    };
    unreachable;
}

fn slide_px(ticks: u32, width: u32) ?u32 {
    if (ticks >= motion.toast_ticks) return null;
    if (ticks < motion.toast_in) return width * (motion.toast_in -
        ticks) / motion.toast_in;
    if (ticks < motion.toast_in + motion.toast_hold) return 0;
    return width * (ticks - motion.toast_in - motion.toast_hold + 1) / motion.toast_out;
}

// the one line hint under the toast: the key (or pad glyph) and what it does now
fn hint_line(
    out: []layout.Sprite,
    shown_hint: hint.Id,
    hint_t: u8,
    tick: u32,
    glyphs: bool,
) usize {
    if (hint_t >= motion.toast_ticks) return 0;
    const act = hint_keys.get(shown_hint);
    const words = ui_text.lang.hints.get(shown_hint);
    const key_w: u32 = if (act) |action|
        keycap.caps_px(entry_of(action), .world, glyphs) + 4
    else
        0;
    const words_px = ui_text.layout.line_px(words);
    const width = plate.even(@max(toast_min_w, toast_pad + key_w + words_px + plate.inset));
    const out_px = slide_px(hint_t, width + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    var n = plate.draw(out, x, hint_y, .{ .w = width, .h = toast_h }, false);
    if (act) |action| {
        const key_x = x + toast_pad;
        n += keycap.caps(out[n..], entry_of(action), .world, glyphs, key_x, hint_y + hint_key_dy);
    }
    const text_x = x + toast_pad + @as(f32, @floatFromInt(key_w));
    n += lettering.text_at(out[n..], words, text_x, hint_y + toast_text_dy, .{ .tick = tick });
    return n;
}

fn minis(
    out: []layout.Sprite,
    binder: *const Binder,
    ctx: Binder.Context,
    left_x: f32,
) usize {
    for (0..Binder.slots) |slot| {
        const x = left_x + @as(f32, @floatFromInt(slot * mini_pitch));
        const y: f32 = row_y + mini_dy;
        const id = binder.worn[slot] orelse {
            out[slot] = menu_card.mini_empty(x, y);
            continue;
        };
        const frame: usize = @backingInt(game_card.info(id).frame());
        out[slot] = switch (binder.mini_of(@intCast(slot), ctx)) {
            .empty => menu_card.mini_empty(x, y),
            .down => menu_card.mini_back(x, y),
            .lit => menu_card.mini(frame, true, x, y),
            .dim => menu_card.mini(frame, false, x, y),
        };
    }
    return Binder.slots;
}

fn stamina_bar(
    out: []layout.Sprite,
    bars_x: i32,
    y: f32,
    hud: *const motion.Hud,
    vitals: *const health.Vitals,
    vessel: u16,
) usize {
    const stamina = art_hud.stamina;
    const pieces = bar_pieces(vessel);
    const fill = health.bar_fill(vitals.stamina, vessel);
    const left_x: f32 = @floatFromInt(bars_x + @as(i32, motion.shake(hud.red)));
    var n = bar_boxes(out, pieces, left_x, y, if (hud.red > 0) stamina.red_box else stamina.box);
    if (hud.trail > fill) {
        n += bar_px(out[n..], pieces, left_x, y, hud.trail, stamina.trail, stamina.trail_cut);
    }
    n += bar_px(out[n..], pieces, left_x, y, fill, stamina.fill, stamina.fill_cut);
    return n;
}

fn mana_bar(
    out: []layout.Sprite,
    bars_x: i32,
    y: f32,
    hud: *const motion.Hud,
    vitals: *const health.Vitals,
    vessel: u16,
) usize {
    const stamina = art_hud.stamina;
    const red = hud.mana_red;
    const pieces = bar_pieces(vessel);
    const fill = health.bar_fill(vitals.mana, vessel);
    const left_x: f32 = @floatFromInt(bars_x + @as(i32, motion.shake(red)));
    const n = bar_boxes(out, pieces, left_x, y, if (red > 0) stamina.red_box else stamina.box);
    return n + bar_px(out[n..], pieces, left_x, y, fill, stamina.mana_fill, stamina.mana_cut);
}

fn bar_boxes(
    out: []layout.Sprite,
    pieces: usize,
    left_x: f32,
    y: f32,
    box: [3]u32,
) usize {
    var x = left_x;
    for (0..pieces) |i| {
        const kind = Run.slot(i, pieces);
        out[i] = cell.hud(x, y, box[kind]);
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return pieces;
}

fn bar_px(
    out: []layout.Sprite,
    pieces: usize,
    left_x: f32,
    y: f32,
    px: u8,
    whole: [3]u32,
    cuts: [3][3]u32,
) usize {
    var n: usize = 0;
    var x = left_x;
    var at: u8 = 0;
    for (0..pieces) |i| {
        const kind = Run.slot(i, pieces);
        const fill_w = art_hud.stamina.fill_px[kind];
        if (px <= at) break;
        const sheet_cell = if (px >= at + fill_w) whole[kind] else cuts[kind][px - at - 1];
        out[n] = cell.hud(x, y, sheet_cell);
        n += 1;
        at += fill_w;
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return n;
}

fn gauge_in(
    out: []layout.Sprite,
    bars_x: i32,
    y: f32,
    pieces: usize,
    form_time: u32,
    box: [3]u32,
    fill: [3]u32,
) usize {
    var n: usize = 0;
    var x: f32 = @floatFromInt(bars_x);
    for (0..pieces) |i| {
        const kind = Run.slot(i, pieces);
        out[n] = cell.hud(x, y, box[kind]);
        n += 1;
        if (2 * form_time * pieces >= (2 * i + 1) * health.form_max) {
            out[n] = cell.hud(x, y, fill[kind]);
            n += 1;
        }
        x += @floatFromInt(art_hud.stamina.width[kind]);
    }

    return n;
}

pub fn stack(
    out: []layout.Sprite,
    x: f32,
    y: f32,
    id: game_item.Id,
    count: u16,
    lift: f32,
) usize {
    out[0] = cell.hud(x, y - lift, item_catalog.table.getPtrConst(id).icon);

    if (count <= 1) return 1;
    const digits = [1]u8{'0' + @as(u8, @min(count, 9))};
    const digits_x = x + layout.tile_px + 1;
    return 1 + lettering.text_at(out[1..], &digits, digits_x, y + digit_dy, .{});
}

comptime {
    @setEvalBranchQuota(1_000_000);
    const bottom = hint_y + toast_h + hud_margin;
    if (bottom > draw.min_view_h) {
        @compileError("the hud under the smallest view");
    }
    var hearts: usize = 3;
    while (hearts <= max_hearts) : (hearts += 1) {
        var vessel: u16 = Skilltree.start_vessel;
        while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
            const minis_x = minis_x_for(hearts, vessel);
            const hearts_end = hud_margin + (hearts - 1) * heart_pitch + heart_w;
            if (minis_x < hearts_end) @compileError("the card minis over the hearts");
            const edge = minis_x + Binder.slots * mini_pitch + hud_margin;
            if (edge > camera.min_view_w) @compileError("the hud row off the narrowest view");
            const fill = health.bar_fill_total(vessel);
            if (fill > std.math.maxInt(u8)) @compileError("fill over u8");
        }
    }
    const digit_space: ui_text.layout.Space = .{ .w = count_w, .h = layout.tile_px };
    for ("0123456789") |digit| {
        digit_space.require_at(1, digit_dy, &.{digit}, .{}, "stack digit");
    }

    const icon_w = toast_pad + layout.tile_px + toast_icon_gap;
    const toast_room = camera.min_view_w - 2 * hud_margin;
    const text_space: ui_text.layout.Space = .{
        .w = toast_room - icon_w - plate.rim.right,
        .h = toast_h - plate.rim.top - plate.rim.bottom,
        .edge = 0,
    };
    for (ui_text.languages) |lang| for (lang.item_texts.values) |named| {
        const line = std.fmt.comptimePrint(lang.bag.toast, .{ 255, named.name });
        text_space.require_at(0, toast_text_dy - plate.rim.top, line, .{ .bold = .gild }, "toast");
    };
    // a hint's plate grows to its words: key and words stay inside the narrowest view
    for (ui_text.languages) |lang| for (std.enums.values(hint.Id)) |hint_id| {
        const words = lang.hints.get(hint_id);
        ui_text.layout.check(words);
        const key_w: u32 = if (hint_keys.get(hint_id)) |action| key_w: {
            const entry = controls_menu.entry(lang, action);
            const keys_w = keycap.caps_px(entry, .world, false);
            break :key_w @max(keys_w, keycap.caps_px(entry, .world, true)) + 4;
        } else 0;
        const hint_w: u32 = toast_pad + key_w + ui_text.layout.line_px(words) + plate.inset;
        if (hint_w > toast_room) @compileError("a hint wider than the narrowest view: " ++ words);
    };
}

// the bag covers the toast's place under the hearts, so with the bag out the toast sits in
// the view's lower left corner, under the bag's lowest edge
pub fn toast(
    out: []layout.Sprite,
    ui: *const motion.State,
    tick: u32,
    view_h: f32,
) usize {
    const hud = &ui.hud;
    if (hud.toast_t >= motion.toast_ticks) return 0;
    const id = hud.toast_item;
    var buf: [32]u8 = undefined;
    const name = ui_text.lang.item_texts.getPtrConst(id).name;
    const line = std.fmt.bufPrint(
        &buf,
        ui_text.lang.bag.toast,
        .{ hud.toast_n, name },
    ) catch return 0;
    const icon_w = toast_pad + layout.tile_px + toast_icon_gap;
    const width = plate.even(@max(
        toast_min_w,
        icon_w + ui_text.layout.line_px(line) + plate.inset,
    ));
    const out_px = hud.toast_out_px(width + hud_margin) orelse return 0;
    const x = @as(f32, hud_margin) - @as(f32, @floatFromInt(out_px));
    const y = if (ui.bag.shown()) view_h - toast_low - toast_h else toast_y;
    var n = plate.draw(out, x, y, .{ .w = width, .h = toast_h }, false);
    out[n] = cell.hud(
        x + toast_pad,
        y + toast_icon_dy,
        item_catalog.table.getPtrConst(id).icon,
    );
    n += 1;
    const setting: lettering.Ink = .{ .bold = .gild, .tick = tick };
    n += lettering.text_at(out[n..], line, x + icon_w, y + toast_text_dy, setting);
    return n;
}

test "the weapon sign: the class in hand by the bars, a swap flips it in 6 ticks" {
    const t = std.testing;
    var game = Game.init();
    game.step(.empty);
    var buf: [128]layout.Sprite = undefined;
    const hearts = game.skilltree.max_health / hp.heart;
    const at: f32 = @floatFromInt(sign_x_for(hearts, game.skilltree.vessel));
    const drawn_sign = struct {
        fn of(list: []const layout.Sprite, x: f32) u32 {
            for (list) |sprite| if (sprite.x == x and sprite.y == row_y) return sprite.cell;
            return cell.empty;
        }
    }.of;
    const first = buf[0..sprites(&buf, &game, false, camera.view_h)];
    const sword = art_hud.weapon_sign.hedgecutter;
    const moon = art_hud.weapon_sign.moon;
    try t.expectEqual(sword[0], drawn_sign(first, at));
    var swap: input_control.Actions = .empty;
    swap.insert(.swap);
    game.step(swap);
    try t.expectEqual(combat.Weapon.moon, game.player.weapon);
    const want = [_]u32{ sword[1], sword[1], sword[2], moon[2], moon[1], moon[1], moon[0] };
    for (want) |sheet_cell| {
        try t.expectEqual(
            sheet_cell,
            drawn_sign(buf[0..sprites(&buf, &game, false, camera.view_h)], at),
        );
        game.step(.empty);
    }
}

test "sign_cell: Kittygun shows the cat its level carries, a class drawn once keeps it" {
    const t = std.testing;
    var skilltree: Skilltree = .{};
    const form_class = std.enums.values(combat.Weapon)[class.in_hand];
    const cats: [3][3]u32 = art_hud.weapon_sign.kittygun;
    for (0..3) |gain| {
        const level: u2 = @intCast(gain + 1);
        skilltree.set_blade_level(.kittygun, level);
        skilltree.set_blade_level(.hedgecutter, level);
        const cat = cats[gain][2];
        try t.expectEqual(cat, sign_cell(.kittygun, &skilltree, .edge).?);
        const sword = art_hud.weapon_sign.hedgecutter[1];
        try t.expectEqual(sword, sign_cell(.hedgecutter, &skilltree, .half).?);
    }
    try t.expectEqual(null, sign_cell(form_class, &skilltree, .full));
}

test "a bar per px: whole pieces, then the last one cut" {
    const t = std.testing;
    const stamina = art_hud.stamina;
    const vessel = Skilltree.start_vessel;
    const pieces = bar_pieces(vessel);
    const total = health.bar_fill_total(vessel);
    var buf: [bar_pieces(Skilltree.vessel_cap)]layout.Sprite = undefined;
    try t.expectEqual(@as(usize, 0), bar_px(&buf, pieces, 0, 0, 0, stamina.fill, stamina.fill_cut));
    const first = stamina.fill_px[0] + 1;
    const drawn = bar_px(&buf, pieces, 0, 0, first, stamina.fill, stamina.fill_cut);
    try t.expectEqual(@as(usize, 2), drawn);
    try t.expectEqual(stamina.fill[0], buf[0].cell);
    try t.expectEqual(stamina.fill_cut[1][0], buf[1].cell);
    try t.expectEqual(@as(f32, @floatFromInt(stamina.width[0])), buf[1].x);
    try t.expectEqual(pieces, bar_px(&buf, pieces, 0, 0, total, stamina.fill, stamina.fill_cut));
    try t.expectEqual(stamina.fill[2], buf[pieces - 1].cell);
    try t.expectEqual(total, health.bar_fill(health.in_parts(vessel), vessel));
}

test "stamina px: every vessel, whole bar at full, monotone, never past the bar" {
    const t = std.testing;
    var vessel: u16 = Skilltree.start_vessel;
    while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
        const total = health.bar_fill_total(vessel);
        const full = health.in_parts(vessel);
        try t.expectEqual(total, health.bar_fill(full, vessel));
        try t.expectEqual(@as(u8, 0), health.bar_fill(0, vessel));
        try t.expectEqual(total, health.bar_fill(full + health.in_parts(50), vessel));
        var last: u8 = 0;
        for (0..full + 1) |stamina| {
            const px = health.bar_fill(@intCast(stamina), vessel);
            try t.expect(px >= last and px <= total);
            last = px;
        }
    }
}

test "the hud at every max: hearts, bar pieces, trail, red box and flash at each length" {
    const t = std.testing;
    var buf: [256]layout.Sprite = undefined;
    var health_max: u16 = Skilltree.start_health;
    while (health_max <= Skilltree.heart_cap) : (health_max += hp.heart) {
        var vessel: u16 = Skilltree.start_vessel;
        while (vessel <= Skilltree.vessel_cap) : (vessel += Skilltree.vessel_step) {
            var game = Game.init_plain();
            game.skilltree.max_health = health_max;
            game.skilltree.vessel = vessel;
            game.vitals.health = health_max;
            game.vitals.stamina = health.in_parts(vessel);
            game.step(.empty);
            const pieces = bar_pieces(vessel);

            const full = buf[0..sprites(&buf, &game, false, camera.view_h)];
            var hearts_seen: usize = 0;
            var fills: usize = 0;
            for (full) |sprite| {
                if (sprite.cell == art_hud.heart_full) hearts_seen += 1;
                for (art_hud.stamina.fill) |sheet_cell| fills += @intFromBool(
                    sprite.cell == sheet_cell,
                );
            }
            try t.expectEqual(@as(usize, health_max / hp.heart), hearts_seen);
            try t.expect(fills >= pieces);

            game.hurt_player(hp.half_heart, .{ 0, 0 });
            game.vitals.stamina = health.in_parts(vessel) / 2;
            game.step(.empty);
            game.ui.hud.red = 3;
            const part = buf[0..sprites(&buf, &game, false, camera.view_h)];
            var edge: f32 = 0;
            var box_cells: usize = 0;
            var trail_cells: usize = 0;
            for (part) |sprite| {
                edge = @max(edge, sprite.x);
                for (art_hud.stamina.red_box) |sheet_cell| box_cells += @intFromBool(
                    sprite.cell == sheet_cell,
                );
                for (art_hud.stamina.trail) |sheet_cell| trail_cells += @intFromBool(
                    sprite.cell == sheet_cell,
                );
            }
            try t.expectEqual(pieces, box_cells);
            try t.expect(trail_cells > 0);
            try t.expect(edge < camera.min_view_w);
        }
    }
}

test "the weapon sign: the human's right hand, a set's, the cyborg's arm, else none" {
    for (std.enums.values(fight_form.Id)) |id| {
        var game = Game.init_plain();
        game.player.form = id;
        game.player.arms.levels = .initFill(0);
        const always = id == .human or id == .vampire or id == .pirate;
        try std.testing.expectEqual(always, shows_sign(&game.player));
        game.player.arms.levels = .initFill(1);
        try std.testing.expectEqual(always or id == .cyborg, shows_sign(&game.player));
    }
}

test "a set swapped to: its sign and for a while its name, inside the view at every heart count" {
    const t = std.testing;
    var buf: [512]layout.Sprite = undefined;
    for (std.enums.values(weapon_set.Id)) |set| {
        var game = Game.init();
        game.player.form = .vampire;
        game.player.sets.set = set;
        game.step(.empty);
        game.ui.hud.flip_t = 0;
        const named = sprites(&buf, &game, false, camera.view_h);
        for (buf[0..named]) |sprite| try t.expect(sprite.x + layout.tile_px <= camera.min_view_w);
        game.ui.hud.flip_t = set_name_ticks;
        const plain = sprites(&buf, &game, false, camera.view_h);
        try t.expectEqual(named, plain + ui_text.lang.sets.get(set).len);
        const sign = sign_cell(game.player.fighter(), &game.skilltree, .full).?;
        var shown = false;
        for (buf[0..plain]) |sprite| shown = shown or sprite.cell == sign;
        try t.expect(shown);
    }
}

test "the cyborg's sign: the arm in hand, each its own" {
    const t = std.testing;
    var buf: [512]layout.Sprite = undefined;
    var game = Game.init();
    game.player.form = .cyborg;
    game.skilltree.arms_undrawn = true;
    for (std.enums.values(arm_band.Arm)) |arm| {
        game.skilltree.set_blade_level(fight_form_cyborg.weapon(arm), 1);
    }
    var seen: [std.enums.values(arm_band.Arm).len]u32 = undefined;
    for (std.enums.values(arm_band.Arm), 0..) |arm, i| {
        game.player.arms.held = arm;
        const sign = sign_cell(game.player.fighter(), &game.skilltree, .full).?;
        try t.expectEqual(null, std.mem.findScalar(u32, seen[0..i], sign));
        seen[i] = sign;
        game.step(.empty);
        game.ui.hud.flip_t = set_name_ticks;
        const drawn = buf[0..sprites(&buf, &game, false, camera.view_h)];
        try t.expect(for (drawn) |sprite| {
            if (sprite.cell == sign) break true;
        } else false);
    }
}

test "the card minis: three worn stay right of the hearts and hands at every heart count" {
    const t = std.testing;
    var buf: [256]layout.Sprite = undefined;
    var health_max: u16 = Skilltree.start_health;
    while (health_max <= Skilltree.heart_cap) : (health_max += hp.heart) {
        var game = Game.init_plain();
        game.skilltree.max_health = health_max;
        game.vitals.health = health_max;
        for (&game.cards.worn, 0..) |*slot, index| slot.* = std.enums.values(game_card.Id)[index];
        const hearts = health_max / hp.heart;
        const all = buf[0..sprites(&buf, &game, false, camera.view_h)];
        var last_heart: f32 = 0;
        for (all) |sprite| if (sprite.cell == art_hud.heart_full) {
            last_heart = @max(last_heart, sprite.x + heart_w);
        };
        const sign_end = sign_x_for(hearts, game.skilltree.vessel) + layout.tile_px;
        const left_x: f32 = @floatFromInt(minis_x_for(hearts, game.skilltree.vessel));
        const n = minis(&buf, &game.cards, game.card_context(), left_x);
        try t.expectEqual(@as(usize, Binder.slots), n);
        for (buf[0..n]) |sprite| {
            try t.expect(sprite.x >= last_heart and sprite.x >= @as(f32, @floatFromInt(sign_end)));
        }
    }
}
