extends Node

var loaded_cards = []
var current_cards = []
var current_mode = ""
var current_selection = "All"

var current_order = "DFS"

var current_multiple_choice_type: String = "AllTypes"

var selected_multiple_choice_type = "WordToMeaning"

var matched_cards_selected = false


var selected_card_count: int = 2
var use_all_matched_cards = false

var practice_mode = "DFS"


var hide_all_letters = false
var show_first_letter = false




var practice_end_texts = [
	"Congratulations",
	"Keep it up",
	"Well done"
]


func get_random_practice_text() -> String:
	randomize()
	return practice_end_texts[randi() % practice_end_texts.size()]



func load_selected_cards(selection_type):
	current_selection = selection_type
	current_cards.clear()
	
	match selection_type:
		"All":
			current_cards = DataManager.get_all_cards()
		"CheckedGroups":
			current_cards = DataManager.get_checked_groups_cards()
	print("Loaded ", current_cards.size(), " cards for ", selection_type)
	
	for card in current_cards:
		if not card.has("data"):
			card["data"] = card.duplicate(true)
	
	order_cards(current_order)
	
	return current_cards


func refresh_checked_cards():
	if current_selection == "CheckedGroups":
		load_checked_groups_cards()


func load_all_cards():
	loaded_cards = []
	for group_id in DataManager.groups_data:
		var group = DataManager.find_group_by_id(group_id)
		if group and group.get("checked", false) and group.has("flashcards"):
			for card in group["flashcards"]:
				var card_copy = card.duplicate(true)
				card_copy["group_id"] = group_id
				loaded_cards.append(card_copy)
	current_cards = loaded_cards.duplicate(true)


func load_checked_groups_cards():
	loaded_cards = DataManager.get_checked_groups_cards()


func get_current_cards():
	print("==== Debug: PracticeManager.current_cards =====")
	for card in current_cards:
		print("Card ID: ", card.get("id", "N/A"))
		print("Fields: ", card.keys())
		print("========================================")
	return current_cards



func _on_group_checked_changed():
	if current_selection == "CheckedGroups":
		load_checked_groups_cards()



func order_cards(order_type: String, count: int = -1):
	current_order = order_type
	if order_type == "Random":
		randomize()
		current_cards.shuffle()
		if count > 0:
			current_cards = current_cards.slice(0, count)








