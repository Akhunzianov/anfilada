from pydantic import BaseModel


class LeaderboardEntry(BaseModel):
    rank: int
    display_name: str
    xp: int
    is_self: bool


class LeaderboardResponse(BaseModel):
    entries: list[LeaderboardEntry]
    own: LeaderboardEntry
