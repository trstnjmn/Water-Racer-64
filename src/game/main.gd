class_name GameRoot
extends "res://src/debug/jet_ski_sandbox.gd"
## Produkt-Entry-Point (WL-003).
##
## Die komplette Verdrahtung liegt in der Sandbox; diese Klasse übernimmt sie
## per Vererbung ohne Copy-Paste. Dev-Overlay, Free-Cam, Hotkeys und print()
## sind dort bereits an OS.is_debug_build() gebunden.

func _ready() -> void:
	super()
