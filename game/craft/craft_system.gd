class_name CraftSystem
extends Object

## 제작 규칙 (정적 클래스). 레시피는 "recipe" 카테고리 엔티티다.
## station: "hand" = 어디서나 제작 가능, "workbench" = 작업대 근처에서만.


## 해당 제작대에서 만들 수 있는 레시피. hand 레시피는 어디서나 포함된다.
static func recipes_available(station: String) -> Array[DataEntity]:
	var result: Array[DataEntity] = []
	for recipe: DataEntity in GameDB.get_entities_with_category("recipe"):
		var recipe_station := str(recipe.get_value("station"))
		if recipe_station == "hand" or recipe_station == station:
			result.append(recipe)
	return result


static func ingredients_of(recipe: DataEntity) -> Array[ItemRequirement]:
	return ItemRequirement.parse_list(str(recipe.get_value("ingredients")))


static func result_of(recipe: DataEntity) -> DataEntity:
	return GameDB.get_entity(StringName(str(recipe.get_value("result_item"))))


static func result_count(recipe: DataEntity) -> int:
	var count: Variant = recipe.get_value("result_count")
	return maxi(1, count) if count is int else 1


static func can_craft(recipe: DataEntity) -> bool:
	return result_of(recipe) != null and ItemRequirement.has_all(ingredients_of(recipe))


static func craft(recipe: DataEntity) -> bool:
	if not can_craft(recipe):
		return false
	ItemRequirement.consume_all(ingredients_of(recipe))
	Items.give_item(result_of(recipe).id, result_count(recipe))
	return true
