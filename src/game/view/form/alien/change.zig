//! the alien's change as drawn: the seam, the limbs out of it, the man or him passing it, the ring

const std = @import("std");
const palette = @import("palette");
const daylight = @import("engine:daylight.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const cull = @import("engine:cull.zig");
const Game = @import("../../../Game.zig");
const Player = @import("../../../Player.zig");
const player_look = @import("../../../player/look.zig");
const body_ink = @import("../../../art/form/pirate/body_ink.zig");
const stored = @import("../../../art/base/stored.zig");
const alien_pack = @import("../../../art/form/alien/pack.zig");
const limb = @import("../../../art/form/alien/limb.zig");
const reached = @import("../../../art/form/alien/change/reached.zig");
const AlienShape = @import("../../../art/form/alien/Shape.zig");
const number = @import("../../../art/base/number.zig");
const player_pack = @import("../../../art/player/pack.zig");
const player_form_alien = @import("../../../player/form/alien.zig");
const player_form_alien_change = @import("../../../player/form/alien/change.zig");
const AlienChange = @import("../../../system/form/alien/Change.zig");
const bare_ground = @import("../pirate/bare_ground.zig");
const Layer = @import("../../fight/Layer.zig");
const blink = @import("../../blink.zig");
const key_bias = @import("../../key_bias.zig");
const view_form_alien = @import("../alien.zig");

const Run = AlienChange.Run;

/// the runs of a frame at most (the test below)
pub const max_sprites = 1200;

/// the furrow and the shadows lie under all who stand near
const under_all = 60;

/// `layer` is drawn through anew each time
pub fn add(sorted: *Sorted, layer: *Layer, game: *const Game, cam: [2]f32) void {
    const torn = &game.alien_change.into;
    if (furrowed(torn)) |share| {
        layer.begin(cam);
        add_furrow(layer.lit_pen(), torn, share);
        layer.put(sorted, row_of(torn) - under_all);
    }
    const player = &game.player;
    const frame = player_form_alien_change.now(player) orelse return;
    if (blink.off(game)) return;
    const back = player_form_alien_change.is_back(player);
    const scene: Drawn = .{
        .sorted = sorted,
        .layer = layer,
        .cam = cam,
        .run = if (back) &game.alien_change.back else torn,
        .side = reached.side_of(player_form_alien_change.facing(player.dir)),
    };
    scene.add(game, &frame);
}

fn row_of(run: *const Run) f32 {
    return @floatFromInt(run.stood.at[1]);
}

// his body ends over the ground, his legs hang on its key
fn own_row(player: *const Player) f32 {
    return cull.bottom(player_look.drawn(player, player_look.sprite(player)));
}

fn feet_of(run: *const Run) [2]f64 {
    return .{ @floatFromInt(run.stood.at[0]), @floatFromInt(run.stood.at[1]) };
}

// his heels tear the turf as he is dragged off; the share still seen of it
fn furrowed(run: *const Run) ?f64 {
    const since = run.frame() -| reached.Into.fetched;
    if (since == 0 or since >= furrow_frames or !run.stood.earth) return null;
    return @min(1, 2 * (1 - @as(f64, @floatFromInt(since)) / furrow_frames));
}
const furrow_frames = 84;

fn add_furrow(lit: Layer.Pen, run: *const Run, share: f64) void {
    const feet = feet_of(run);
    var pen = bare_ground.on(lit, feet);
    if (run.dir == .left) pen.mirror = feet[0] - 0.5;
    const long = 12;
    for (0..long) |i| {
        const x = feet[0] - 4 + long / 2 - @as(f64, @floatFromInt(i));
        const deep: usize = if (i > 3 and i < long - 4) 2 else 1;
        for (0..deep + 1) |down| {
            const y = feet[1] + 1 + @as(f64, @floatFromInt(down));
            const own: palette.Color = if (down == deep) .green else .wine;
            if (Layer.Pen.kept(pen, x, y, share)) pen.put(x, y, own);
        }
    }
}

const Drawn = struct {
    sorted: *Sorted,
    layer: *Layer,
    cam: [2]f32,
    run: *const Run,
    side: [2]f64,

    // from the back: his shadow, the seam, him if he is not whole, the limbs, the ring. whole he
    // has a key of his own: the man with his back to us stands behind the seam, the alien came out
    fn add(self: *const Drawn, game: *const Game, frame: *const reached.Frame) void {
        const whole = frame.him.cut == null;
        const own = frame.him.who == .alien and whole;
        const row = if (own) own_row(&game.player) else row_of(self.run);
        const seam_before = !whole or (self.side[1] > 0 and frame.him.who == .man);
        if (!whole) self.add_shadow(&frame.him);

        self.layer.begin(self.cam);
        self.draw_seam(frame);
        const seam_bias: f32 = if (seam_before) key_bias.sword_front else key_bias.sword_behind;
        self.layer.put(self.sorted, row + seam_bias);

        self.layer.begin(self.cam);
        if (!whole) self.draw_him(game, &frame.him);
        self.draw_limbs(frame);
        self.draw_ring(frame);
        self.layer.put(self.sorted, row + key_bias.sword_front);
    }

    fn turned(self: *const Drawn, pen: Layer.Pen) Layer.Pen {
        var out = pen;
        if (self.run.dir == .left) out.mirror = feet_of(self.run)[0] - 0.5;
        return out;
    }

    // where he is on his way, px from where he stood
    fn way(self: *const Drawn, him: *const reached.Him) [2]f64 {
        return .{ him.gone, number.half_even(reached.aside(him.gone, self.side)) };
    }

    fn add_shadow(self: *const Drawn, him: *const reached.Him) void {
        if (him.shade < 1) return;
        const feet = feet_of(self.run);
        const gone = self.way(him);
        self.layer.begin(self.cam);
        const pen = bare_ground.on(self.turned(self.layer.lit_pen()), feet);
        var y: f64 = -2;
        while (y < 4) : (y += 1) {
            const down = (y - 0.5) / 2.6;
            var x = -him.shade;
            while (x <= him.shade) : (x += 1) {
                const out = x / him.shade;
                if (out * out + down * down > 1) continue;
                pen.put(feet[0] + number.half_even(gone[0]) + x, feet[1] + gone[1] + y, .green);
            }
        }
        self.layer.put(self.sorted, row_of(self.run) - under_all);
    }

    fn draw_seam(self: *const Drawn, frame: *const reached.Frame) void {
        const seam = frame.seam orelse return;
        var shape: AlienShape = undefined;
        shape.clear();
        reached.draw_seam(&shape, seam, frame.clock);
        // it burns by itself, whatever the hour
        lay(&shape, self.turned(self.layer.pen()), feet_of(self.run), self.side);
    }

    fn draw_limbs(self: *const Drawn, frame: *const reached.Frame) void {
        const arms = frame.arms orelse return;
        const level = self.run.level;
        var shape: AlienShape = undefined;
        shape.clear();
        const grip = &limb.grips[level - 1];
        reached.draw_arms(&shape, &arms, grip, self.side, level, frame.clock);
        const lit = self.layer.lit_pen().in_light(view_form_alien.burning(level));
        lay(&shape, self.turned(lit), feet_of(self.run), .{ 0, 0 });
    }

    fn draw_ring(self: *const Drawn, frame: *const reached.Frame) void {
        var shape: AlienShape = undefined;
        shape.clear();
        reached.draw_ring(&shape, frame.ring orelse return);
        const pen = self.turned(self.layer.pen());
        lay(&shape, pen, feet_of(self.run), reached.ring_at);
    }

    fn draw_him(self: *const Drawn, game: *const Game, him: *const reached.Him) void {
        const player = &game.player;
        var shape: AlienShape = undefined;
        shape.clear();
        const gone = self.way(him);
        const passing: Passing = .{
            .shape = &shape,
            .leans = him.leans,
            .gone = gone,
            .cut = self.side[0] + him.cut.?,
            .unfolded = him.unfolded,
        };
        switch (him.who) {
            .nobody => return,
            .man => |man| draw_man(passing, player.level, man, player.dir),
            .alien => draw_alien(passing, game),
        }
        const burns = him.who == .alien;
        const pen = self.layer.lit_pen().in_light(
            if (burns) view_form_alien.burning(self.run.level) else &.{},
        );
        lay(&shape, self.turned(pen), feet_of(self.run), .{ 0, 0 });
    }
};

// what is drawn goes to the seam with him, leant, and what is past its middle is not seen
const Passing = struct {
    shape: *AlienShape,
    leans: f64,
    gone: [2]f64,
    cut: f64,
    unfolded: f64,

    pub fn put(self: Passing, x: f64, y: f64, color: palette.Color) void {
        const across = x + number.half_even(-y * self.leans) + self.gone[0];
        const past = self.cut - across;
        if (color == .clear or (past >= 0 and self.unfolded == 0)) return;
        const seen = if (past >= 0) self.cut - past * self.unfolded else across;
        self.shape.put_at(seen, y + self.gone[1], color);
    }
};

fn draw_man(
    pen: Passing,
    coat: u8,
    man: reached.Man,
    dir: @FieldType(Run, "dir"),
) void {
    // left he is drawn as right, the pen turns him over
    const own = player_form_alien_change.posed(man, if (dir == .left) .right else dir);
    const tile: layout.Cell = @bitCast(own.strip.cell(own.at));
    const body = player_pack.table.shown(@intCast(coat), .{ tile.tx, tile.ty }) orelse return;
    var px: stored.Px = undefined;
    px.read(body.body, body.foot);
    px.draw(pen, &body_ink.as_is, highest, lowest);
}
// all of a body
const highest = -96;
const lowest = 32;

fn draw_alien(pen: Passing, game: *const Game) void {
    const player = &game.player;
    const shown = player_form_alien.shown(player);
    var drawn: view_form_alien.Standing = undefined;
    view_form_alien.standing(&drawn, player);
    drawn.limbs(.far_arms, pen);
    drawn.limbs(.far_legs, pen);
    var px: stored.Px = undefined;
    for (alien_pack.Tables.pieces(shown.frame())) |piece| {
        px.read(@intCast(piece.body), piece.foot);
        px.draw(pen, &body_ink.as_is, highest, lowest);
    }
    drawn.limbs(.near, pen);
}

fn lay(shape: *const AlienShape, pen: Layer.Pen, feet: [2]f64, at: [2]f64) void {
    var each = shape.drawn();
    while (each.next()) |own| pen.put(
        feet[0] + at[0] + @as(f64, @floatFromInt(own.x)),
        feet[1] + at[1] + @as(f64, @floatFromInt(own.y)),
        own.color,
    );
}

const light_color = 0x9a86ff;
const light_radius = 52;
const light_up = 18;

/// by night the seam lights the grass round it, alone the ring does
pub fn light(game: *const Game, sun: [3]f32) ?layout.Light {
    const player = &game.player;
    const frame = player_form_alien_change.now(player) orelse return null;
    const side = reached.side_of(player_form_alien_change.facing(player.dir));
    const shine = reached.shines(&frame, side) orelse return null;
    const shone = daylight.by_night(light_color, sun);
    if (shone == 0) return null;
    const back = player_form_alien_change.is_back(player);
    const run = if (back) &game.alien_change.back else &game.alien_change.into;
    const across: f32 = @floatCast(if (player.dir == .left) -shine.at[0] else shine.at[0]);
    return .{
        .x = @as(f32, @floatFromInt(run.stood.at[0])) + across,
        .y = row_of(run) + @as(f32, @floatCast(shine.at[1])),
        .radius = light_radius * @as(f32, @floatCast(shine.far)),
        .color = shone,
        .height = light_up,
    };
}

test "alien change: each frame drawn within its room at every level, coat and side" {
    const t = std.testing;
    const test_util = @import("../../../system/test_util.zig");
    var most: usize = 0;
    var layer: Layer = undefined;
    var buffers: Sorted.Buffers(2 * max_sprites, 0) = .{};
    for ([_]u2{ 1, 2, 3 }) |level| for (std.enums.values(@FieldType(Run, "dir"))) |dir| {
        var game = Game.init_plain();
        game.mobs.n = 0;
        _ = game.inventory.add(.star_ring, 1);
        game.skilltree.alien = .initFill(level);
        game.step(.empty);
        game.player.dir = dir;
        for ([_]bool{ false, true }) |back| {
            game.step(test_util.press(.morph));
            while (game.player.mode == .morph) : (game.step(.empty)) {
                const frame = player_form_alien_change.now(&game.player).?;
                const stood = game.alien_change.into.stood.at;
                var sorted = buffers.sorted();
                add(&sorted, &layer, &game, .{
                    @floatFromInt(stood[0] - 160),
                    @floatFromInt(stood[1] - 100),
                });
                errdefer std.debug.print("{t} {d} back {} {d}\n", .{
                    dir, level, back, game.player.mode_ticks,
                });
                const something = frame.seam != null or frame.arms != null or frame.ring != null;
                if (something) try t.expect(sorted.n > 0);
                most = @max(most, sorted.n);

                const night = light(&game, .{ 0.05, 0.05, 0.1 });
                try t.expectEqual(frame.seam != null, night != null);
                try t.expectEqual(null, light(&game, .{ 1, 1, 1 }));
            }
            try t.expectEqual(back, game.player.form == .human);
        }
    };
    if (most > max_sprites or most * 5 < max_sprites * 4) {
        std.debug.print("the change comes to {d} runs\n", .{most});
        return error.ChangeSprites;
    }
}
