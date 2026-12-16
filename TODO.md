# TODO - nim-vulkan-compute

## Open

- [ ] Mutation testing (G2) before the first push.
- [ ] A gemm of more than 64 rows in nim-compute's conformance tests: a mutant that drops one
      row of tiles survives today.
- [ ] Measure the speed of a training step on the Pixel 6 and on MoltenVK.
- [ ] Decide what to do with the older wrapper under `src/nim_vulkan_compute/ffi` (unused by the
      device, never run on hardware).

## Not planned until a user needs it

- launchKernel on Vulkan.
- GPUs without host-visible memory (staging copies).
- Sub-allocation of device memory.
