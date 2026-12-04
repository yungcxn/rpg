// ui motion state, stepped once a tick at 60 a second, fixed size, deterministic: windows
// opening (a line, then the plate unrolls, a rim glint) and closing, the bag cursor gliding
// between slots, the stamina bar's lag trail and empty flash, hearts flashing into chips, the
// pickup toast, the weapon sign flipping on a swap. what is shown comes from the game; this
// only remembers how it changed.
const std = @import("std");
const items = @import("items.zig");

pub const line_ticks = 4;
pub const unroll_ticks = 6;
pub const open_ticks = line_ticks + unroll_ticks;
pub const glint_ticks = 2;
pub const close_ticks = 6;
// a page turn: the arrow dips, then the old rows scroll out
pub const dip_ticks = 2;
pub const scroll_ticks = 6;
pub const turn_ticks = dip_ticks + scroll_ticks;
pub const scroll_px = 2;
// a tick count that has run out (the counters saturate), and a value not seen yet
const long_ago: u8 = 255;
const unseen: u8 = 255;
// the smallest plate: a width of the opening line, two bands tall
const min_plate_width = 16;
const min_plate_height = 12;
// the fold of a closing plate: the line holds this tick, the rest is the unroll back
const fold_tick = close_ticks - 2;

pub const Window = struct {
    open: bool = false,
    // ticks since it last opened or closed (saturates)
    t: u8 = long_ago,

    pub fn set(self: *Window, open: bool) void {
        if (self.open == open) return;
        self.open = open;
        self.t = 0;
    }

    pub fn step(self: *Window) void {
        self.t +|= 1;
    }

    // its content shows: open and unrolled
    pub fn ready(self: Window) bool {
        return self.open and self.t >= open_ticks;
    }

    pub fn glint(self: Window) bool {
        return self.open and self.t >= open_ticks and self.t < open_ticks + glint_ticks;
    }

    // how much of the plate shows: the line's width and the plate's height out of `of`,
    // both null when nothing shows
    pub fn shape(self: Window, of: Size) ?Size {
        const ticks: u32 = self.t;
        const line: Size = .{ .w = of.w, .h = 0 };

        if (self.open) {
            if (ticks >= open_ticks) return of;
            if (ticks < line_ticks) {
                return .{ .w = even(of.w * (ticks + 1) / line_ticks), .h = 0 };
            }
            return .{ .w = of.w, .h = unrolled(of.h, ticks - line_ticks + 1, unroll_ticks) };
        }

        if (ticks >= close_ticks) return null;
        if (ticks < fold_tick) {
            return .{ .w = of.w, .h = unrolled(of.h, fold_tick - ticks, fold_tick + 1) };
        }
        if (ticks == fold_tick) return line;
        return .{ .w = even(of.w / 2), .h = 0 };
    }
};

// a plate size in px; h 0 is the opening line
pub const Size = struct { w: u32, h: u32 };

fn even(width: u32) u32 {
    return @max(min_plate_width, width & ~@as(u32, 1));
}

// the height after `step` of `steps` unroll steps, eased out, even, at least a plate's two bands
fn unrolled(full: u32, step: u32, steps: u32) u32 {
    const rest = steps - @min(step, steps);
    const left = full * rest * rest / (steps * steps);
    return @max(min_plate_height, (full - left) & ~@as(u32, 1));
}

// the bag: 4 slots a row, the key items' row, then two rows of stacks
pub const bag_pitch = [2]i16{ 22, 22 };
pub const bag_cols = 4;
pub const bag_rows = 3;
pub const bag_slots = bag_cols * bag_rows;
pub const glide_ticks = 5;
pub const hop_ticks = 2;
pub const breathe_ticks = 20;

pub const Cursor = struct {
    slot: u8 = 0,
    // drawn offset from the slot in px, halved each tick toward 0
    dx: i16 = 0,
    dy: i16 = 0,
    // ticks since the last use (the used icon hops)
    used: u8 = long_ago,

    pub fn move(self: *Cursor, dir: [2]i8, pitch: [2]i16) void {
        const col: i16 = self.slot % bag_cols;
        const row: i16 = self.slot / bag_cols;
        const next_col = std.math.clamp(col + dir[0], 0, bag_cols - 1);
        const next_row = std.math.clamp(row + dir[1], 0, bag_rows - 1);

        self.dx += (col - next_col) * pitch[0];
        self.dy += (row - next_row) * pitch[1];
        self.slot = @intCast(next_row * bag_cols + next_col);
    }

    pub fn step(self: *Cursor) void {
        self.dx = @divTrunc(self.dx, 2);
        self.dy = @divTrunc(self.dy, 2);
        self.used +|= 1;
    }
};

// the stamina bar per px: the trail holds where a spend began, then drains
pub const trail_hold = 16;
pub const trail_max_hold = 30;
pub const trail_drain = 2;
pub const empty_flash = 8;
pub const shake_ticks = 5;
// a heart that lost a half: flash, then the chips fly
pub const heart_flash = 3;
pub const heart_chips = 13;
// the pickup toast slides in, holds, slides out
pub const toast_in = 6;
pub const toast_hold = 90;
pub const toast_out = 6;
pub const toast_ticks = toast_in + toast_hold + toast_out;
// a weapon swap flips the sign: the old one turns half and edge on, the new one comes back
pub const flip_ticks = 6;
pub const Pose = enum(u2) { full, half, edge };

pub const Hud = struct {
    counts: std.enums.EnumArray(items.Item, u8) = .initFill(0),
    // the stamina fill's px last tick, the trail's end px, ticks it held, ticks it may hold
    fill: u8 = unseen,
    trail: u8 = 0,
    held: u8 = 0,
    hold: u8 = 0,
    // ticks left of the red empty flash
    red: u8 = 0,
    // health last tick, the heart that lost a half (index) and ticks since
    health: u8 = unseen,
    heart: u8 = 0,
    heart_t: u8 = long_ago,
    // the last pickup: item (as its number), how many, ticks since
    toast_item: u8 = 0,
    toast_n: u8 = 0,
    toast_t: u8 = long_ago,
    // the weapon class shown (as its number), the one before a swap, ticks since the swap
    weapon: u8 = unseen,
    old_weapon: u8 = 0,
    flip_t: u8 = long_ago,

    pub fn stamina(self: *Hud, px: u8, denied: bool) void {
        const was = if (self.fill == unseen) px else self.fill;
        self.fill = px;
        if (denied or (px == 0 and was > 0)) self.red = empty_flash else self.red -|= 1;

        if (px >= self.trail) {
            self.trail = px;
            self.held = 0;
            self.hold = 0;
            return;
        }
        if (px < was) {
            // a new spend: a fresh trail holds, one already up holds on, both capped
            self.hold = if (was == self.trail)
                trail_hold
            else
                @min(trail_max_hold, self.held + trail_hold);
        }
        if (self.held < self.hold) {
            self.held += 1;
            return;
        }
        self.trail -= @min(trail_drain, self.trail - px);
    }

    pub fn hearts(self: *Hud, health: u8) void {
        self.heart_t +|= 1;
        if (self.health != unseen and health < self.health) {
            self.heart = health / 2;
            self.heart_t = 0;
        }
        self.health = health;
    }

    pub fn stock(self: *Hud, item: items.Item, n: u8) void {
        const was = self.counts.get(item);
        if (n > was) self.got(@backingInt(item), n - was);
        self.counts.set(item, n);
    }

    pub fn got(self: *Hud, item: u8, count: u8) void {
        if (self.toast_t < toast_ticks and self.toast_item == item) {
            self.toast_n +|= count;
            self.toast_t = @min(self.toast_t, toast_in);
        } else {
            self.toast_item = item;
            self.toast_n = count;
            self.toast_t = 0;
        }
    }

    pub fn step_toast(self: *Hud) void {
        self.toast_t +|= 1;
    }

    pub fn wield(self: *Hud, class: u8) void {
        self.flip_t +|= 1;
        if (self.weapon != unseen and class != self.weapon) {
            self.old_weapon = self.weapon;
            self.flip_t = 0;
        }
        self.weapon = class;
    }

    // the class the sign shows (`now` in hand) and how far it is turned
    pub fn sign(self: Hud, now: u8) struct { class: u8, pose: Pose } {
        const ticks = self.flip_t;
        if (ticks >= flip_ticks) return .{ .class = now, .pose = .full };

        const half = flip_ticks / 2;
        const pose: Pose = if (ticks == half - 1 or ticks == half) .edge else .half;
        return .{ .class = if (ticks < half) self.old_weapon else self.weapon, .pose = pose };
    }

    // px the toast is pushed out of the view to the left, null when gone
    pub fn toast_out_px(self: Hud, width: u32) ?u32 {
        const ticks = self.toast_t;
        if (ticks >= toast_ticks) return null;
        if (ticks < toast_in) return width * (toast_in - ticks) / toast_in;
        if (ticks < toast_in + toast_hold) return 0;
        return width * (ticks - toast_in - toast_hold + 1) / toast_out;
    }

    // px the bar is pushed sideways while it flashes red
    pub fn shake(self: Hud) i8 {
        if (self.red <= empty_flash - shake_ticks) return 0;
        return if (self.red % 2 == 0) 1 else -1;
    }
};

pub const State = struct {
    talk: Window = .{},
    bag: Window = .{},
    menu: Window = .{},
    cursor: Cursor = .{},
    hud: Hud = .{},

    pub fn step(self: *State) void {
        self.talk.step();
        self.bag.step();
        self.menu.step();
        self.cursor.step();
        self.hud.step_toast();
    }
};

test "a window: a line widens 4 ticks, the plate unrolls 6, glints 2, closes in 6" {
    const t = std.testing;
    var w: Window = .{};
    const full: Size = .{ .w = 208, .h = 48 };
    try t.expectEqual(@as(?Size, null), w.shape(full));
    w.set(true);
    var last_w: u32 = 0;
    for (0..line_ticks) |_| {
        const s = w.shape(full).?;
        try t.expect(s.h == 0 and s.w > last_w and s.w % 2 == 0);
        last_w = s.w;
        w.step();
    }
    try t.expectEqual(full.w, last_w);
    var last_h: u32 = 0;
    for (0..unroll_ticks) |_| {
        try t.expect(!w.ready());
        const s = w.shape(full).?;
        try t.expect(s.h > last_h and s.h % 2 == 0 and s.h >= 12);
        last_h = s.h;
        w.step();
    }
    try t.expectEqual(full.h, last_h);
    try t.expect(w.ready() and w.glint());
    w.step();
    w.step();
    try t.expect(w.ready() and !w.glint());
    try t.expectEqual(full, w.shape(full).?);
    w.set(false);
    try t.expect(!w.ready());
    last_h = full.h + 1;
    for (0..close_ticks) |_| {
        const s = w.shape(full).?;
        try t.expect(s.h < last_h or s.h == 0);
        last_h = s.h;
        w.step();
    }
    try t.expectEqual(@as(?Size, null), w.shape(full));
}

test "the bag cursor: clamps to the grid, glides home in 5 ticks" {
    const t = std.testing;
    var c: Cursor = .{};
    c.move(.{ -1, -1 }, .{ 22, 22 });
    try t.expectEqual(@as(u8, 0), c.slot);
    c.move(.{ 1, 0 }, .{ 22, 22 });
    try t.expectEqual(@as(u8, 1), c.slot);
    try t.expectEqual(@as(i16, -22), c.dx);
    var n: usize = 0;
    while (c.dx != 0) : (n += 1) c.step();
    try t.expectEqual(@as(usize, glide_ticks), n);
    c.move(.{ 0, 1 }, .{ 22, 22 });
    c.move(.{ 9, 9 }, .{ 22, 22 });
    try t.expectEqual(@as(u8, bag_slots - 1), c.slot);
}

test "the lag trail holds 16, drains 2 a tick, holds at most 30 over spends" {
    const t = std.testing;
    var h: Hud = .{};
    h.stamina(32, false);
    h.stamina(20, false);
    try t.expectEqual(@as(u8, 32), h.trail);
    for (0..trail_hold - 1) |_| h.stamina(20, false);
    try t.expectEqual(@as(u8, 32), h.trail);
    h.stamina(20, false);
    try t.expectEqual(@as(u8, 30), h.trail);
    for (0..5) |_| h.stamina(20, false);
    try t.expectEqual(@as(u8, 20), h.trail);
    // spends one after another: the trail stays up at most 30 ticks
    h.stamina(32, false);
    var ticks: usize = 0;
    var px: u8 = 32;
    while (h.trail == 32) : (ticks += 1) {
        px -|= 1;
        h.stamina(px, false);
    }
    try t.expectEqual(@as(usize, trail_max_hold + 1), ticks);
    // regained stamina eats the trail at once
    h.stamina(32, false);
    try t.expectEqual(@as(u8, 32), h.trail);
}

test "an empty bar flashes red 8 ticks and shakes in the first 5" {
    const t = std.testing;
    var h: Hud = .{};
    h.stamina(3, false);
    h.stamina(0, false);
    try t.expectEqual(@as(u8, empty_flash), h.red);
    try t.expect(h.shake() != 0);
    for (0..shake_ticks) |_| h.stamina(0, false);
    try t.expectEqual(@as(i8, 0), h.shake());
    try t.expect(h.red > 0);
    for (0..empty_flash) |_| h.stamina(0, false);
    try t.expectEqual(@as(u8, 0), h.red);
    h.stamina(0, true);
    try t.expectEqual(@as(u8, empty_flash), h.red);
}

test "hearts: a lost half marks its heart; the toast slides in, holds, slides out" {
    const t = std.testing;
    var h: Hud = .{};
    h.hearts(6);
    try t.expectEqual(@as(u8, 255), h.heart_t);
    h.hearts(5);
    try t.expectEqual(@as(u8, 2), h.heart);
    try t.expectEqual(@as(u8, 0), h.heart_t);
    h.hearts(3);
    try t.expectEqual(@as(u8, 1), h.heart);
    h.got(1, 1);
    try t.expectEqual(@as(?u32, 40), h.toast_out_px(40));
    for (0..toast_in) |_| h.step_toast();
    try t.expectEqual(@as(?u32, 0), h.toast_out_px(40));
    h.got(1, 2);
    try t.expectEqual(@as(u8, 3), h.toast_n);
    for (0..toast_ticks) |_| h.step_toast();
    try t.expectEqual(@as(?u32, null), h.toast_out_px(40));
}

test "the weapon sign flips on a swap: old half 2, edges 2, new half 2, then whole" {
    const t = std.testing;
    var h: Hud = .{};
    try t.expectEqual(@as(u8, 2), h.sign(2).class);
    h.wield(0);
    try t.expectEqual(Pose.full, h.sign(0).pose);
    h.wield(0);
    try t.expectEqual(@as(u8, 0), h.sign(0).class);
    h.wield(1);
    const want = [flip_ticks + 1]struct { u8, Pose }{
        .{ 0, .half }, .{ 0, .half }, .{ 0, .edge }, .{ 1, .edge },
        .{ 1, .half }, .{ 1, .half }, .{ 1, .full },
    };
    for (want) |w| {
        try t.expectEqual(w[0], h.sign(1).class);
        try t.expectEqual(w[1], h.sign(1).pose);
        h.wield(1);
    }
}
