extends Node


var selected_group_ids = []
var selected_flashcards_ids = []
var selection_mode = false

var move_mode = false

var items_to_move = {
	"groups": [],
	"flashcards": []
}

var move_in_progress = false


func clear_selection():
	selected_group_ids.clear()
	selected_flashcards_ids.clear()
	selection_mode = false
	

func select_group(id):
	if not selected_group_ids.has(id):
		selected_group_ids.append(id)


func deselect_group(id):
	if selected_group_ids.has(id):
		selected_group_ids.erase(id)
	if selected_group_ids.empty():
		selection_mode = false



func select_flashcard(id):
	if not selected_flashcards_ids.has(id):
		selected_flashcards_ids.append(id)


func deselect_flashcard(id):
	if selected_flashcards_ids.has(id):
		selected_flashcards_ids.erase(id)
	if selected_flashcards_ids.empty():
		selection_mode = false


func begin_move():
	move_mode = true
	items_to_move["groups"].clear()
	items_to_move["flashcards"].clear()



func end_move():
	move_mode = false
	items_to_move["groups"] = []
	items_to_move["flashcards"] = []


func capture_selected_items():
	items_to_move["groups"].clear()
	items_to_move["flashcards"].clear()
	
	for id in selected_group_ids:
		items_to_move["groups"].append(id)
	
	for id in selected_flashcards_ids:
		for group_id in DataManager.groups_data:
			var group = DataManager.groups_data[group_id]
			if group.has("flashcards"):
				for card in group["flashcards"]:
					if str(card.get("id", "")) == str(id):
						var card_copy = {}
						for key in card.keys():
							card_copy[key] = card[key]
						card_copy["group_id"] = group_id
						items_to_move["flashcards"].append(card_copy)
						break










