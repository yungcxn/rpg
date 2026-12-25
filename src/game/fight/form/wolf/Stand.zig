//! how the werewolf stands as a key is pressed: what his weapon's moves are chosen by

/// the claws: 0 on all fours, 1 half risen, 2 upright; the night: the stages gathered; the jaw:
/// the notches it is wound; the tree: the lumps of earth in its roots; the bone: blunt, chipped,
/// sharp, a stump; the howl: the breaths in his chest
count: u2 = 0,
/// what it was as his move began
from: u2 = 0,
/// the long howl off the way he looks, in steps to his right (looking left: to his left)
lean: i3 = 0,
/// the light that is next, of a weapon whose lights come in turn
turn: u2 = 0,
tree: Tree = .held,
/// what a key still held does is over
spent: bool = false,

/// his tree: in his mouth; planted, he is at its foot; it lies, he is there; away from it
pub const Tree = enum { held, stands, lies, away };
