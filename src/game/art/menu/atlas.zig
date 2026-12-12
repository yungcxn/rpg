//! the menu atlas's layout the game, the bakes and px share: its size and the tree's rows

pub const w = 960;
// the drawn skill tree fills the atlas's top rows
pub const tree_h = 720;
pub const tree_rows = tree_h / 16;
pub const branches = 8;
pub const node_rows = 3;
pub const slots = 15;
pub const petal_tx = slots * 2;
pub const petal_tiles = 4;
