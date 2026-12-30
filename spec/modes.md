# TileLink-UL · Polynomial generation of integrity matrices

## Usage

Call user_codec.use_crc(width,bits,offset,poly,seed,final_xor). Supply the polynomial without its leading coefficient. Processing starts at message bit bits-1 and stops at zero. Use encode_user and syndrome as for imported matrices.

## Integration

The codec accepts up to 128 input bits and a 32-bit USER field. The project selects the layout, polynomial and bit order.

Use sim/tlul_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/tlul_profile.sv](../hdl/tlul_profile.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — TileLink 1.8.1 TL-UL and project user extension. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.
