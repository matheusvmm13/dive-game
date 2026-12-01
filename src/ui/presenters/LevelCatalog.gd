class_name LevelCatalog
extends RefCounted

## Where authored levels live, and the hand-off from "play this scene" (F6 on a level
## scene, or `--level=res://...`) to the Lesson 1 shell that actually plays it.

const LESSON_1_PATH := "res://assets/levels/lesson_1.tscn"

## Set by LevelScene when a level scene is run on its own; consumed by TutorialLesson1.
static var preview_path: String = ""


## Lesson `n`'s authored level, or null when it still comes from TutorialCampaign.
static func lesson(lesson_number: int) -> LevelData:
	if lesson_number != 1:
		return null
	return LevelReader.read_scene_path(LESSON_1_PATH)


static func take_preview() -> String:
	var path := preview_path
	preview_path = ""
	return path
