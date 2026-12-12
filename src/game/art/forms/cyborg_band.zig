//! where the cyborg's band and its dash afterimages sit on the sheet

// a leaf: the game's cells (art/forms/cyborg.zig) and the afterimage bake
// (tools/derive/afterimages.zig) both read it, so one edit moves both
pub const band_row = 26;
// each facing's block of tiles in the band: down, up, right
pub const facing_tiles = 32;
pub const cell_h = 3;
pub const dash_w = 3;
// the dash's first frame in a facing's block
pub const dash_tx = 16;
pub const afterimage_row = band_row + cell_h;
pub const afterimage_ages = 3;
// tiles from tx 0 on the afterimage rows the bake owns: the drawn sheet keeps them empty
pub const afterimage_tiles = 36;
