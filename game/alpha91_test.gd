# SPDX-License-Identifier: GPL-2.0-or-later
extends SceneTree
const Render=preload("res://scripts/renderer_settings.gd")

func _initialize():
	run.call_deferred()

func find_button(node:Node,caption:String)->Button:
	if node is Button and node.text==caption:return node
	for child in node.get_children():
		var found:=find_button(child,caption)
		if found!=null:return found
	return null

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await process_frame
	g._set_show_fps(false)
	g._desktop("options")
	var options=g.modal.get_child(0)
	assert(options.fields.GraphicsRenderer.text=="Renderer: "+Render.active_label())
	assert(options.fields.ShowFPS.text.ends_with("OFF"))
	options.fields.ShowFPS.button_pressed=true
	options.fields.ShowFPS.pressed.emit()
	assert(g.show_fps and g.fps_panel.visible and g.fps_label.visible)
	assert(g.fps_panel.mouse_filter==Control.MOUSE_FILTER_IGNORE)
	assert(g.top_right_controls.offset_top>g.fps_panel.offset_bottom)
	assert(options.fields.ShowFPS.text.ends_with("ON"))
	var saved:=ConfigFile.new()
	assert(saved.load("user://preferences.cfg")==OK and saved.get_value("video","fps",false))
	g._close_modal()
	g._desktop("options")
	options=g.modal.get_child(0)
	assert(options.fields.ShowFPS.button_pressed)
	var e:=InputEventKey.new()
	e.keycode=KEY_F10
	e.pressed=true
	g._input(e)
	assert(not g.show_fps and not g.fps_panel.visible and not options.fields.ShowFPS.button_pressed)
	assert(g.top_right_controls.offset_top==4.0)
	options.fields.GraphicsRenderer.pressed.emit()
	assert(find_button(g.modal,"Apply and restart")!=null)
	assert(find_button(g.modal,"Cancel")!=null)
	find_button(g.modal,"Cancel").pressed.emit()
	assert(g.modal.get_child(0).fields.has("GraphicsRenderer"))
	print("PASS Settings renderer restart confirmation and top-right FPS switch, F10 and saved preference")

	# Headless test: use the real native simulation and check the in-game
	# options, the restart save and its paused round-trip. No GPU claimed.
	await g._open_scenario("good_times")
	g._set_speed(0)
	var before:Dictionary=g.engine.snapshot()
	g._desktop("options")
	options=g.modal.get_child(0)
	options.fields.ShowFPS.button_pressed=true
	options.fields.ShowFPS.pressed.emit()
	assert(g.active and g.fps_panel.visible)
	assert(g._save_city(Render.RESUME))
	await g._restore_renderer_city()
	assert(g.active and g.speed==0)
	var after:Dictionary=g.engine.snapshot()
	assert(before.money==after.money and before.population==after.population and before.size==after.size)
	assert(g._resume_save()==Render.RESUME or FileAccess.file_exists(Render.RESUME))
	print("PASS native city preserved in dedicated renderer restart save and reopens paused")

	var args:=Render.launch_args(Render.VULKAN,"12-34",true,false,"/source","Wayland")
	assert(not args.has("--main-pack") and not args.has("--path"))
	assert(args[args.find("--rendering-method")+1]=="forward_plus")
	assert(args[args.find("--rendering-driver")+1]=="vulkan")
	assert(args[args.find("--display-driver")+1]=="wayland")
	var userargs:=args.slice(args.find("--")+1)
	var info:=Render.handoff(userargs)
	assert(info.token=="12-34" and info.target==Render.VULKAN and info.resume)
	assert(not Render.auto_restart(Render.VULKAN,Render.OPENGL,info,false))
	var safe:=Render.handoff(PackedStringArray([Render.SAFE]))
	assert(safe.safe and not Render.auto_restart(Render.VULKAN,Render.OPENGL,safe,false))
	var plain:=Render.handoff(PackedStringArray())
	assert(Render.auto_restart(Render.VULKAN,Render.OPENGL,plain,false))
	assert(not Render.auto_restart(Render.VULKAN,Render.OPENGL,plain,true))
	assert(not Render.auto_restart(Render.VULKAN,Render.VULKAN,plain,false))
	assert(Render.handoff(PackedStringArray(["--ce-renderer-handoff=../bad","--ce-renderer-target=forward_plus"])).token=="")
	args=Render.launch_args(Render.OPENGL,"12-34",false,true,"/source","X11")
	assert(args[args.find("--path")+1]=="/source")
	assert(args[args.find("--rendering-method")+1]=="gl_compatibility")
	assert(args[args.find("--rendering-driver")+1]=="opengl3")
	var receipt:=Render.receipt("12-34")
	assert(Render.write_receipt(receipt,"pending"))
	assert(Render.read_receipt(receipt)=="pending")
	assert(Render.write_receipt(receipt,"failed"))
	assert(Render.read_receipt(receipt)=="failed")
	DirAccess.remove_absolute(receipt)
	assert(Render.read_receipt(receipt)=="")
	print("PASS actual renderer detection, launch arguments, safe recovery and no restart loop")

	# Start real independent Godot processes to exercise the receipt sent
	# after the title has initialized, including a mismatched renderer.
	# Headless only: this verifies the restart protocol, not GPU support.
	if OS.has_feature("editor"):
		var token:="%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
		var path:=Render.receipt(token)
		var output:Array=[]
		assert(Render.write_receipt(path,"pending"))
		var child_args:=PackedStringArray(["--headless","--quit-after","180"])
		child_args.append_array(Render.launch_args(Render.VULKAN,token,true,true,ProjectSettings.globalize_path("res://"),"headless"))
		assert(OS.execute(OS.get_executable_path(),child_args,output,true)==0)
		assert(Render.read_receipt(path)=="ready","Child process did not send its ready receipt: "+str(output))
		assert(Render.write_receipt(path,"pending"))
		child_args=PackedStringArray(["--headless","--quit-after","180"])
		child_args.append_array(Render.launch_args(Render.OPENGL,token,false,true,ProjectSettings.globalize_path("res://"),"headless"))
		child_args[child_args.find("--ce-renderer-target="+Render.OPENGL)]="--ce-renderer-target="+Render.VULKAN
		output.clear()
		assert(OS.execute(OS.get_executable_path(),child_args,output,true)==0)
		assert(Render.read_receipt(path)=="failed","Mismatched child should fail: "+str(output))
		DirAccess.remove_absolute(path)
		print("PASS independent-process renderer handshake and mismatch rejection (headless)")
	g.queue_free()
	await process_frame
	quit()
