# ADR-0001: Renderer, Web Export and Pixel Scaling

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Last Orders ships to the browser (GitHub Pages) and desktop and needs one look on both. We use the Compatibility renderer everywhere, a threadless Web export, a 640x360 viewport stretch with nearest filtering and 2D pixel snap, fractional scaling in the browser and integer scaling on desktop.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Rendering |
| **Layer** | Foundation |
| **Knowledge Risk** | HIGH (4.7 changed new-project stretch defaults) |
| **References Consulted** | `VERSION.md`, `breaking-changes.md`, `current-best-practices.md`, `modules/rendering.md`, prototype `prototypes/feel-room-concept/project.godot` |
| **Post-Cutoff APIs Used** | None directly; 4.7 stretch defaults are overridden explicitly |
| **Verification Required** | Web export loads on GitHub Pages without COOP/COEP; audio plays; scaling toggle works |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | None |
| **Enables** | ADR-0006 (touch layout in 640x360 units), ADR-0007, ADR-0009 |
| **Blocks** | Any epic that renders to screen |
| **Ordering Note** | Set before art is imported so filters are right first time |

## Context
GitHub Pages cannot send the COOP/COEP headers that SharedArrayBuffer (and so a threaded Web build) needs. Browser canvases come in arbitrary sizes because tabs, toolbars and phone notches eat space. The prototype used `gl_compatibility`, viewport stretch, fractional scale and nearest filtering, and it played well on phones.

## Decision
- `rendering/renderer/rendering_method` and `.mobile` are `gl_compatibility` on every platform: one renderer to test, WebGL 2 in the browser.
- Web export preset has thread support off. No service-worker header shim. Audio, loading and saves must work single threaded.
- `display/window/size/viewport_width=640`, `viewport_height=360`, `stretch/mode="viewport"`, `stretch/aspect="keep"` (letterbox, so every player sees the same room framing). These are set explicitly; 4.7 changed the defaults for new projects to `canvas_items` and `expand`.
- `rendering/textures/canvas_textures/default_texture_filter=0` (nearest); 2D transform and vertex snap to pixel on.
- **Scaling**: fractional is the default on Web and touch devices; integer is the default on desktop. A "Pixel-perfect scaling" setting in `profile.json` overrides either.

Why fractional in the browser: a 1366x768 laptop gives a browser canvas near 1366x650, where integer scaling is 1x and fills a quarter of the screen; a 1920x1080 monitor gives roughly 1920x970, where integer is 2x and fills under half. Fractional fills the height at 1.8x and 2.7x. The cost is uneven pixel widths (some source pixels are one screen pixel wider), mild at scales above 2. Browser fullscreen on 1080p is exactly 3x, so fractional and integer match there. Desktop windows open at 1280x720 (2x) and fullscreen at 1080p, 1440p or 4K are whole multiples, so integer costs nothing there.

### Implementation Guidelines
- Settings code must apply the scale mode at boot from `OS.has_feature("web")`, touchscreen availability and the profile override.
- Code must never assume a renderer feature absent from Compatibility (no compute, no Forward+ only effects).
- Nothing may require threads on Web; `load_threaded_request` callers must tolerate it completing synchronously.

## Alternatives Considered
- **Integer everywhere**: crisp pixels, but wastes half the screen in common browser windows. Rejected for Web.
- **Threaded Web build with a COOP/COEP service worker shim**: better audio latency; fragile on Pages, breaks some embeds and iOS. Rejected.
- **`canvas_items` stretch**: smoother text and sub-pixel motion, but sprites at fractional scales blur or shimmer and the pixel look drifts. Rejected.
- **Forward+ on desktop**: nicer lighting, two renderers to test. Rejected.

## Consequences
- Positive: one renderer and one look; no hosting headers; pixel grid stays coherent because the scene is drawn at 640x360.
- Negative: slight pixel unevenness in windowed browsers; UI text is drawn at 640x360 too, so fonts must be pixel fonts sized for it.

## Risks
- Single-threaded Web audio may crackle under load. Mitigation: keep the audio bus effects light; test on a low-end phone.

## GDD Requirements Addressed
Foundational, no GDD requirement. Enables every on-screen system and the browser target in `design/game-brief.md`.

## Validation Criteria
Web build served from a static host with no custom headers boots, plays a room and saves; screenshots at 1366x650 and 1920x1080 retained in `production/qa/evidence/`.

## Engine Verification Notes
- Confirmed in the reference: Compatibility is OpenGL 3.3 / WebGL 2 (`modules/rendering.md`); 4.7 new-project stretch defaults `canvas_items` / `expand` (`breaking-changes.md`).
- Observed working on the pin in the prototype's `project.godot`: `stretch/mode="viewport"`, `scale_mode="fractional"`, `default_texture_filter=0`, `gl_compatibility`.
- Unverified (not in the reference): the export preset key `variant/thread_support`; setting names `rendering/2d/snap/snap_2d_transforms_to_pixel` and `snap_2d_vertices_to_pixel`; runtime `Window.content_scale_stretch` with `CONTENT_SCALE_STRETCH_INTEGER`; Web audio behaviour without threads.
