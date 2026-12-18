class_name SurvivalConfig
extends Resource

@export var width: int = 30
@export var height: int = 30
@export var agents_count: int = 8
@export var food_count: int = 50
@export var max_health: int = 100
@export var start_health: int = 100
@export var max_energy: int = 100
@export var start_energy: int = 60
@export var vision_radius: int = 4
@export var max_ticks: int = 500
@export var base_energy_cost: int = 1
@export var move_energy_cost: int = 2
@export var food_energy: int = 25
@export var starvation_damage: int = 2
@export var attack_damage: int = 10
@export var wall_density: float = 0.12


func validate() -> Array[String]:
	var errors: Array[String] = []
	if width <= 0 or height <= 0:
		errors.append("Размер поля должен быть положительным")
	if width * height <= agents_count + food_count:
		errors.append("На поле не хватает клеток для персонажей и еды")
	if vision_radius < 0 or max_ticks <= 0:
		errors.append("Некорректный радиус зрения или лимит ходов")
	if agents_count <= 0:
		errors.append("Количество персонажей должно быть положительным")
	if start_health <= 0 or max_health <= 0 or start_health > max_health:
		errors.append("Некорректные параметры здоровья")
	if max_energy <= 0 or start_energy < 0 or start_energy > max_energy:
		errors.append("Некорректные параметры энергии")
	if wall_density < 0.0 or wall_density >= 1.0:
		errors.append("Плотность стен должна быть в диапазоне [0, 1)")
	if base_energy_cost < 0 or move_energy_cost < 0 or food_energy < 0:
		errors.append("Стоимость действий не может быть отрицательной")
	if starvation_damage < 0 or attack_damage < 0:
		errors.append("Урон не может быть отрицательным")
	return errors
