//! what the third level's whirl drags with it: a black wave that runs on ahead and breaks

const Context = @import("../Context.zig");
const fight_form_pirate_anchor = @import("../../../fight/form/pirate/anchor.zig");
const Anchor = @import("../Anchor.zig");
const Frame = @import("Frame.zig");
const impacts = @import("impacts.zig");
const AnchorDin = @import("Din.zig");

const Wave = @This();

const End = fight_form_pirate_anchor.End;
const wide_px = 15;
const deep_px = 29;

/// his ground as it left the crown, how far ahead that was
frame: Frame,
from: f32,
side: f32,
age: u32 = 0,
// it meets each foe once, whatever he strikes with meanwhile
press: impacts.Press = .{},

/// a break `wave_apart` ticks long after the other; false: it has run out
pub fn step(wave: *Wave, anchor: *Anchor, context: Context) bool {
    if (wave.age >= End.breaks * End.wave_apart) return false;
    const nth = wave.age / End.wave_apart;
    const ahead = wave.from + End.wave_px(nth);
    const at = wave.frame.field(ahead, wave.side);
    if (wave.age % End.wave_apart == 0) {
        anchor.leaves(context.scene, 0, .{
            .kind = .splash,
            .at = .{ at[0], at[1] + 2 },
            .look = wave.frame.dir.ahead(),
            .size = 0.62 + 0.17 * @as(f32, @floatFromInt(nth)),
            .count = 6,
        });
        impacts.shakes(context.scene, 2);
        AnchorDin.waves(context.scene, nth, at);
    }
    wave.age += 1;
    _ = impacts.strikes(anchor, context, wave.frame, &wave.press, .{
        .at = .{ ahead, wave.side },
        .ahead = wide_px,
        .side = deep_px,
    }, .{
        .harm = fight_form_pirate_anchor.harm.wave,
        .poise = 4,
        .way = wave.frame.dir.ahead(),
        .px = 40,
        .up = 30,
        .ticks = 46,
        .lies = 34,
        .size = 1.1,
    });
    return true;
}
