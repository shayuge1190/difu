class_name LoopRules
extends RefCounted
## 轮回点规则的唯一来源。
##
## 原稿明确的规则写成常量。原稿没有定义的规则标记为 PROVISIONAL：
## 这些是暂定的工程默认值，已登记在 docs/story/OPEN_QUESTIONS.md，等作者确认后只需改这里。

## 原稿：每通关完整一周目给 3 点轮回点。
const POINTS_PER_PLAYTHROUGH := 3

## PROVISIONAL：未用完的轮回点是否带入下一周目。暂定带入（原稿"三周目刷完、第四周目全部解锁"的节奏需要累积）。
const CARRY_OVER_UNUSED_POINTS := true

## PROVISIONAL：已花点解锁的隐藏内容，在之后的周目是否不再扣点。暂定永久解锁、不重复扣点。
const UNLOCK_IS_PERMANENT := true

## PROVISIONAL：哪一章结束算"通关完整一周目"。暂定为本次开发范围的最后一章。
const FINAL_CHAPTER_ID := "ch07"
