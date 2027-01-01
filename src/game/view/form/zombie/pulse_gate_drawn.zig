//! the old gate that listens, as drawn: wall, posts, beam and bars, its line, its lamps' shine

const Sorted = @import("engine:Sorted.zig");
const layout = @import("engine:shader/layout.zig");
const daylight = @import("engine:daylight.zig");
const Game = @import("../../../Game.zig");
const Layer = @import("../../fight/Layer.zig");
const pulse = @import("../../../art/form/zombie/pulse.zig");
const zombie_pack = @import("../../../art/form/zombie/pack.zig");
const player_form_zombie = @import("../../../player/form/zombie.zig");
const PulseGate = @import("../../../system/form/zombie/PulseGate.zig");

const Tables = zombie_pack.Tables;
const Pieces = Tables.Of(.gate);

// both walls, posts, bars, beam; the line, the lamps, the rust
const pieces_most = 5;
const runs_most = 54;
pub const max_sprites = pieces_most + runs_most;

// px from its foot to the middle of each wall (gate_moves.py)
const wall_away = 66;
// px round it that any of it reaches
const wide = 108;
const above = 70;
// its bars are behind its posts, the line lies on the beam's glass
const bars_key = -0.3;
const beam_key = 0.1;
const line_key = 0.2;

const foot: [2]f64 = .{ PulseGate.foot[0], PulseGate.foot[1] };

pub fn add(sorted: *Sorted, game: *const Game, cam: [2]f32, view: [2]f32) void {
    const x: f32 = @as(f32, PulseGate.foot[0]) - cam[0];
    const y: f32 = @as(f32, PulseGate.foot[1]) - cam[1];
    if (x < -wide or x > view[0] + wide or y < 0 or y > view[1] + above) return;
    const gate = &game.pulse_gate;
    add_piece(sorted, .left, 0, -wall_away, 0);
    add_piece(sorted, .right, 0, wall_away, 0);
    add_piece(sorted, .posts, 0, 0, 0);
    add_piece(sorted, .bars, gate.up(), @floatFromInt(gate.aside()), bars_key);
    add_piece(sorted, .beam, 0, 0, beam_key);
    var layer: Layer = undefined;
    layer.begin(cam);
    const look = gate.look();
    pulse.draw(layer.pen(), foot, &look);
    layer.put(sorted, @floatCast(foot[1] + line_key));
}

fn add_piece(sorted: *Sorted, move: Pieces.Move, nth: usize, aside: f32, key: f32) void {
    const strip = Pieces.strip(move, 1, .right);
    const at = [2]f32{ PulseGate.foot[0] + aside, PulseGate.foot[1] };
    for (Tables.pieces(&Tables.frames[strip.first + nth])) |piece| {
        sorted.add_keyed(player_form_zombie.placed_piece(piece, at, false), at[1] + key);
    }
}

const shine_radius = 26;
const no_color = 0xc03040;
const yes_color = 0x80c040;

/// null: nobody is near, it is dark
pub fn light(game: *const Game, sun: [3]f32) ?layout.Light {
    const look = game.pulse_gate.look();
    if (!look.lit) return null;
    const color: u24 = if (look.hot or look.lamp == .no) no_color else yes_color;
    return .{
        .x = PulseGate.foot[0],
        .y = PulseGate.foot[1],
        .radius = shine_radius,
        .color = daylight.by_night(color, sun),
        .height = pulse.glass_up,
    };
}

test {
    _ = @import("test_pulse_gate_drawn.zig");
}
