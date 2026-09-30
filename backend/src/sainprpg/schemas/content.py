from sainprpg.schemas.common import ApiModel


class HallResponse(ApiModel):
    slug: str
    number: str
    position: int
    title: str
    blurb: str
    panorama_url: str | None
    source_url: str
    visited: bool


class CourseSummary(ApiModel):
    slug: str
    place: str
    title: str
    summary: str
    estimated_minutes: int
    hall_count: int


class CourseDetail(ApiModel):
    slug: str
    place: str
    title: str
    summary: str
    estimated_minutes: int
    halls: list[HallResponse]


class CheckinQuestionResponse(ApiModel):
    id: int
    prompt: str
