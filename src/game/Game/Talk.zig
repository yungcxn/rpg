//! the talk state: one speech, typed out page by page
// FIXME: pure dialogue state (it imports only ui/dialogue and ui, never Game): it belongs in
// ui/dialogue/ beside the speech it types out; Game keeps the field

const dialogue = @import("../ui/dialogue.zig");
const ui = @import("../ui/ui.zig");

const Talk = @This();

speech: *const dialogue.Speech,
page: u8 = 0,
ticks: u16 = 0,
wait: u8 = ui.open_ticks,

pub fn full_text(t: Talk) []const u8 {
    return t.speech.pages[t.page];
}

pub fn text(t: Talk) []const u8 {
    const all = t.full_text();
    return all[0..dialogue.shown(all, t.ticks, t.speech.pace())];
}

pub fn done(t: Talk) bool {
    return t.text().len == t.full_text().len;
}

pub fn last_page(t: Talk) bool {
    return t.page + 1 == t.speech.pages.len;
}

pub fn turning(t: Talk) ?u8 {
    if (t.page == 0 or t.wait == 0) return null;
    return ui.turn_ticks - t.wait;
}

pub fn step(t: *Talk) ?usize {
    if (t.wait > 0) {
        t.wait -= 1;
        return null;
    }
    const before = t.text().len;
    t.ticks +|= 1;
    return if (t.text().len > before) before else null;
}

pub fn press(t: *Talk) bool {
    if (!t.done()) {
        t.wait = 0;
        t.ticks = dialogue.type_ticks(t.full_text(), t.speech.pace());
        return true;
    }
    if (t.last_page()) return false;
    t.page += 1;
    t.ticks = 0;
    t.wait = ui.turn_ticks;
    return true;
}
