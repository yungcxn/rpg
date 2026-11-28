// the simulation: fixed 60 ticks per second, deterministic, no window or gpu involved.
const std = @import("std");
const art = @import("art.zig");
const world_mod = @import("world.zig");
const Player = @import("Player.zig");
const input = @import("input.zig");
const lighting = @import("lighting.zig");
const dialogue = @import("dialogue.zig");
const items = @import("items.zig");
const sfx = @import("sfx.zig");
const ambience = @import("ambience.zig");

const Game = @This();

pub const ticks_per_second = 60;
// health in half hearts
pub const max_health = 6;
// after a hit: no more hits for this long (the player blinks)
pub const hurt_ticks = 60;
const knock_speed = 3.0;
const apple_heals = 2;
// how far in front of the feet the player reaches to talk
const reach = 12;

// letters of a page appear one every this many ticks
const reveal_ticks = 2;

// an open dialogue: `page` of the speech is on screen and types itself out, the world waits
pub const Talk = struct {
    speech: *const dialogue.Speech,
    page: u8 = 0,
    // ticks since the page opened
    ticks: u16 = 0,

    fn full_text(t: Talk) []const u8 {
        return t.speech.pages[t.page];
    }

    // the part typed out so far
    pub fn text(t: Talk) []const u8 {
        const all = t.full_text();
        return all[0..@min(all.len, t.ticks / reveal_ticks)];
    }

    pub fn done(t: Talk) bool {
        return t.text().len == t.full_text().len;
    }

    pub fn last_page(t: Talk) bool {
        return t.page + 1 == t.speech.pages.len;
    }

    // E: finish typing, else turn the page, else close (returns false when closed)
    fn press(t: *Talk) bool {
        if (!t.done()) {
            t.ticks = @intCast(t.full_text().len * reveal_ticks);
            return true;
        }
        if (t.last_page()) return false;
        t.page += 1;
        t.ticks = 0;
        return true;
    }
};

world: *const world_mod.World,
tick: u32 = 0,
// ticks since midnight of the current day
day_tick: u32 = lighting.start_hour * lighting.ticks_per_hour,
player: Player,
prev: input.Actions = .empty,
talk: ?Talk = null,
inventory: items.Inventory = .{},
// world pickups already taken, by index into `world.pickup_item`
taken: std.StaticBitSet(world_mod.max_pickups) = .empty,
// chests opened and machines emptied, by index into `world.thing_kind`
used: std.StaticBitSet(world_mod.max_things) = .empty,
// the bag is open: the world waits
bag_open: bool = false,
health: u8 = max_health,
hurt_cool: u16 = 0,
// sounds the last tick set off (the loop plays them, tests check them)
sounds: sfx.Set = .empty,
// drawing only: how far the clock is from the last tick to the next (0..1); the loop sets
// it, so moving things are drawn between ticks on displays faster than 60 hz
draw_t: f32 = 1,

pub fn init(world: *const world_mod.World) Game {
    return .{ .world = world, .player = .init(world.spawn) };
}

pub fn step(self: *Game, actions: input.Actions) void {
    const interact = actions.contains(.interact) and !self.prev.contains(.interact);
    const cycle = actions.contains(.item) and !self.prev.contains(.item);
    const bag = actions.contains(.bag) and !self.prev.contains(.bag);
    var in: Player.Input = .{
        .x = axis(actions, .left, .right),
        .y = axis(actions, .up, .down),
        .run = actions.contains(.run),
        .roll = actions.contains(.roll) and !self.prev.contains(.roll),
    };
    self.prev = actions;
    self.sounds = .empty;
    if (cycle and self.talk == null) {
        self.inventory.cycle_held();
        self.sounds.insert(.switch_item);
    }
    if (self.talk) |*t| {
        in = .{};
        const typed = t.text().len;
        t.ticks +|= 1;
        const now = t.text();
        // a blip every second letter typed, none for spaces
        if (now.len > typed and now.len % 2 == 1 and now[now.len - 1] != ' ') {
            self.sounds.insert(if (now.len % 4 == 1) .talk else .talk_b);
        }
        if (interact) {
            const page = t.page;
            if (!t.press()) self.talk = null;
            if (self.talk == null or self.talk.?.page != page) self.sounds.insert(.page);
        }
    } else if (bag or self.bag_open) {
        in = .{};
        if (bag) {
            self.bag_open = !self.bag_open;
            self.sounds.insert(if (self.bag_open) .bag_open else .bag_close);
        } else if (interact and self.health < max_health) {
            if (self.inventory.first_food()) |food| if (self.inventory.take(food)) {
                self.health = @min(max_health, self.health + items.info.get(food).heals);
                self.sounds.insert(.eat);
            };
        }
    } else if (interact) {
        if (self.pickup_in_reach()) |i| {
            if (self.inventory.add(self.world.pickup_item[i], 1)) {
                self.taken.set(i);
                self.sounds.insert(.pickup);
            }
            in = .{};
        } else if (self.thing_in_reach()) |i| {
            self.use_thing(i);
            in = .{};
        } else if (self.can_talk()) {
            self.talk = .{ .speech = &dialogue.princess };
            self.sounds.insert(.page);
            in = .{};
        }
    }
    const was_rolling = self.player.mode == .roll;
    const frame = self.player.frame();
    self.player.update(in, self.world);
    if (self.player.mode == .roll and !was_rolling) self.sounds.insert(.roll);
    // footfalls on the two contact frames of the walk and run cycle
    const moving = self.player.mode == .walk or self.player.mode == .run;
    const now = self.player.frame();
    if (moving and now != frame and now == 1) self.sounds.insert(.step);
    if (moving and now != frame and now == 4) self.sounds.insert(.step_b);
    self.hazards();
    const f = self.player.feet();
    const tx: usize = @intFromFloat(std.math.clamp(f[0] / art.tile_px, 0, world_mod.w - 1));
    const ty: usize = @intFromFloat(std.math.clamp(f[1] / art.tile_px, 0, world_mod.h - 1));
    self.sounds = self.sounds.unionWith(ambience.sounds(.{
        .tick = self.tick,
        .hour = self.hour(),
        .near_water = self.world.near_water[ty * world_mod.w + tx],
        .near_buzz = self.near_buzz(),
        .at = .{ f[0], f[1] },
    }));
    self.tick += 1;
    self.day_tick = (self.day_tick + 1) % lighting.ticks_per_day;
}

// a thing whose standing tile is in front of the player (signs, chests, machines)
pub fn thing_in_reach(self: *const Game) ?usize {
    const ahead = self.feet_and_reach()[1];
    for (self.world.thing_pos, self.world.thing_kind, 0..) |p, k, i| {
        const below: f32 = if (k == .vending) art.tile_px else 0;
        const foot = [2]f32{ p[0], p[1] + below };
        if (in_tile(ahead, foot)) return i;
    }
    return null;
}

fn use_thing(self: *Game, i: usize) void {
    const arg = self.world.thing_arg[i];
    switch (self.world.thing_kind[i]) {
        .sign => {
            self.talk = .{ .speech = &dialogue.signs[arg] };
            self.sounds.insert(.page);
        },
        .chest => if (!self.used.isSet(i) and self.inventory.add(.apple, arg)) {
            self.used.set(i);
            self.sounds.insert(.pickup);
        },
        .vending => if (!self.used.isSet(i) and self.inventory.add(.soda, 1)) {
            self.used.set(i);
            self.sounds.insert(.clunk);
        } else {
            self.talk = .{ .speech = &dialogue.vending_empty };
            self.sounds.insert(.clunk);
        },
    }
}

const buzz_reach = 40;

fn near_buzz(self: *const Game) bool {
    const f = self.player.feet();
    for (self.world.buzz) |b| {
        const dx = f[0] + f[2] / 2 - b[0];
        const dy = f[1] + f[3] / 2 - b[1];
        if (dx * dx + dy * dy < buzz_reach * buzz_reach) return true;
    }
    return false;
}

// touching a hazard costs half a heart and pushes the player away; at 0 back to the start
fn hazards(self: *Game) void {
    if (self.hurt_cool > 0) {
        self.hurt_cool -= 1;
        return;
    }
    const f = self.player.feet();
    for (self.world.hazards) |r| {
        const touch = f[0] < r[0] + r[2] and f[0] + f[2] > r[0] and
            f[1] < r[1] + r[3] and f[1] + f[3] > r[1];
        if (!touch) continue;
        self.health -|= 1;
        self.hurt_cool = hurt_ticks;
        self.sounds.insert(.hurt);
        const dx = (f[0] + f[2] / 2) - (r[0] + r[2] / 2);
        const dy = (f[1] + f[3] / 2) - (r[1] + r[3] / 2);
        const len = @max(@sqrt(dx * dx + dy * dy), 0.01);
        self.player.knock = .{ dx / len * knock_speed, dy / len * knock_speed };
        if (self.health == 0) {
            self.player = .init(self.world.spawn);
            self.health = max_health;
            self.sounds.insert(.respawn);
        }
        return;
    }
}

// middle of the feet, and the point `reach` px ahead of it
fn feet_and_reach(self: *const Game) [2][2]f32 {
    const f = self.player.feet();
    const dir: [2]f32 = switch (self.player.dir) {
        .down => .{ 0, 1 },
        .up => .{ 0, -1 },
        .right => .{ 1, 0 },
        .left => .{ -1, 0 },
    };
    const mid = [2]f32{ f[0] + f[2] / 2, f[1] + f[3] / 2 };
    return .{ mid, .{ mid[0] + dir[0] * reach, mid[1] + dir[1] * reach } };
}

fn in_tile(p: [2]f32, top_left: [2]f32) bool {
    return p[0] >= top_left[0] and p[0] < top_left[0] + art.tile_px and
        p[1] >= top_left[1] and p[1] < top_left[1] + art.tile_px;
}

// the princess stands in front of the player's feet, within reach
pub fn can_talk(self: *const Game) bool {
    const pr = self.world.princess;
    return in_tile(self.feet_and_reach()[1], .{ pr[0], pr[1] + art.tile_px });
}

// an item lying under the player's feet or just in front, not taken yet
pub fn pickup_in_reach(self: *const Game) ?usize {
    const at = self.feet_and_reach();
    for (self.world.pickup_pos, 0..) |p, i| {
        if (self.taken.isSet(i)) continue;
        if (in_tile(at[0], p) or in_tile(at[1], p)) return i;
    }
    return null;
}

fn axis(a: input.Actions, neg: input.Action, pos: input.Action) i2 {
    return @as(i2, @intFromBool(a.contains(pos))) - @intFromBool(a.contains(neg));
}

pub fn hour(self: *const Game) f32 {
    return lighting.hour_of(self.day_tick);
}

pub fn set_hour(self: *Game, h: f32) void {
    const ticks = @mod(h, 24) * lighting.ticks_per_hour;
    self.day_tick = @intFromFloat(ticks);
}

pub fn teleport(self: *Game, tx: i32, ty: i32) void {
    self.player.place(.{ @floatFromInt(tx * art.tile_px), @floatFromInt(ty * art.tile_px) });
}

test "roll needs a fresh press" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var roll: input.Actions = .empty;
    roll.insert(.roll);
    g.step(roll);
    try t.expectEqual(Player.Mode.roll, g.player.mode);
    for (0..Player.roll_ticks + 5) |_| g.step(roll);
    try t.expectEqual(Player.Mode.idle, g.player.mode);
}

fn press(a: input.Action) input.Actions {
    var acts: input.Actions = .empty;
    acts.insert(a);
    return acts;
}

test "talk to the princess: E opens, finishes the typing, pages on, closes" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    g.step(.empty);
    // stand left of her feet tile, facing right
    const pr = g.world.princess;
    g.player.pos = .{ pr[0] - 13, pr[1] };
    g.player.dir = .right;
    try t.expect(g.can_talk());
    g.step(press(.interact));
    try t.expectEqual(@as(u8, 0), g.talk.?.page);
    // the page types itself out; holding E does nothing, walking does nothing
    for (0..4) |_| g.step(press(.interact));
    try t.expect(!g.talk.?.done() and g.talk.?.text().len > 0);
    const before = g.player.pos;
    g.step(press(.left));
    try t.expectEqual(before, g.player.pos);
    // a press finishes the typing, the next one turns the page
    for (1..dialogue.princess.pages.len) |page| {
        g.step(press(.interact));
        try t.expect(g.talk.?.done());
        g.step(.empty);
        g.step(press(.interact));
        try t.expectEqual(@as(u8, @intCast(page)), g.talk.?.page);
        g.step(.empty);
    }
    // the last page: finish, then close
    g.step(press(.interact));
    g.step(.empty);
    g.step(press(.interact));
    try t.expect(g.talk == null);
    // facing away: nobody to talk to
    g.player.dir = .left;
    try t.expect(!g.can_talk());
}

test "pick up the lantern: E takes it into the hand, Q puts it away and back" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .lantern).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    try t.expectEqual(@as(?usize, i), g.pickup_in_reach());
    g.step(press(.interact));
    try t.expect(g.taken.isSet(i) and g.inventory.held == .lantern);
    try t.expectEqual(@as(?usize, null), g.pickup_in_reach());
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, null), g.inventory.held);
    g.step(.empty);
    g.step(press(.item));
    try t.expectEqual(@as(?items.Item, .lantern), g.inventory.held);
}

test "the bag opens and closes with I, the world waits meanwhile" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    g.step(press(.bag));
    try t.expect(g.bag_open);
    const before = g.player.pos;
    var walk = press(.right);
    walk.insert(.bag);
    for (0..5) |_| g.step(walk);
    try t.expectEqual(before, g.player.pos);
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(!g.bag_open);
}

test "sounds: steps while walking, roll, pickup, bag, item switch" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    var heard: sfx.Set = .empty;
    for (0..60) |_| {
        g.step(press(.right));
        heard = heard.unionWith(g.sounds);
    }
    try t.expect(heard.contains(.step) and heard.contains(.step_b) and !heard.contains(.roll));
    g.step(press(.roll));
    try t.expect(g.sounds.contains(.roll));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_open));
    g.step(.empty);
    g.step(press(.bag));
    try t.expect(g.sounds.contains(.bag_close));
    _ = g.inventory.add(.lantern, 1);
    g.step(press(.item));
    try t.expect(g.sounds.contains(.switch_item));
    const i = std.mem.indexOfScalar(items.Item, g.world.pickup_item, .apple).?;
    g.player.place(.{ g.world.pickup_pos[i][0] - 2, g.world.pickup_pos[i][1] - 16 });
    g.step(press(.interact));
    try t.expect(g.sounds.contains(.pickup));
}

test "thorns hurt: half a heart, knockback, blink, then hurt again; apples heal" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const r = g.world.hazards[0];
    // stand just below the hazard and walk into it
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, max_health - 1), g.health);
    try t.expect(g.sounds.contains(.hurt) and g.hurt_cool > 0);
    const before = g.player.pos;
    g.step(.empty);
    try t.expect(g.player.pos[1] > before[1]);
    _ = g.inventory.add(.apple, 1);
    g.step(press(.bag));
    g.step(.empty);
    g.step(press(.interact));
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expect(g.sounds.contains(.eat));
}

test "falling to 0 hearts: back at the start, full health" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const r = g.world.hazards[0];
    g.health = 1;
    g.player.place(.{ r[0] + r[2] / 2 - 8, r[1] + r[3] - 24 - 3 });
    g.step(.empty);
    try t.expectEqual(@as(u8, max_health), g.health);
    try t.expectEqual(g.world.spawn, g.player.pos);
    try t.expect(g.sounds.contains(.respawn));
}

test "things: a sign talks, a chest gives apples once, the machine one soda" {
    const t = std.testing;
    var g = Game.init(&world_mod.overworld);
    const kinds = g.world.thing_kind;
    for ([_]world_mod.Thing{ .sign, .chest, .vending }) |kind| {
        const i = std.mem.indexOfScalar(world_mod.Thing, kinds, kind).?;
        const p = g.world.thing_pos[i];
        const below: f32 = if (kind == .vending) art.tile_px else 0;
        const foot_y = p[1] + below;
        // stand right below its tile, facing up
        g.talk = null;
        g.player.place(.{ p[0], foot_y + art.tile_px - 24 });
        g.player.dir = .up;
        try t.expectEqual(@as(?usize, i), g.thing_in_reach());
        g.step(.empty);
        g.step(press(.interact));
        switch (kind) {
            .sign => try t.expect(g.talk != null),
            .chest => {
                try t.expect(g.used.isSet(i) and g.inventory.has(.apple));
                const apples = g.inventory.count[0];
                g.step(.empty);
                g.step(press(.interact));
                try t.expectEqual(apples, g.inventory.count[0]);
            },
            .vending => try t.expect(g.used.isSet(i) and g.inventory.has(.soda)),
        }
    }
}

test "same input, same result" {
    var a = Game.init(&world_mod.overworld);
    var b = Game.init(&world_mod.overworld);
    var acts: input.Actions = .empty;
    for (0..300) |i| {
        acts = .empty;
        if (i % 7 < 4) acts.insert(.right);
        if (i % 11 < 3) acts.insert(.up);
        if (i % 50 == 0) acts.insert(.roll);
        if (i % 3 == 0) acts.insert(.run);
        a.step(acts);
        b.step(acts);
    }
    try std.testing.expectEqual(a.player.pos, b.player.pos);
    try std.testing.expectEqual(a.tick, b.tick);
}
