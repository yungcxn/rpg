//! the flat runs an fx layer draws with: a row of 1 to 16 px, one sheet tile a length

pub const tx = 113;
pub const ty = 0;
pub const lengths = 16;
// the run's row in its tile, off the edge rows the sheet bevels
pub const row = 8;
// the palette index it is drawn in (snow), the layer tints each run
pub const color: u4 = 15;
