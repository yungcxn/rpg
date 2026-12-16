//! the hands scroll's glove on the sheet, the palm's middle in each cell's middle

// agent/workfiles/art/glove/sheet32.txt and sheet48.txt (the frames' order in
// agent/workfiles/blender/glove.py ATLAS): the 1.5 glove flies, idles and counts, the 2.0 one
// slaps, flicks and stomps; the 2.5 and 3.0 ones stomp harder, clap, and the 4.5 one falls in
// the full count's banner
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

fn small(tx: u8, ty: u8, frames: u8) EngineSheetStrip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = 2, .h = 2 };
}

fn large(tx: u8, frames: u8) EngineSheetStrip {
    return .{ .tx = tx, .ty = 58, .frames = frames, .w = 3, .h = 3 };
}

/// in flight: the knife hand along its heading, 22.5 deg a frame counterclockwise from
/// fingers up (4 points left, 12 right)
pub const fly = small(97, 54, 16);
/// by the shoulder: open, then the back shown while a full stack waits
pub const open = small(129, 54, 1);
pub const back = small(97, 56, 1);
/// over the head: the fist, then one, two, three fingers
pub const count = small(99, 56, 4);
/// the 1.5 glove: a slap's follow through, the flick's knock watched
pub const followed = small(107, 56, 1);
pub const knocked = small(109, 56, 1);
/// the Backpfeife: cocked, swung in, swung stretched, through; the turn edge on
pub const slap = small(111, 56, 4);
pub const turn = small(119, 56, 1);
/// the flick: the middle finger under the thumb, shot out
pub const flick = small(121, 56, 2);
/// a Backpfeife's contact: the 2.5 glove squashed on the mob
pub const contact = large(97, 1);
/// the stomp by the count reached (2.0, 2.5, 3.0): risen over the mob showing the back of the
/// hand, dropping palm down, landed
pub const stomp = struct {
    pub const none = small(125, 56, 3);
    pub const one = large(100, 3);
    pub const two = large(109, 3);
};
/// the double clap's 3.0 gloves: leaned in, clapped
pub const clap = large(118, 2);
/// the full count's 4.5 glove slamming the banner's floor: its ink from row 7 down to row 43
pub const banner = large(124, 1);
pub const banner_ink_top = 7;
pub const banner_ink_bottom = 43;
/// the banner's band: its top tile (the snow line on row 0, inked half a tile down), the ink
/// between, its bottom tile (inked from half a tile, the snow line on row 15), the floor's sand
/// line on row 14
pub const band = struct {
    pub const top = cell(128);
    pub const middle = cell(129);
    pub const bottom = cell(130);
    pub const floor = cell(131);

    fn cell(tx: u8) EngineSheetStrip {
        return .{ .tx = tx, .ty = 58, .frames = 1, .h = 1 };
    }
};
/// the falling hand's streaks: five lines 10 px apart from row 0 down to row 21, the middle on
/// column 24
pub const streaks: EngineSheetStrip = .{ .tx = 132, .ty = 58, .frames = 1, .w = 3, .h = 2 };
/// the landing's rays round the floor's middle, column 56 of row 15
pub const rays: EngineSheetStrip = .{ .tx = 135, .ty = 58, .frames = 1, .w = 7, .h = 1 };
/// a smoke puff 12, 10, 8, 6 and 4 px across its middle (the stomp gone, the claps popping)
pub const puff = small(131, 54, 5);
/// a contact's star: small, big
pub const star: EngineSheetStrip = .{ .tx = 141, .ty = 54, .frames = 2, .h = 1 };
/// the stomp's hand pressed in the ground with its cracks, by the count reached (the full count's
/// the biggest), its middle on the feet a px down
pub const prints = struct {
    pub const none: EngineSheetStrip = .{ .tx = 151, .ty = 68, .frames = 1, .w = 11, .h = 5 };
    pub const one: EngineSheetStrip = .{ .tx = 151, .ty = 73, .frames = 1, .w = 12, .h = 5 };
    pub const two: EngineSheetStrip = .{ .tx = 151, .ty = 78, .frames = 1, .w = 14, .h = 6 };
};
