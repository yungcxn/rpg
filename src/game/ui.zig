// ui motion state, stepped once a tick at 60 a second, fixed size, deterministic: windows
// opening (a line, then the plate unrolls, a rim glint) and closing, the bag cursor gliding
// between slots, the stamina bar's lag trail and empty flash, hearts flashing into chips, the
// pickup toast, the weapon sign flipping on a swap. what is shown comes from the game; this
// only remembers how it changed.
const std = @import("std");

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

pub const Window = struct {
    open: bool = false,
    // ticks since it last opened or closed (saturates)
    t: u8 = 255,

    pub fn set(w: *Window, open: bool) void {
        if (w.open == open) return;
        w.open = open;
        w.t = 0;
    }

    pub fn step(w: *Window) void {
        w.t +|= 1;
    }

    // its content shows: open and unrolled
    pub fn ready(w: Window) bool {
        return w.open and w.t >= open_ticks;
    }

    pub fn glint(w: Window) bool {
        return w.open and w.t >= open_ticks and w.t < open_ticks + glint_ticks;
    }

    // how much of the plate shows: the line's width and the plate's height out of `of`,
    // both null when nothing shows
    pub fn shape(w: Window, of: Size) ?Size {
        const t: u32 = w.t;
        const line: Size = .{ .w = of.w, .h = 0 };
        if (w.open) {
            if (t >= open_ticks) return of;
            if (t < line_ticks) return .{ .w = even(of.w * (t + 1) / line_ticks), .h = 0 };
            return .{ .w = of.w, .h = unrolled(of.h, t - line_ticks + 1, unroll_ticks) };
        }
        if (t >= close_ticks) return null;
        const fold = close_ticks - 2;
        if (t < fold) return .{ .w = of.w, .h = unrolled(of.h, fold - t, fold + 1) };
        if (t == fold) return line;
        return .{ .w = even(of.w / 2), .h = 0 };
    }
};

// a plate size in px; h 0 is the opening line
pub const Size = struct { w: u32, h: u32 };

fn even(v: u32) u32 {
    return @max(16, v & ~@as(u32, 1));
}

// the height after `k` of `n` unroll steps, eased out, even, at least a plate's two bands
fn unrolled(full: u32, k: u32, n: u32) u32 {
    const rest = n - @min(k, n);
    const left = full * rest * rest / (n * n);
    return @max(12, (full - left) & ~@as(u32, 1));
}

// the bag: 4 slots a row, the key items' row, then two rows of stacks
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
    used: u8 = 255,

    pub fn move(c: *Cursor, dir: [2]i8, pitch: [2]i16) void {
        const col: i16 = c.slot % bag_cols;
        const row: i16 = c.slot / bag_cols;
        const nc = std.math.clamp(col + dir[0], 0, bag_cols - 1);
        const nr = std.math.clamp(row + dir[1], 0, bag_rows - 1);
        c.dx += (col - nc) * pitch[0];
        c.dy += (row - nr) * pitch[1];
        c.slot = @intCast(nr * bag_cols + nc);
    }

    pub fn step(c: *Cursor) void {
        c.dx = half(c.dx);
        c.dy = half(c.dy);
        c.used +|= 1;
    }

    fn half(v: i16) i16 {
        return @divTrunc(v, 2);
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
    // the stamina fill's px last tick, the trail's end px, ticks it held, ticks it may hold
    fill: u8 = 255,
    trail: u8 = 0,
    held: u8 = 0,
    hold: u8 = 0,
    // ticks left of the red empty flash
    red: u8 = 0,
    // health last tick, the heart that lost a half (index) and ticks since
    health: u8 = 255,
    heart: u8 = 0,
    heart_t: u8 = 255,
    // the last pickup: item (as its number), how many, ticks since
    toast_item: u8 = 0,
    toast_n: u8 = 0,
    toast_t: u8 = 255,
    // the weapon class shown (as its number), the one before a swap, ticks since the swap
    weapon: u8 = 255,
    old_weapon: u8 = 0,
    flip_t: u8 = 255,

    pub fn stamina(h: *Hud, px: u8, denied: bool) void {
        const was = if (h.fill == 255) px else h.fill;
        h.fill = px;
        if (denied or (px == 0 and was > 0)) h.red = empty_flash else h.red -|= 1;
        if (px >= h.trail) {
            h.trail = px;
            h.held = 0;
            h.hold = 0;
            return;
        }
        if (px < was) {
            // a new spend: a fresh trail holds, one already up holds on, both capped
            h.hold = if (was == h.trail) trail_hold else @min(trail_max_hold, h.held + trail_hold);
        }
        if (h.held < h.hold) {
            h.held += 1;
            return;
        }
        h.trail -= @min(trail_drain, h.trail - px);
    }

    pub fn hearts(h: *Hud, health: u8) void {
        h.heart_t +|= 1;
        if (h.health != 255 and health < h.health) {
            h.heart = (health) / 2;
            h.heart_t = 0;
        }
        h.health = health;
    }

    pub fn got(h: *Hud, item: u8, n: u8) void {
        if (h.toast_t < toast_ticks and h.toast_item == item) {
            h.toast_n +|= n;
            h.toast_t = @min(h.toast_t, toast_in);
        } else {
            h.toast_item = item;
            h.toast_n = n;
            h.toast_t = 0;
        }
    }

    pub fn step_toast(h: *Hud) void {
        h.toast_t +|= 1;
    }

    pub fn wield(h: *Hud, class: u8) void {
        h.flip_t +|= 1;
        if (h.weapon != 255 and class != h.weapon) {
            h.old_weapon = h.weapon;
            h.flip_t = 0;
        }
        h.weapon = class;
    }

    // the class the sign shows (`now` in hand) and how far it is turned
    pub fn sign(h: Hud, now: u8) struct { class: u8, pose: Pose } {
        const t = h.flip_t;
        if (t >= flip_ticks) return .{ .class = now, .pose = .full };
        const half = flip_ticks / 2;
        const pose: Pose = if (t == half - 1 or t == half) .edge else .half;
        return .{ .class = if (t < half) h.old_weapon else h.weapon, .pose = pose };
    }

    // px the toast is pushed out of the view to the left, null when gone
    pub fn toast_out_px(h: Hud, w: u32) ?u32 {
        const t = h.toast_t;
        if (t >= toast_ticks) return null;
        if (t < toast_in) return w * (toast_in - t) / toast_in;
        if (t < toast_in + toast_hold) return 0;
        return w * (t - toast_in - toast_hold + 1) / toast_out;
    }

    // px the bar is pushed sideways while it flashes red
    pub fn shake(h: Hud) i8 {
        if (h.red <= empty_flash - shake_ticks) return 0;
        return if (h.red % 2 == 0) 1 else -1;
    }
};

pub const State = struct {
    talk: Window = .{},
    bag: Window = .{},
    menu: Window = .{},
    cursor: Cursor = .{},
    hud: Hud = .{},

    pub fn step(s: *State) void {
        s.talk.step();
        s.bag.step();
        s.menu.step();
        s.cursor.step();
        s.hud.step_toast();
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
