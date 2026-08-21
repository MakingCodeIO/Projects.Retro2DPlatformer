"""Local Stable Diffusion sprite generation pipeline.

Stable Diffusion v1.5 -> Rembg background removal -> nearest-neighbor
downscale (32x32 / 64x64) -> 16-color median-cut quantization -> writes
finished .png files to public/assets/.

Developer-machine only; never invoked by server/ at request time (see
docs/DETAILED_DESIGN.md §7). A missing GPU/Python env must never break a
deploy.

Stub only; Phase 0 scaffolding, no implementation yet.
"""

# TODO(Phase 1 — Dev): Stable Diffusion v1.5 generation
# TODO(Phase 1 — Dev): Rembg background removal
# TODO(Phase 1 — Dev): nearest-neighbor downscale to 32x32 / 64x64
# TODO(Phase 1 — Dev): 16-color median-cut quantization
# TODO(Phase 1 — Dev): write output to public/assets/


def main() -> None:
    raise NotImplementedError("Phase 1")


if __name__ == "__main__":
    main()
