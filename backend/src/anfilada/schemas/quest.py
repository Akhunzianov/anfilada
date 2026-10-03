from anfilada.schemas.common import ApiModel


class SolvedQuestsResponse(ApiModel):
    quest_ids: list[str]
