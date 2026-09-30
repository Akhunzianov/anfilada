import random

from fastapi import APIRouter
from sqlalchemy import select

from sainprpg.api.deps import CurrentUser, LocaleDep, SessionDep
from sainprpg.core.errors import NotFoundError
from sainprpg.models.content import CheckinQuestion, Course
from sainprpg.schemas.content import (
    CheckinQuestionResponse,
    CourseDetail,
    CourseSummary,
    HallResponse,
)
from sainprpg.services import visit

router = APIRouter(prefix="/courses", tags=["courses"])


@router.get("", response_model=list[CourseSummary])
def list_courses(
    session: SessionDep, locale: LocaleDep, place: str | None = None
) -> list[CourseSummary]:
    stmt = select(Course)
    if place is not None:
        stmt = stmt.where(Course.place == place)
    return [
        CourseSummary(
            slug=c.slug,
            place=c.place,
            title=c.title_ru if locale == "ru" else c.title_en,
            summary=c.summary_ru if locale == "ru" else c.summary_en,
            estimated_minutes=c.estimated_minutes,
            hall_count=len(c.halls),
        )
        for c in session.scalars(stmt)
    ]


@router.get("/{slug}", response_model=CourseDetail)
def get_course(
    slug: str, user: CurrentUser, session: SessionDep, locale: LocaleDep
) -> CourseDetail:
    """Returns the whole course including every hall, because the app downloads a course
    in one request and then works offline from its local copy. See ADR 0002."""
    course = session.get(Course, slug)
    if course is None:
        raise NotFoundError(f"Unknown course: {slug}")
    visited = visit.visited_hall_slugs(session, user.id)
    return CourseDetail(
        slug=course.slug,
        place=course.place,
        title=course.title_ru if locale == "ru" else course.title_en,
        summary=course.summary_ru if locale == "ru" else course.summary_en,
        estimated_minutes=course.estimated_minutes,
        halls=[
            HallResponse(
                slug=h.slug,
                number=h.number,
                position=h.position,
                title=h.title_ru if locale == "ru" else h.title_en,
                blurb=h.blurb_ru if locale == "ru" else h.blurb_en,
                panorama_url=h.panorama_url,
                source_url=h.source_url,
                visited=h.slug in visited,
            )
            for h in course.halls
        ],
    )


@router.get("/halls/{hall_slug}/checkin-question", response_model=CheckinQuestionResponse)
def get_checkin_question(
    hall_slug: str, session: SessionDep, locale: LocaleDep
) -> CheckinQuestionResponse:
    """One of the hall's proof-of-presence questions, chosen at random so a repeat
    visitor is not asked the same thing twice. The answer is never sent to the client."""
    questions = list(
        session.scalars(select(CheckinQuestion).where(CheckinQuestion.hall_slug == hall_slug))
    )
    if not questions:
        raise NotFoundError(f"No check-in questions for hall {hall_slug}")
    q = random.choice(questions)
    return CheckinQuestionResponse(id=q.id, prompt=q.prompt_ru if locale == "ru" else q.prompt_en)
