//! the talk box: a speaker's page typed out on its plate, the arrow when it waits
const Game = @import("../../Game.zig");
const motion = @import("../../ui/motion.zig");
const lettering = @import("lettering.zig");
const plate = @import("plate.zig");
const hud = @import("hud.zig");
const windows = @import("windows.zig");
const art_hud = @import("../../art/hud.zig");
const engine = @import("engine");
const arrow_blink_ticks = 20;
const talk_text_dy = windows.talk_text_dy;
const talk_edge = windows.talk_edge;
const arrow_dx = 6;
const talk_size = windows.talk_size;
const inset = windows.inset;

pub fn talk_box(out: []engine.frame.Sprite, game: *const Game, view: [2]f32) usize {
    const w = &game.ui.talk;
    const size = talk_size;
    const mid = view[1] - talk_edge - @as(f32, @floatFromInt(size.h / 2));
    const at = plate.window(out, w.*, size, view, mid);
    var n = at.n;
    const talk = game.talk orelse return n;
    if (!w.ready()) return n;
    n += plate.tab(out[n..], at.x, at.y, talk.speech.who, talk.speech.voice == .person);
    const text_x = at.x + inset;
    const text_y = at.y + talk_text_dy;
    if (talk.turning()) |turn_tick| {
        const old = talk.speech.pages[talk.page - 1];
        const scroll: u8 = if (turn_tick < motion.dip_ticks)
            0
        else
            (turn_tick - motion.dip_ticks + 1) * motion.scroll_px;
        const style: lettering.Ink = .{ .tick = game.tick, .scroll = scroll };
        n += lettering.text_at(out[n..], old, text_x, text_y, style);
        n += arrow(out[n..], at, size.w, @intFromBool(turn_tick < motion.dip_ticks));
        return n;
    }

    const page = talk.speech.pages[talk.page];
    const typing: lettering.Typing = .{
        .ticks = talk.ticks,
        .voice = talk.speech.voice,
        .pace = talk.speech.pace(),
    };

    const style: lettering.Ink = .{ .tick = game.tick, .typing = typing };
    n += lettering.text_at(out[n..], page, text_x, text_y, style);

    if (talk.done() and !talk.last_page() and game.tick / arrow_blink_ticks % 2 == 0) {
        n += arrow(out[n..], at, size.w, 0);
    }

    return n;
}

pub fn arrow(out: []engine.frame.Sprite, at: plate.Placed, width: u32, dip: u1) usize {
    const x = at.x + @as(f32, @floatFromInt(width)) - inset - arrow_dx;
    const y = at.y + @as(f32, talk_size.h) - inset + @as(f32, @floatFromInt(dip));
    out[0] = engine.cell.hud(x, y, art_hud.next_arrow);
    return 1;
}
