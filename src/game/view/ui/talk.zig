//! the talk box: a speaker's page typed out on its plate, the arrow when it waits
const UiDialogueTalk = @import("../../ui/dialogue/Talk.zig");
const ui_dialogue = @import("../../ui/dialogue.zig");
const ui_motion = @import("../../ui/motion.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const window = @import("window.zig");
const art_hud = @import("../../art/hud.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const arrow_blink_ticks = 20;
const arrow_dx = 6;

pub fn talk_box(
    out: []engine_shader_layout.Sprite,
    talk_now: ?UiDialogueTalk,
    talk_window: *const ui_motion.Window,
    tick: u32,
    view: [2]f32,
) usize {
    const shown: ?Shown = if (talk_now) |talk|
        .{ .talk = talk, .speech = talk.speech() }
    else
        null;
    return box(out, talk_window, tick, view, shown);
}

/// a talk with its speech given apart, so a test can type out a speech the game has not
pub const Shown = struct { talk: UiDialogueTalk, speech: *const ui_dialogue.Speech };

pub fn box(
    out: []engine_shader_layout.Sprite,
    talk_window: *const ui_motion.Window,
    tick: u32,
    view: [2]f32,
    shown: ?Shown,
) usize {
    const size = window.talk_size;
    const mid = view[1] - window.talk_edge - @as(f32, @floatFromInt(size.h / 2));
    const at = plate.window(out, talk_window.*, size, view, mid);
    var n = at.n;
    const on = shown orelse return n;
    const talk = on.talk;
    const speech = on.speech;
    if (!talk_window.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, speech.who, speech.voice == .person);
    const text_x = at.x + plate.inset;
    const text_y = at.y + window.talk_text_dy;
    if (talk.turning()) |turn_tick| {
        const old = speech.pages[talk.page - 1];
        const scroll: u8 = if (turn_tick < ui_motion.dip_ticks)
            0
        else
            (turn_tick - ui_motion.dip_ticks + 1) * ui_motion.scroll_px;
        const style: lettering.Ink = .{ .tick = tick, .scroll = scroll };
        n += lettering.text_at(out[n..], old, text_x, text_y, style);
        n += arrow(out[n..], at, size.w, @intFromBool(turn_tick < ui_motion.dip_ticks));
        return n;
    }

    const page = speech.pages[talk.page];
    const typing: lettering.Typing = .{
        .ticks = talk.ticks,
        .voice = speech.voice,
        .pace = speech.pace(),
    };

    const style: lettering.Ink = .{ .tick = tick, .typing = typing };
    n += lettering.text_at(out[n..], page, text_x, text_y, style);

    const arrow_lit = tick / arrow_blink_ticks % 2 == 0;
    const waits_on_next = !talk.last_page(speech) and talk.done(speech);
    if (waits_on_next and arrow_lit) n += arrow(out[n..], at, size.w, 0);

    return n;
}

pub fn arrow(out: []engine_shader_layout.Sprite, at: plate.Placed, width: u32, dip: u1) usize {
    const x = at.x + @as(f32, @floatFromInt(width)) - plate.inset - arrow_dx;
    const y = at.y + @as(f32, window.talk_size.h) - plate.inset + @as(f32, @floatFromInt(dip));
    out[0] = engine_sheet_cell.hud(x, y, art_hud.next_arrow);
    return 1;
}
