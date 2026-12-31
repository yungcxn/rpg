//! the menu atlas's layout the game, the bakes and px share: its size and the tree's rows

pub const w = 1600;
// the drawn skill tree fills the atlas's top rows
pub const tree_h = 720;
// what hangs from the cyborg's and the pirate's twigs: their weapons' signs, each its first tile on
// the sheet's hud row
// (tool px tree pastes them, art/menu/skilltree.zig checks them against the hud's)
pub const signs = [_][]const u8{
    "saber",    "buster",  "punch",   "staff", "fangs", "iron", "wheel",
    "umbrella", "thrower", "pipe",    "drill", "fork",  "flag", "gun",
    "anchor",   "cutlass", "captain",
};
pub const sign_row = 45;

pub fn sign_column(nth: usize) usize {
    return 140 + 3 * nth;
}

pub const tree_rows = tree_h / 16;
pub const branches = 10;
pub const node_rows = 3;
pub const slots = 15;
pub const petal_tx = slots * 2;
pub const petal_tiles = 4;
