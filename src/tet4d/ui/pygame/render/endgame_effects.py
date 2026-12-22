"""Draw endgame overlays after the view has projected the geometry."""

from __future__ import annotations

import pygame

from tet4d.engine.runtime.project_config import (
    project_constant_color,
    project_constant_int,
)
from tet4d.ui.pygame.endgame_animation import EndgameAnimationState, rupture_flash_alpha

Point = tuple[int, int]
Color = tuple[int, int, int]
_FLASH = project_constant_color(("endgame", "rupture_flash"), (190, 225, 255))
_SHADOW = project_constant_int(
    ("endgame_overlay", "grid_shadow_alpha"), 210, min_value=0, max_value=255
)
_STROKE = project_constant_int(
    ("endgame_overlay", "grid_stroke_alpha"), 250, min_value=0, max_value=255
)
_SHELL = project_constant_int(
    ("endgame_overlay", "shell_alpha"), 245, min_value=0, max_value=255
)


def draw_rupture_flash(
    overlay: pygame.Surface,
    rect: pygame.Rect,
    animation: EndgameAnimationState,
    *,
    radius: int,
) -> None:
    alpha = rupture_flash_alpha(
        elapsed_ms=float(animation.elapsed_ms), tuning=animation.tuning
    )
    if alpha <= 0.0:
        return
    pygame.draw.rect(
        overlay,
        (*_FLASH, max(0, min(255, round(255 * alpha)))),
        rect,
        border_radius=radius,
    )


def draw_grid_break(
    overlay: pygame.Surface,
    start: Point,
    end: Point,
    color: Color,
    alpha: float,
    width: float,
) -> None:
    shadow = max(0, min(_SHADOW, round(_SHADOW * alpha)))
    stroke = max(0, min(255, round(_STROKE * alpha)))
    pygame.draw.line(
        overlay, (0, 0, 0, shadow), start, end, max(1, round(float(width)))
    )
    pygame.draw.line(overlay, (*color, stroke), start, end, 1)


def draw_shell_fragment(
    overlay: pygame.Surface,
    start: Point,
    end: Point,
    color: Color,
    alpha: float,
    width: int,
) -> None:
    opacity = max(0, min(255, round(_SHELL * alpha)))
    pygame.draw.line(overlay, (*color, opacity), start, end, width)
