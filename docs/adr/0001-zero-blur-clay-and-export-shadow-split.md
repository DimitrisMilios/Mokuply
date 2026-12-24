# Zero-blur clay surfaces and preview/export shadow split

Status: accepted

Mockuply preserves its warm clay aesthetic on lightweight PCs by painting `ClayDecoration` with zero-blur inner bevels (gradients and crisp inner strokes) and a single analytic outer shadow, avoiding clipped stroked `MaskFilter.blur` passes that miss Skia's fast path. In the live editor canvas, phone frames use simplified shadows and the workspace defaults to one active Store row, while PNG exports render full-quality dual shadows so exported Store assets remain pixel-rich.

## Consequences

- Do not reintroduce stroked `MaskFilter.blur` passes, animated `BoxShadow.blurRadius`, or per-frame `Opacity` `saveLayer`s in the clay widget kit.
- Preview cards and exported PNGs intentionally diverge only on live shadow complexity (controlled by `isExporting`).
