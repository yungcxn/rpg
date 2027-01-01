//! the land's light draws in round the great lamp, goes out with it and comes back with his lamps

const Gloom = @This();

at: [2]f32 = .{ 0, 0 },
/// px the light still reaches to a side
reach: f32 = open,
/// steps down the palette past it; 0: nothing is dark
steps: u2 = 0,

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const Sun = @import("Sun.zig");
const LureBeast = @import("Beast.zig");

const open = 300;
/// px it begins to draw in from, by level what is left as he heaves, and as the lamp lies there
const begins = 230;
const heaved = [alien_pack.levels]f32{ open, 105, 74 };
const lies = [alien_pack.levels]f32{ open, 88, 52 };
/// of the way left it draws in each tick; px it opens a tick
const draws = 0.06;
const opens = 12;
/// what is left as the great one comes at the last level, and as the lamp burns in its mouth
const out = 4;
const mouth = 60;
const goes_out = 0.35;
const comes_back = 0.12;
/// px over the ground its mouth is
const mouth_up = 46;

pub fn step(self: *Gloom, sun: *const Sun, beast: *const LureBeast) void {
    const last = alien_pack.levels;
    switch (sun.part) {
        .none => {
            const great = beast.live and beast.kind == .great;
            const gives = beast.part == .gulps and beast.ticks >= LureBeast.gives_back;
            if (!great or gives) return self.lifts();
            self.at = .{ beast.at[0], beast.at[1] - mouth_up };
            if (self.reach < mouth) self.nears(mouth, comes_back);
        },
        .grows => {
            if (sun.ticks <= 1) {
                self.reach = @min(self.reach, begins);
                self.steps = sun.level - 1;
            }
            self.follows(sun, 8);
            self.nears(heaved[sun.level - 1], draws);
        },
        .flies, .lands, .lies, .tugs => {
            self.follows(sun, 6);
            self.nears(lies[sun.level - 1], draws);
        },
        .sinks => if (sun.level == last) self.nears(out, goes_out),
    }
}

fn follows(self: *Gloom, sun: *const Sun, up: f32) void {
    self.at = .{ sun.at[0], sun.at[1] - up };
}

fn nears(self: *Gloom, goal: f32, share: f32) void {
    self.reach += (goal - self.reach) * share;
}

fn lifts(self: *Gloom) void {
    self.reach = @min(open, self.reach + opens);
    if (self.reach == open) self.steps = 0;
}

pub fn shown(self: *const Gloom) layout.Gloom {
    if (self.steps == 0) return .{};
    return .{ .x = self.at[0], .y = self.at[1], .reach = self.reach, .steps = self.steps };
}

test "lure: the land goes dark round the great lamp from the second level on, and light again" {
    const t = std.testing;
    const beast: LureBeast = .{};
    for (1..alien_pack.levels + 1) |level| {
        var gloom: Gloom = .{};
        var sun: Sun = .{};
        sun.grows(@intCast(level), 1);
        for (0..60) |_| {
            _ = sun.step();
            gloom.step(&sun, &beast);
        }
        try t.expectEqual(level - 1, gloom.shown().steps);
        const near = gloom.reach;
        sun.heave(.{ 60, 0 }, false);
        for (0..300) |_| {
            _ = sun.step();
            if (sun.part == .none) break;
            gloom.step(&sun, &beast);
        }
        if (level > 1) try t.expect(gloom.reach < near);
        if (level == alien_pack.levels) try t.expect(gloom.reach < 20);
        // nothing came for it: he was made a man, or it was cut short
        for (0..open / opens) |_| gloom.step(&sun, &beast);
        try t.expectEqual(layout.Gloom{}, gloom.shown());
    }
}
