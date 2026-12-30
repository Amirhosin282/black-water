class_name Interactable
extends StaticBody3D

signal used

var prompt := "بررسی"

func get_interaction_label() -> String:
    return prompt

func interact() -> void:
    used.emit()
