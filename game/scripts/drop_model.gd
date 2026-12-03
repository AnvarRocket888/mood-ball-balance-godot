class_name DropModel

## Награды корзин и путь шара.

const REWARDS := [15, 8, 4, 2, 1, 2, 4, 8, 15]


static func path(rng: RandomNumberGenerator, rows: int = 8) -> Array[int]:
	var out: Array[int] = []
	for i in rows:
		out.append(rng.randi_range(0, 1))
	return out


static func bin_for(steps: Array) -> int:
	var count := 0
	for step in steps:
		if int(step) == 1:
			count += 1
	return count


static func reward_for(bin_index: int) -> int:
	return REWARDS[clampi(bin_index, 0, REWARDS.size() - 1)]
