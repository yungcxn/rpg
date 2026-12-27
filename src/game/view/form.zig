//! the forms as drawn: each form's file (the roster) adds its sprites beside the body and a light

const std = @import("std");
const Game = @import("../Game.zig");
const Player = @import("../Player.zig");
const Sorted = @import("engine:Sorted.zig");
const fight_form = @import("../fight/form.zig");
const layout = @import("engine:shader/layout.zig");

// the drawing file of each form: add (its sprites beside the drawn body, every form each frame),
// add_field (what lies and flies apart from him, if it has any) and light (its light on the world,
// every form each frame; null: none)
const files = std.EnumArray(fight_form.Id, type).init(.{
    .human = @import("form/plain.zig"),
    .wolf = @import("form/wolf.zig"),
    .cyborg = @import("form/cyborg.zig"),
    .vampire = @import("form/vampire.zig"),
    .pirate = @import("form/pirate.zig"),
    .alien = @import("form/plain.zig"),
    .zombie = @import("form/zombie.zig"),
    .dragon = @import("form/dragon.zig"),
});

/// every form's sprites beside the drawn `body` whose feet sort at `feet_key`, in roster order
pub fn add(
    sorted: *Sorted,
    game: *const Game,
    draw_t: f32,
    body: layout.Sprite,
    feet_key: f32,
) void {
    inline for (comptime std.enums.values(fight_form.Id)) |form| {
        files.get(form).add(sorted, game, draw_t, body, feet_key);
    }
}

/// what the forms leave on the field, drawn on while the player himself blinks or is under water
pub fn add_field(sorted: *Sorted, game: *const Game) void {
    inline for (comptime std.enums.values(fight_form.Id)) |form| {
        const file = files.get(form);
        if (@hasDecl(file, "add_field")) file.add_field(sorted, game);
    }
}

pub fn light(
    form: fight_form.Id,
    player: *const Player,
    sun: [3]f32,
    figure: layout.Sprite,
) ?layout.Light {
    return switch (form) {
        inline else => |each| files.get(each).light(player, sun, figure),
    };
}

test {
    inline for (comptime std.enums.values(fight_form.Id)) |form| _ = files.get(form);
}

test "what the wolf, vampire and pirate leave on the field stays while they blink" {
    const t = std.testing;
    const blink = @import("blink.zig");
    const fight = @import("fight.zig");
    const view_player = @import("player.zig");
    const Room = Sorted.Buffers(2048, 64);
    const count = struct {
        fn count(game: *const Game) usize {
            var room: Room = .{};
            var sorted = room.sorted();
            add_field(&sorted, game);
            return sorted.n + sorted.n_ground;
        }
    }.count;
    for ([_]fight_form.Id{ .wolf, .vampire, .pirate }) |form| {
        var game = Game.init_plain();
        game.player.form = form;
        const bare = count(&game);
        switch (form) {
            .wolf => {
                game.runs.claws.awake = true;
                _ = game.statuses.inflict(0, .clawed, 5, 1);
            },
            .vampire => game.runs.talons.marks[0] = .{ .tick = game.tick, .live = true },
            .pirate => game.player.pool = .{ .left = 8, .pos = game.player.pos },
            .human, .cyborg, .alien, .zombie, .dragon => unreachable,
        }
        const left = count(&game) - bare;
        try t.expect(left > 0);

        game.vitals.hurt_cool = 4;
        try t.expect(blink.off(&game));
        var room: Room = .{};
        var sorted = room.sorted();
        const seen = fight.seen(&game, .{ 0, 0 }, .{ 320, 180 });
        _ = view_player.add(&sorted, &game, .{}, seen);
        try t.expect(sorted.n + sorted.n_ground >= left);
    }
}
