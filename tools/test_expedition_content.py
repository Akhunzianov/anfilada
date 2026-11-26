import json
from copy import deepcopy

from validate_content import CONTENT, Report, check_expeditions


def catalogue():
    return json.loads((CONTENT / "expeditions/catalogue.json").read_text(encoding="utf-8"))


def test_expedition_catalogue_is_bilingual_sourced_and_referenced():
    report = Report()
    check_expeditions(catalogue(), "expeditions", report)
    assert not report.errors


def test_reference_case_has_reasoning_steps_and_distinct_wrong_answer_feedback():
    content = catalogue()
    ids = content['cases'][0]['tasks']['museum']
    for task in content['tasks']:
        if task['id'] not in ids:
            continue
        for question in task['questions']:
            assert len(question['coaching_steps']) == 2
            for step in question['coaching_steps']:
                assert set(step) == {'ru', 'en'}
            correct = set(question.get('answers', [question.get('answer')]))
            wrong = {str(index) for index in range(len(question['options'])) if index not in correct}
            assert set(question['response_hints']) == wrong
            assert len({value['en'] for value in question['response_hints'].values()}) == len(wrong)


def test_invalid_coaching_and_duplicate_day_milestones_are_rejected():
    content = deepcopy(catalogue())
    task = next(task for task in content['tasks'] if 'coaching_steps' in task)
    task['coaching_steps'] = [{'ru': 'Подсказка'}]
    content['game']['active_day_milestones'] = [
        {'days': 3, 'xp': 30, 'coins': 8}, {'days': 3, 'xp': 70, 'coins': -1}]
    report = Report()
    check_expeditions(content, 'expeditions', report)
    assert len(report.errors) == 3


def test_museum_tasks_cannot_show_paintings_or_point_to_unknown_rooms():
    content = deepcopy(catalogue())
    content["tasks"][0]["picture"] = "answer.jpg"
    content["tasks"][1]["room"] = "999"
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 2


def test_bad_battle_answers_and_missing_translations_are_rejected():
    content = deepcopy(catalogue())
    task = next(task for task in content["tasks"] if task["kind"] == "duel")
    task["questions"][0]["answer"] = 99
    del content["routes"][0]["title"]["ru"]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 2


def test_museum_tasks_require_sourced_answerable_questions_not_checklists():
    content = deepcopy(catalogue())
    task = content["tasks"][0]
    task.pop("questions", None)
    task["actions"] = [{"ru": "Я сделал", "en": "I did it"}]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert report.errors


def test_new_puzzles_reject_duplicate_solutions_missing_images_and_bad_targets():
    content = deepcopy(catalogue())
    matching = next(task for task in content["tasks"] if task["kind"] == "match")
    matching["solution"] = [0, 0, 0]
    hunt = next(task for task in content["tasks"] if task["kind"] == "inspect")
    hunt["targets"][0]["rect"] = [0, 0, 2, 1]
    evidence = next(task for task in content["tasks"] if task["kind"] == "evidence")
    evidence["questions"][0]["answers"] = [0, 0]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 3


def test_notebook_unlocks_and_crops_must_resolve():
    content = deepcopy(catalogue())
    content["discoveries"][0]["unlocks"] = ["made-up"]
    content["discoveries"][1]["rect"] = [-1, 0, 1, 1]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 2


def test_playful_copies_are_home_only_and_cannot_reference_fake_art():
    content = deepcopy(catalogue())
    task = next(task for task in content["tasks"] if task["kind"] == "difference")
    task["mode"] = "museum"
    task["picture_quest_id"] = "made-up"
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert report.errors


def test_guidance_and_reactions_require_both_languages():
    content = deepcopy(catalogue())
    task = next(task for task in content["tasks"] if "wayfinding" in task)
    del task["wayfinding"]["en"]
    del content["detour_story"]["title"]["ru"]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 2


def test_every_level_has_a_sourced_bilingual_fact():
    content = catalogue()
    facts = {fact["id"]: fact for fact in content["facts"]}
    assert len(facts) == len(content["facts"])
    for task in content["tasks"]:
        fact = facts[task["fact_id"]]
        assert fact["source_url"].startswith("https://")
        for field in ["title", "text", "source_title"]:
            assert set(fact[field]) == {"ru", "en"}
            assert all(value.strip() for value in fact[field].values())


def test_missing_fact_sources_translations_and_task_references_are_rejected():
    content = deepcopy(catalogue())
    content["facts"][0]["source_url"] = ""
    del content["facts"][1]["text"]["en"]
    content["tasks"][0]["fact_id"] = "unrelated-made-up-fact"
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) == 3


def test_friend_codes_do_not_reveal_task_ids_and_are_unique():
    content = catalogue()
    codes = [
        task["challenge_code"] for task in content["tasks"] if "challenge_code" in task
    ]
    assert codes and len(codes) == len(set(codes))
    assert all(len(code) == 10 and code.isalnum() for code in codes)
    assert all(code not in {task["id"] for task in content["tasks"]} for code in codes)
    content["tasks"][0]["challenge_code"] = codes[0]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert report.errors


def test_adaptive_hints_reject_correct_or_unknown_choices_and_missing_language():
    content = deepcopy(catalogue())
    task = next(t for t in content["tasks"] if t["id"] == "postcard-museum-portrait")
    question = task["questions"][0]
    question["response_hints"] = {
        str(question["answer"]): {"ru": "Ответ", "en": "Answer"},
        "99": {"ru": "Далеко", "en": "Far away"},
        "0": {"en": "Missing translation"},
    }
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert report.errors


def test_case_reveal_needs_all_connections_and_a_known_credited_artwork():
    content = deepcopy(catalogue())
    case = content["cases"][0]
    del case["connections"]["portrait"]
    case["reveal_picture_quest_id"] = "unknown-artwork"
    del case["reveal_caption"]["ru"]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert len(report.errors) >= 3


def test_destination_landmarks_and_label_instructions_need_both_languages():
    content = deepcopy(catalogue())
    task = next(t for t in content["tasks"] if t["id"] == "postcard-museum-portrait")
    del task["arrival"]["find"]["ru"]
    report = Report()
    check_expeditions(content, "expeditions", report)
    assert report.errors
