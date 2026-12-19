function ph = block_phasor(blocks, offsets)
%BLOCK_PHASOR  Phase factor exp(1j offset) of every antenna's block.
%   ph = mimo.partcal.block_phasor(blocks, offsets) with blocks the block (transmitter)
%   index of every antenna, 1-based, and offsets one phase per block (radians, block 1
%   first). Returns a column, one value per antenna.
%   Theory: docs/01_theory.md, section 1.15.
o = offsets(:);
ph = exp(1j * o(blocks(:)));
end
