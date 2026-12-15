"""Guardrail events from the phone (plan item 9, eng review D1).

One route takes every uploaded event: flags, choices, morning answers, weekly pain
answers with their OSTRC codes, the injury answer, backtest answers, week counts,
consent, completed workouts, what became of each planned workout, and "usually" answers.
Each type is a strict model: an unknown field is
refused, so a pain location or a calendar title can never be stored by mistake.
"""
from __future__ import annotations

from datetime import date, datetime
from typing import Annotated, Literal, Optional, Union

from pydantic import BaseModel, ConfigDict, Field, model_validator


class _Event(BaseModel):
    model_config = ConfigDict(extra="forbid")
    id: str = Field(min_length=8, max_length=64, pattern=r"^[A-Za-z0-9_.:-]+$")
    at: datetime


class FlagEvent(_Event):
    type: Literal["flag"]
    kind: Literal["spike", "returnSpike", "sore", "tired", "body", "load"]
    unit: Literal["km", "minutes"]
    planned: float = Field(ge=0, le=1000)
    suggested: float = Field(ge=0, le=1000)
    longest30: Optional[float] = Field(default=None, ge=0, le=1000)
    injuryAdjusted: bool = False
    runDay: date
    # The run's hashed key, matching its choice events (the coach page joins them).
    run: Optional[str] = Field(default=None, pattern=r"^swap-[0-9a-f]{12}$")


class ChoiceEvent(_Event):
    type: Literal["choice"]
    choice: Literal["accept", "keep", "undo"]
    kind: Literal["spike", "returnSpike", "sore", "tired", "body", "load"]
    run: str = Field(pattern=r"^swap-[0-9a-f]{12}$")   # the run's hashed key, never its title
    runDay: date


class CheckInEvent(_Event):
    type: Literal["check_in"]
    answer: Literal["fresh", "tired", "sore"]
    runDay: date


class PainEvent(_Event):
    type: Literal["pain"]
    answer: Literal["no", "aLittle", "yes", "noAnswer"]
    ostrc: Optional[list[Annotated[int, Field(ge=0, le=4)]]] = Field(default=None, min_length=4, max_length=4)
    weekStart: date


class InjuryEvent(_Event):
    type: Literal["injury"]
    injured: bool
    monthsAgo: Optional[int] = Field(default=None, ge=0, le=12)


class BacktestAnswerEvent(_Event):
    type: Literal["backtest_answer"]
    answer: Literal["yes", "no", "dontKnow"]
    flagged: bool
    jumpPercent: int = Field(ge=-100, le=1000, multiple_of=5)
    monthsAgo: int = Field(ge=0, le=13)


class RangeWeekEvent(_Event):
    type: Literal["range_week"]
    weekStart: date
    daysCounted: int = Field(ge=0, le=7)
    daysInRange: int = Field(ge=0, le=7)
    swaps: int = Field(ge=0, le=50)
    comebacks: int = Field(ge=0, le=50)


class ConsentEvent(_Event):
    type: Literal["consent"]
    uploads: Literal[True]          # a "no" never leaves the phone
    research: bool
    version: int = Field(ge=1)


class WorkoutCompletedEvent(_Event):
    type: Literal["workout_completed"]
    activityType: str = Field(max_length=40)
    minutes: int = Field(ge=0, le=1440)


class MissEvent(_Event):
    """A planned workout with no matching workout by 30 minutes after it ended (range plan item 12)."""
    type: Literal["miss"]
    activityType: str = Field(max_length=40)
    minutes: int = Field(ge=0, le=1440)


class ComebackEvent(_Event):
    """The push's comeback (item 16): offered, undone or completed. Kind, length and points only."""
    type: Literal["comeback"]
    action: Literal["offered", "undone", "completed"]
    activityType: str = Field(max_length=40)
    minutes: int = Field(ge=0, le=1440)
    points: Optional[int] = Field(default=None, ge=0, le=1000)


# Who changed a planned workout: something the person taught Evergreen, the person, or a calendar conflict.
ChangedBy = Literal["learned", "person", "calendar"]
EffortWord = Literal["easy", "moderate", "hard"]


class PlannedEvent(_Event):
    """One of Evergreen's own planned workouts and what became of it (docs/designs/evergreen-outcomes-recording.md):
    the plan's hour and length, the last ones, who changed what, and the outcome. Hours, never times."""
    type: Literal["planned"]
    day: date
    activityType: str = Field(max_length=40)
    newDay: Optional[date] = None   # only when it moved to another day
    plannedHour: int = Field(ge=0, le=23)
    plannedMinutes: int = Field(ge=0, le=1440)
    hour: int = Field(ge=0, le=23)
    minutes: int = Field(ge=0, le=1440)
    timeBy: Optional[ChangedBy] = None
    lengthBy: Optional[ChangedBy] = None
    easeBy: Optional[ChangedBy] = None
    skipBy: Optional[ChangedBy] = None
    putBack: bool = False           # the person put back a change Evergreen had learned
    guess: Optional[EffortWord] = None
    outcome: Literal["done", "missed", "skipped", "unknown"]    # unknown: the phone has never read a workout
    didActivityType: Optional[str] = Field(default=None, max_length=40)
    didMinutes: Optional[int] = Field(default=None, ge=0, le=1440)
    felt: Optional[EffortWord] = None       # the person's own rating, never Apple's estimate

    @model_validator(mode="after")
    def only_a_done_workout_was_felt(self):
        if self.outcome != "done" and (self.didActivityType, self.didMinutes, self.felt) != (None, None, None):
            raise ValueError("didActivityType, didMinutes and felt come only with a done workout")
        return self


class UsualEvent(_Event):
    """A "usually" answer given or taken back. What the person picked isn't here: the planned rows show it."""
    type: Literal["usual"]
    action: Literal["said", "forgot"]
    about: Literal["time", "length", "easy", "off"]
    reason: Literal["too_early", "too_late", "too_long", "too_hard", "not_today"]
    activityType: Optional[str] = Field(default=None, max_length=40)    # a usual time covers the hour, whatever the activity
    weekday: int = Field(ge=1, le=7)        # 1 is Monday
    hour: int = Field(ge=0, le=23)


Event = Annotated[Union[FlagEvent, ChoiceEvent, CheckInEvent, PainEvent, InjuryEvent, BacktestAnswerEvent,
                        RangeWeekEvent, ConsentEvent, WorkoutCompletedEvent, MissEvent, ComebackEvent,
                        PlannedEvent, UsualEvent],
                  Field(discriminator="type")]

# The types that update in place, where the newest upload wins: a week's counts change until
# Tuesday night (eng re-run outside voice #2), and a planned workout's outcome for 3 days.
UPSERT_TYPES = {"range_week", "planned"}


class EventsRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")
    events: list[Event] = Field(min_length=1, max_length=500)
