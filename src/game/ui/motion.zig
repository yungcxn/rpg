//! ui motion state stepped once a tick: windows opening, cursors gliding, bars lagging

const std = @import("std");
const items = @import("../items.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_hp = @import("../fight/hp.zig");

pub const line_ticks = 4;
pub const unroll_ticks = 6;
pub const open_ticks = line_ticks + unroll_ticks;
pub const glint_ticks = 2;
pub const close_ticks = 6;
pub const dip_ticks = 2;
pub const scroll_ticks = 6;
pub const turn_ticks = dip_ticks + scroll_ticks;
pub const scroll_px = 2;
const long_ago: u8 = 255;
const unseen: u8 = 255;
const health_unseen = std.math.maxInt(u16);
const min_plate_width = 16;
const min_plate_height = 12;
const fold_tick = close_ticks - 2;

pub const Window = struct {
    open: bool = false,
    t: u8 = long_ago,

    pub fn set(self: *Window, open: bool) void {
        if (self.open == open) return;
        self.open = open;
        self.t = 0;
    }

    pub fn step(self: *Window) void {
        self.t +|= 1;
    }

    pub fn ready(self: Window) bool {
        return self.open and self.t >= open_ticks;
    }

    // open, opening or still closing: the window or its fold is on screen
    pub fn shown(self: Window) bool {
        return self.open or self.t < close_ticks;
    }

    pub fn glint(self: Window) bool {
        const glinting = self.t >= open_ticks and self.t < open_ticks + glint_ticks;
        return self.open and glinting;
    }

    pub fn shape(self: Window, full: Size) ?Size {
        const ticks: u32 = self.t;
        const line: Size = .{ .w = full.w, .h = 0 };

        if (self.open) {
            if (ticks >= open_ticks) return full;
            if (ticks < line_ticks) {
                return .{ .w = even(full.w * (ticks + 1) / line_ticks), .h = 0 };
            }
            return .{ .w = full.w, .h = unrolled(full.h, ticks - line_ticks + 1, unroll_ticks) };
        }

        if (ticks >= close_ticks) return null;
        if (ticks < fold_tick) {
            return .{ .w = full.w, .h = unrolled(full.h, fold_tick - ticks, fold_tick + 1) };
        }
        if (ticks == fold_tick) return line;
        return .{ .w = even(full.w / 2), .h = 0 };
    }
};

pub const Size = struct { w: u32, h: u32 };

fn even(width: u32) u32 {
    return @max(min_plate_width, width & ~@as(u32, 1));
}

fn unrolled(full: u32, step: u32, steps: u32) u32 {
    const rest = steps - @min(step, steps);
    const left = full * rest * rest / (steps * steps);
    return @max(min_plate_height, (full - left) & ~@as(u32, 1));
}

pub const glide_ticks = 5;
pub const hop_ticks = 2;
pub const breathe_ticks = 20;

// the bag cursor's motion: the place is the bag's (Bag.at), this only glides and hops
pub const Cursor = struct {
    dx: i16 = 0,
    dy: i16 = 0,
    used: u8 = long_ago,
    landed: u8 = long_ago,

    // the place moved by `by` px: the cursor glides there from where it was drawn
    pub fn glide(self: *Cursor, by: [2]i16) void {
        self.dx -= by[0];
        self.dy -= by[1];
        self.landed = 0;
    }

    pub fn step(self: *Cursor) void {
        self.dx = @divTrunc(self.dx, 2);
        self.dy = @divTrunc(self.dy, 2);
        self.used +|= 1;
        self.landed +|= 1;
    }

    // a class sign under the cursor turns once as the cursor lands on it or uses it
    pub fn sign_pose(self: Cursor) Pose {
        return flip_pose(@min(self.used, self.landed));
    }
};

pub const trail_hold = 16;
pub const trail_max_hold = 30;
pub const trail_drain = 2;
pub const empty_flash = 8;
pub const shake_ticks = 5;
pub const heart_flash = 3;
pub const heart_chips = 13;
pub const toast_in = 6;
pub const toast_hold = 90;
pub const toast_out = 6;
pub const toast_ticks = toast_in + toast_hold + toast_out;
pub const flip_ticks = 6;
pub const Pose = enum(u2) { full, half, edge };

/// a sign's one turn, `ticks` since it began: half, edge on, half, then whole
pub fn flip_pose(ticks: u8) Pose {
    if (ticks >= flip_ticks) return .full;
    const half = flip_ticks / 2;
    return if (ticks == half - 1 or ticks == half) .edge else .half;
}

pub const Hud = struct {
    counts: std.enums.EnumArray(items.Id, u8) = .initFill(0),
    fill: u8 = unseen,
    trail: u8 = 0,
    bar_max: u16 = 0,
    held: u8 = 0,
    hold: u8 = 0,
    red: u8 = 0,
    mana_red: u8 = 0,
    health: u16 = health_unseen,
    heart: u8 = 0,
    heart_t: u8 = long_ago,
    toast_item: items.Id = .lantern,
    toast_n: u8 = 0,
    toast_t: u8 = long_ago,
    weapon: ?fight_combat.Weapon = null,
    old_weapon: fight_combat.Weapon = .hedgecutter,
    flip_t: u8 = long_ago,

    pub fn stamina(self: *Hud, px: u8, max: u16, denied: bool) void {
        if (max != self.bar_max) {
            self.bar_max = max;
            self.fill = px;
            self.trail = 0;
        }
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

    pub fn hearts(self: *Hud, health: u16) void {
        self.heart_t +|= 1;
        if (self.health != health_unseen and health < self.health) {
            self.heart = @intCast(health / fight_hp.heart);
            self.heart_t = 0;
        }
        self.health = health;
    }

    pub fn stock(self: *Hud, item: items.Id, count: u8) void {
        const was = self.counts.get(item);
        if (count > was) self.got(item, count - was);
        self.counts.set(item, count);
    }

    pub fn got(self: *Hud, item: items.Id, count: u8) void {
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

    pub fn wield(self: *Hud, class: fight_combat.Weapon) void {
        self.flip_t +|= 1;
        if (self.weapon) |was| if (class != was) {
            self.old_weapon = was;
            self.flip_t = 0;
        };
        self.weapon = class;
    }

    pub fn sign(self: Hud, now: fight_combat.Weapon) struct {
        class: fight_combat.Weapon,
        pose: Pose,
    } {
        const ticks = self.flip_t;
        const wielded = self.weapon orelse return .{ .class = now, .pose = .full };
        if (ticks >= flip_ticks) return .{ .class = now, .pose = .full };

        const old = ticks < flip_ticks / 2;
        return .{ .class = if (old) self.old_weapon else wielded, .pose = flip_pose(ticks) };
    }

    pub fn toast_out_px(self: Hud, width: u32) ?u32 {
        const ticks = self.toast_t;
        if (ticks >= toast_ticks) return null;
        if (ticks < toast_in) return width * (toast_in - ticks) / toast_in;
        if (ticks < toast_in + toast_hold) return 0;
        return width * (ticks - toast_in - toast_hold + 1) / toast_out;
    }

    // a cast or charge refused for want of mana: the mana bar flashes as an empty stamina bar
    pub fn mana(self: *Hud, refused: bool) void {
        self.mana_red = if (refused) empty_flash else self.mana_red -| 1;
    }
};

/// a bar's sideways jolt, `red` ticks left of its flash
pub fn shake(red: u8) i8 {
    if (red <= empty_flash - shake_ticks) return 0;
    return if (red % 2 == 0) 1 else -1;
}

// the plain windows' motion (talk, bag, menu); the skill tree rises and the binder pulls cards by
// their own (ui/SkilltreeMenu.zig, ui/CardsMenu.zig)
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
    var window: Window = .{};
    const full: Size = .{ .w = 208, .h = 48 };
    try t.expectEqual(@as(?Size, null), window.shape(full));
    window.set(true);
    var last_w: u32 = 0;
    for (0..line_ticks) |_| {
        const shape = window.shape(full).?;
        try t.expect(shape.h == 0);
        try t.expect(shape.w > last_w);
        try t.expect(shape.w % 2 == 0);
        last_w = shape.w;
        window.step();
    }
    try t.expectEqual(full.w, last_w);
    var last_h: u32 = 0;
    for (0..unroll_ticks) |_| {
        try t.expect(!window.ready());
        const shape = window.shape(full).?;
        try t.expect(shape.h > last_h);
        try t.expect(shape.h % 2 == 0);
        try t.expect(shape.h >= 12);
        last_h = shape.h;
        window.step();
    }
    try t.expectEqual(full.h, last_h);
    try t.expect(window.ready() and window.glint());
    window.step();
    window.step();
    try t.expect(window.ready() and !window.glint());
    try t.expectEqual(full, window.shape(full).?);
    window.set(false);
    try t.expect(!window.ready());
    last_h = full.h + 1;
    for (0..close_ticks) |_| {
        const shape = window.shape(full).?;
        try t.expect(shape.h < last_h or shape.h == 0);
        last_h = shape.h;
        window.step();
    }
    try t.expectEqual(@as(?Size, null), window.shape(full));
}

test "a sign under the bag cursor turns once as it lands there, and again as it is used" {
    const t = std.testing;
    var cursor: Cursor = .{};
    try t.expectEqual(Pose.full, cursor.sign_pose());
    cursor.glide(.{ 22, 0 });
    const want = [flip_ticks + 1]Pose{ .half, .half, .edge, .edge, .half, .half, .full };
    for (want) |window| {
        try t.expectEqual(window, cursor.sign_pose());
        cursor.step();
    }
    cursor.used = 0;
    try t.expectEqual(Pose.half, cursor.sign_pose());
}

test "the bag cursor glides home in 5 ticks" {
    const t = std.testing;
    var cursor: Cursor = .{};
    cursor.glide(.{ 22, 0 });
    try t.expectEqual(@as(i16, -22), cursor.dx);
    var n: usize = 0;
    while (cursor.dx != 0) : (n += 1) cursor.step();
    try t.expectEqual(@as(usize, glide_ticks), n);
}

test "the lag trail holds 16, drains 2 a tick, holds at most 30 over spends" {
    const t = std.testing;
    var hud: Hud = .{};
    hud.stamina(32, 100, false);
    hud.stamina(20, 100, false);
    try t.expectEqual(@as(u8, 32), hud.trail);
    for (0..trail_hold - 1) |_| hud.stamina(20, 100, false);
    try t.expectEqual(@as(u8, 32), hud.trail);
    hud.stamina(20, 100, false);
    try t.expectEqual(@as(u8, 30), hud.trail);
    for (0..5) |_| hud.stamina(20, 100, false);
    try t.expectEqual(@as(u8, 20), hud.trail);
    hud.stamina(32, 100, false);
    var ticks: usize = 0;
    var px: u8 = 32;
    while (hud.trail == 32) : (ticks += 1) {
        px -|= 1;
        hud.stamina(px, 100, false);
    }
    try t.expectEqual(@as(usize, trail_max_hold + 1), ticks);
    hud.stamina(32, 100, false);
    try t.expectEqual(@as(u8, 32), hud.trail);
}

test "a new bar max restarts the trail at the fill: a bought vessel is no spend" {
    const t = std.testing;
    var hud: Hud = .{};
    hud.stamina(50, 100, false);
    hud.stamina(40, 100, false);
    try t.expectEqual(@as(u8, 50), hud.trail);
    hud.stamina(36, 120, false);
    try t.expectEqual(@as(u8, 36), hud.trail);
    try t.expectEqual(@as(u8, 0), hud.red);
    hud.stamina(1, 100, false);
    hud.stamina(0, 140, false);
    try t.expectEqual(@as(u8, 0), hud.red);
    try t.expectEqual(@as(u8, 0), hud.trail);
}

test "an empty bar flashes red 8 ticks and shakes in the first 5" {
    const t = std.testing;
    var hud: Hud = .{};
    hud.stamina(3, 100, false);
    hud.stamina(0, 100, false);
    try t.expectEqual(@as(u8, empty_flash), hud.red);
    try t.expect(shake(hud.red) != 0);
    for (0..shake_ticks) |_| hud.stamina(0, 100, false);
    try t.expectEqual(@as(i8, 0), shake(hud.red));
    try t.expect(hud.red > 0);
    for (0..empty_flash) |_| hud.stamina(0, 100, false);
    try t.expectEqual(@as(u8, 0), hud.red);
    hud.stamina(0, 100, true);
    try t.expectEqual(@as(u8, empty_flash), hud.red);
    hud.mana(true);
    try t.expectEqual(@as(u8, empty_flash), hud.mana_red);
    for (0..empty_flash) |_| hud.mana(false);
    try t.expectEqual(@as(u8, 0), hud.mana_red);
}

test "hearts: a lost half marks its heart; the toast slides in, holds, slides out" {
    const t = std.testing;
    var hud: Hud = .{};
    hud.hearts(3 * fight_hp.heart);
    try t.expectEqual(@as(u8, 255), hud.heart_t);
    hud.hearts(3 * fight_hp.heart - fight_hp.half_heart);
    try t.expectEqual(@as(u8, 2), hud.heart);
    try t.expectEqual(@as(u8, 0), hud.heart_t);
    hud.hearts(fight_hp.heart + fight_hp.half_heart);
    try t.expectEqual(@as(u8, 1), hud.heart);
    hud.got(.apple, 1);
    try t.expectEqual(@as(?u32, 40), hud.toast_out_px(40));
    for (0..toast_in) |_| hud.step_toast();
    try t.expectEqual(@as(?u32, 0), hud.toast_out_px(40));
    hud.got(.apple, 2);
    try t.expectEqual(@as(u8, 3), hud.toast_n);
    for (0..toast_ticks) |_| hud.step_toast();
    try t.expectEqual(@as(?u32, null), hud.toast_out_px(40));
}

test "the weapon sign flips on a swap: old half 2, edges 2, new half 2, then whole" {
    const t = std.testing;
    var hud: Hud = .{};
    try t.expectEqual(fight_combat.Weapon.glowy, hud.sign(.glowy).class);
    hud.wield(.hedgecutter);
    try t.expectEqual(Pose.full, hud.sign(.hedgecutter).pose);
    hud.wield(.hedgecutter);
    try t.expectEqual(fight_combat.Weapon.hedgecutter, hud.sign(.hedgecutter).class);
    hud.wield(.moon);
    const want = [flip_ticks + 1]struct { fight_combat.Weapon, Pose }{
        .{ .hedgecutter, .half }, .{ .hedgecutter, .half }, .{ .hedgecutter, .edge },
        .{ .moon, .edge },        .{ .moon, .half },        .{ .moon, .half },
        .{ .moon, .full },
    };
    for (want) |window| {
        try t.expectEqual(window[0], hud.sign(.moon).class);
        try t.expectEqual(window[1], hud.sign(.moon).pose);
        hud.wield(.moon);
    }
}
