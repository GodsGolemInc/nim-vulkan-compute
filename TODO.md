# TODO - nim-vulkan-compute

## Open

- [ ] Mutation testing (G2) ran on 2026-12-16 (Apple M2): 264 survivors, sorted by kind.
      Left: run the tests under the Khronos validation layer (Vulkan constants, barriers)
      and on the Pixel 6; sort the size and alignment survivors one by one.
- [ ] Measure the speed of a training step on the Pixel 6 and on MoltenVK (the operations alone
      are measured in the README).
- [ ] Two-input elementwise operations are about 3x slower than one-input ones on the Pixel 6;
      look at `kg_at`'s division and remainder per dim.
- [ ] Decide what to do with the older wrapper under `src/nim_vulkan_compute/ffi` (unused by the
      device, never run on hardware).

## Not planned until a user needs it

- launchKernel on Vulkan.
- GPUs without host-visible memory (staging copies).
- Sub-allocation of device memory.
