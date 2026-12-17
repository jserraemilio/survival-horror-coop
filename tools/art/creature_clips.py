"""Pose samples for the infected civilian. Combat clips are driven by host phase."""

from survivor_clips import Clip


CLIPS = {
    "idle": Clip("Zombie_Idle_Loop", 8, 6.0, True),
    "walk": Clip("Zombie_Walk_Fwd_Loop", 12, 12.0, True),
    "windup": Clip("Zombie_Scratch", 10, 17.0),
    "swing": Clip("Zombie_Scratch", 5, 30.0),
    "recovery": Clip("Zombie_Scratch", 12, 16.0),
    "hurt": Clip("Hit_Chest", 6, 27.0),
    "death": Clip("Death01", 14, 12.0),
}

# The raised right arm is held near the end of preparation. The first active
# pose crosses into the target's space when the host can first apply damage.
SCRATCH_SAMPLES = {
    "windup": (0.0, .045, .09, .14, .19, .23, .27, .29, .30, .32),
    "swing": (.352, .367, .385, .412, .46),
    "recovery": (.49, .53, .58, .63, .68, .73, .78, .82, .87, .92, .97, 1.0),
}
DEATH_SAMPLES = (0, .065, .13, .20, .27, .34, .41, .47, .52, .57, .64, .72, .85, 1.0)
