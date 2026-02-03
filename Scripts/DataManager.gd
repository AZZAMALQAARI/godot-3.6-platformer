extends Node


var groups_data = {}
var language_files_data = {}


func save_groups_data():
	var file = File.new()
	file.open("user://groups_data.json", File.WRITE)
	
	for group_id in groups_data:
		var group = groups_data[group_id]
		if group.has("checked"):
			group["checked"] = bool(group["checked"])
	
	var data_to_save = {
		"groups_data": groups_data,
		"language_files_data": language_files_data
	}
	
	file.store_string(to_json(data_to_save))
	file.close()
#	print("Data saved successfully:", data_to_save)



func load_groups_data():
	var file = File.new()
	if file.file_exists("user://groups_data.json"):
		file.open("user://groups_data.json", File.READ)
		
		var loaded_data = parse_json(file.get_as_text())
		file.close()
		
		if loaded_data:
			groups_data = loaded_data.get("groups_data", {})
			for group_id in groups_data:
				var group = groups_data[group_id]
				group["checked"] = group.get("checked", false)
		
		if loaded_data == null:
			groups_data = {}
			language_files_data = {}
#			print("Loaded data is invalid. Initializing empty data.")
		else:
			language_files_data = loaded_data.get("language_files_data", {})
			
			for group_id in groups_data.keys():
				var group = groups_data[group_id]
				if group.has("parent_id") and group["parent_id"] != "":
					var parent_id = group["parent_id"]
					if groups_data.has(parent_id):
						if not groups_data[parent_id].has("subgroups"):
							groups_data[parent_id]["subgroups"] = []
						var already_added = false
						for sub in groups_data[parent_id]["subgroups"]:
							already_added = true
							break
						if not already_added:
							groups_data[parent_id]["subgroups"].append(group)
			
#			print("Final groups_data after processing: ", groups_data)
	else:
		groups_data = {}
		language_files_data = {}
		print("No data file found. Initializing empty group_data.")
#	print("Loaded group data: ", groups_data)


func rebuild_hierarchy():
	var new_structure = {}
	
	for group_id in groups_data.keys():
		var group = groups_data[group_id]
		if not group.has("parent_id"):
			new_structure[group_id] = group
		else:
			var parent_id = group["parent_id"]
			if groups_data.has(parent_id):
				if not groups_data[parent_id].has("subgroups"):
					groups_data[parent_id]["subgroups"] = []
				groups_data[parent_id]["subgroups"].append(group)
	
	groups_data = new_structure
#	print("Hierarchy rebuilt successfully.")


func delete_group(group_id):
#	print("Data before deletion:", groups_data)
	
	var parent_found = false
	for parent_id in groups_data.keys():
		if parent_id == group_id:
			_recursive_delete(groups_data[parent_id])
			groups_data.erase(parent_id)
			parent_found = true
			break
		parent_found = _recursive_delete_subgroup(groups_data[parent_id], group_id) or parent_found
	
	if groups_data.has(group_id):
		groups_data.erase(group_id)
		parent_found = true
	
	if parent_found:
		save_groups_data()
#		print("Data after deletion:", groups_data)
#	else:
#		print("Group ID not found:", group_id)
	
	save_groups_data()


func _recursive_delete(group_data):
	if "subgroups" in group_data:
		for subgroup in group_data["subgroups"]:
			_recursive_delete(subgroup)
			if groups_data.has(subgroup["id"]):
				groups_data.erase(subgroup["id"])
	if "flashcards" in group_data:
		group_data["flashcards"].clear()


func _recursive_delete_subgroup(parent_group, group_id):
	if not parent_group.has("subgroups"):
		return false
	
	var subgroups = parent_group["subgroups"]
	for i in range(subgroups.size()):
		if subgroups[i]["id"] == group_id:
			subgroups.remove(i)
			parent_group["subgroups"] = subgroups
			return true
		else:
			if _recursive_delete_subgroup(subgroups[i], group_id):
				return true
	return false



func delete_flashcard(group_id, flashcard_id):
	if groups_data.has(group_id):
		var flashcards = groups_data[group_id].get("flashcards", [])
		for i in range(flashcards.size()):
			if str(flashcards[i]["id"]) == str(flashcard_id):
				flashcards.remove(i)
				groups_data[group_id]["flashcards"] = flashcards
				save_groups_data()
				print("Flashcard deleted successfully: ", flashcard_id)
				break
#	else:
#		print("Group ID not found:", group_id)



func find_group_by_id(group_id):
	
	if groups_data.has(group_id):
		return groups_data[group_id]
	
	for parent_group in groups_data.values():
		if parent_group.has("subgroups"):
			for subgroup in parent_group["subgroups"]:
				if subgroup["id"] == group_id:
					return subgroup
	
	return null



func find_flashcard_by_id(id):
	for group_id in groups_data.keys():
		var group = groups_data[group_id]
		if group.has("flashcards"):
			for card in group["flashcards"]:
				if card.has("id") and str(card["id"]) == str(id):
					var copy = card.duplicate(true)
					copy["group_id"] = group_id
					return copy
	return null



func update_subgroup(page_id, subgroup_id, new_name, new_description):
	if not groups_data.has(str(page_id)):
		print("Error: page_id not found in group_data: ", page_id)
		return
	
	var subgroups = groups_data[str(page_id)]["subgroups"]
	for subgroup in subgroups:
		if subgroup["id"] == subgroup_id:
			subgroup["name"] = new_name
			subgroup["description"] = new_description
			break
	
	save_groups_data()


func save_part_of_speech(file_id, part_name, part_color):
	if file_id in language_files_data:
		if not "parts_of_speech" in language_files_data[file_id]:
			language_files_data[file_id]["parts_of_speech"] = []
		
		language_files_data[file_id]["parts_of_speech"].append({
			"name": part_name,
			"color": part_color.to_html()
		})
		save_groups_data()


func get_all_cards():
	var all_cards = []
	for group_id in groups_data:
		var group = find_group_by_id(group_id)
		if group and group.has("flashcards"):
			for card in group["flashcards"]:
				var card_copy = card.duplicate(true)
				
				if !card_copy.has("word_type_color"):
					card["word_type_color"] = "FFFFFF"
				if !card_copy.has("word_type_text"):
					card_copy["word_type_text"] = "None"
				
				card_copy["group_id"] = group_id
				all_cards.append(card_copy)
	return all_cards


func get_checked_groups_cards():
	var checked_cards = []
	var visited_groups = {}
	
	for group_id in groups_data:
		var group = find_group_by_id(group_id)
		if group.get("checked", false):
			_collect_all_subgroup_cards(group, checked_cards, visited_groups)
	return checked_cards
	
	load_groups_data()
	return checked_cards


func _collect_all_subgroup_cards(group, cards_array, visited):
	if group == null:
		return
	
	if visited.has(group["id"]):
		return
	visited[group["id"]] = true
	
	if group.has("flashcards"):
		for card in group["flashcards"]:
			var card_copy = card.duplicate(true)
			card_copy["group_id"] = group["id"]
			cards_array.append(card_copy)
	
	if group.has("subgroups"):
		for subgroup_data in group["subgroups"]:
			var subgroup = find_group_by_id(subgroup_data["id"])
			if subgroup:
				_collect_all_subgroup_cards(subgroup, cards_array, visited)


func _collect_checked_subgroups_only(group, cards_array, visited_ids):
	if group.has("subgroups"):
		for subgroup_data in group["subgroups"]:
			var subgroup = find_group_by_id(subgroup_data["id"])
			if subgroup and subgroup.get("checked", false):
				_collect_all_subgroup_cards(subgroup, cards_array, visited_ids)


func set_group_checked(group_id, checked):
	var group = find_group_by_id(group_id)
	if group:
		group["checked"] = bool(checked)
		save_groups_data()
#		print("Group ", group_id, " checked status set to: ", checked)


func load_group_checked_state():
	for group_id in groups_data:
		var group = find_group_by_id(group_id)
		if group:
			group["checked"] = group.get("checked", false)


func _notification(what):
	if what == MainLoop.NOTIFICATION_WM_QUIT_REQUEST:
		save_groups_data()


func delete_all_flashcards():
	for group_id in groups_data:
		var group = find_group_by_id(group_id)
		if group and group.has("flashcards"):
			group["flashcards"].clear()
			save_groups_data()







