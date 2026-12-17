"""Shared source clips and frame counts for the survivor's Blender actions."""

from typing import NamedTuple


class Clip(NamedTuple):
    source: str
    frames: int
    fps: float
    loop: bool = False


CLIPS = {
    "idle": Clip("Idle_Loop", 4, 3.0, True),
    "walk": Clip("Walk_Loop", 8, 8.0, True),
    "aim": Clip("Pistol_Aim_Neutral", 4, 4.0, True),
    "aim_walk": Clip("Walk_Loop", 8, 8.0, True),
    "shoot": Clip("Pistol_Shoot", 6, 24.0),
    "shoot_walk": Clip("Pistol_Shoot", 6, 24.0),
    "reload": Clip("Pistol_Reload", 14, 7.0),
    "reload_walk": Clip("Pistol_Reload", 14, 7.0),
    "hurt": Clip("Hit_Chest", 5, 18.0),
    "interact": Clip("Interact", 5, 15.0),
    "pickup": Clip("PickUp_Table", 6, 16.0),
    "death": Clip("Death01", 10, 9.0),
    "down": Clip("Fixing_Kneeling", 7, 13.0),
    "aid": Clip("Fixing_Kneeling", 11, 12.0),
    "down_death": Clip("Death01", 8, 12.0),
}
