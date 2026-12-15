@tool
extends EditorScenePostImport
## Chạy khi Godot nhập mô hình nhân vật KayKit: chỉ giữ các hoạt cảnh game dùng và bỏ
## vũ khí, mũ, áo choàng gắn ở xương, để gói game nhẹ hơn. Danh sách phải khớp Kit.ANIM.

const KEEP := ["Idle", "Walking_A", "Running_A", "Jump_Full_Short", "Cheer", "Hit_A", "Sit_Chair_Idle", "2H_Melee_Idle", "PickUp", "Sit_Floor_Down"]


func _post_import(scene: Node) -> Object:
	var ap: AnimationPlayer = scene.find_child("AnimationPlayer", true, false)
	if ap != null:
		for lib_name in ap.get_animation_library_list():
			var lib := ap.get_animation_library(lib_name)
			for a in lib.get_animation_list():
				if not (String(a) in KEEP):
					lib.remove_animation(a)
	for b in scene.find_children("*", "BoneAttachment3D", true, false):
		b.get_parent().remove_child(b)
		b.free()
	return scene
