extends Node

## Параметры уровня считаются формулой — файла с уровнями больше нет.
## Уровни БЕСКОНЕЧНЫЕ: сложность растёт, но упирается в потолки, иначе
## на сотом уровне полка была бы сплошной стеной из предметов, а мыши
## шли бы быстрее, чем кот успевает отойти.
##
##   мышей на уровень   = 12 + 3*(N-1)
##   предметов на полке = 1 + (N-1), не больше MAX_ITEMS_PER_SHELF
##   интервал появления = от 1.6 с к 1.0 с (цель «мышь на полку в секунду»),
##                        пол MIN_SPAWN_INTERVAL
##   одновременно в воздухе = 1 + level/10 (1-9 — один, 10-19 — два, ...)

const START_MICE := 12
const MICE_STEP := 3
const START_ITEMS := 1
const ITEMS_STEP := 1
const MAX_ITEMS_PER_SHELF := 6

## Сколько предметов может лететь ОДНОВРЕМЕННО. Растёт блоками по десять
## уровней — той же разбивкой, что фоны: 1-9, 10-19, 20-29. Предметов на
## полках при этом больше, и какой именно столкнут — дело случая.
const FALLING_BLOCK := 10

const START_INTERVAL := 1.6
const INTERVAL_STEP := 0.06
const TARGET_INTERVAL := 1.0
const MIN_SPAWN_INTERVAL := 0.7


func mice_for_level(level_id: int) -> int:
	return START_MICE + MICE_STEP * maxi(0, level_id - 1)


func items_per_shelf_for_level(level_id: int) -> int:
	return mini(MAX_ITEMS_PER_SHELF, START_ITEMS + ITEMS_STEP * maxi(0, level_id - 1))


## К десятому уровню выходим на «мышь на полку в секунду», дальше чуть
## быстрее, но не бесконечно.
func spawn_interval_for_level(level_id: int) -> float:
	var v := START_INTERVAL - INTERVAL_STEP * float(maxi(0, level_id - 1))
	return maxf(MIN_SPAWN_INTERVAL, v)


func max_falling_for_level(level_id: int) -> int:
	return 1 + int(maxi(1, level_id) / FALLING_BLOCK)


func has_level(level_id: int) -> bool:
	return level_id >= 1
