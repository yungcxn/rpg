//! integer hashes the cpu and the shaders share: pure u32 math (lowbias32 finalizer)

pub const golden = 0x9E3779B1;

/// mixes every input bit into every output bit
pub fn lowbias32(v0: u32) u32 {
    var v = (v0 ^ v0 >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

/// a well spread u32 of a small or sequential one
pub fn scramble(v: u32) u32 {
    return lowbias32(v *% golden);
}
