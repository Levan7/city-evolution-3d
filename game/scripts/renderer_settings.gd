# SPDX-License-Identifier: GPL-2.0-or-later
# Rendering methods are chosen by Godot before a project scene is loaded.
# Keep the source and exported launches separate: release templates disallow
# --path/--main-pack overrides. AppImages must restart their outer executable,
# not the temporary mounted binary.
extends RefCounted

const OPENGL := "gl_compatibility"
const VULKAN := "mobile"
const PREF_KEY := "renderer_backend"
const RESUME := "user://Renderer Resume.scn.gz"
const SAFE := "--ce-safe-renderer"

static func normalize(value:String)->String:
	return VULKAN if value==VULKAN else OPENGL

static func matches(mode:String)->bool:
	var method:=RenderingServer.get_current_rendering_method()
	var driver:=RenderingServer.get_current_rendering_driver_name()
	return method==VULKAN and driver=="vulkan" if mode==VULKAN else method==OPENGL and driver in ["opengl3","opengl3_es"]

static func current()->String:
	return VULKAN if matches(VULKAN) else OPENGL

static func label(mode:String)->String:
	return "Vulkan (Experimental)" if mode==VULKAN else "OpenGL (Compatibility)"

static func active_label()->String:
	var method:=RenderingServer.get_current_rendering_method()
	var driver:=RenderingServer.get_current_rendering_driver_name()
	if method==VULKAN and driver=="vulkan":return label(VULKAN)
	if method==OPENGL:return label(OPENGL)
	return "%s (%s)"%[method,driver]

static func launch_args(mode:String,token:String,resume:bool,source:bool,project:String,display:String,resume_speed:=0,resume_traffic:=true)->PackedStringArray:
	var args:=PackedStringArray()
	if source:args.append_array(["--path",project])
	if display.to_lower() in ["wayland","x11"]:args.append_array(["--display-driver",display.to_lower()])
	args.append_array(["--rendering-method",normalize(mode),"--rendering-driver","vulkan" if mode==VULKAN else "opengl3","--","--ce-renderer-handoff="+token,"--ce-renderer-target="+normalize(mode)])
	if resume:args.append_array(["--ce-renderer-resume","--ce-resume-speed="+str(clampi(resume_speed,0,3)),"--ce-resume-traffic="+str(int(resume_traffic))])
	return args

static func launch_path(executable:String,appimage:String)->String:
	return appimage if appimage.is_absolute_path() and FileAccess.file_exists(appimage) else executable

static func handoff(args:PackedStringArray)->Dictionary:
	var result:={"token":"","boot":"","target":"","resume":false,"safe":false,"resume_speed":0,"resume_traffic":true}
	for arg in args:
		if arg.begins_with("--ce-renderer-handoff="):result.token=arg.get_slice("=",1)
		elif arg.begins_with("--ce-renderer-boot="):result.boot=arg.get_slice("=",1)
		elif arg.begins_with("--ce-renderer-target="):result.target=arg.get_slice("=",1)
		elif arg=="--ce-renderer-resume":result.resume=true
		elif arg.begins_with("--ce-resume-speed="):
			var value:=arg.get_slice("=",1)
			if value.is_valid_int():result.resume_speed=clampi(int(value),0,3)
		elif arg.begins_with("--ce-resume-traffic="):result.resume_traffic=arg.get_slice("=",1)!="0"
		elif arg==SAFE:result.safe=true
	# Never accept a path supplied in command-line arguments.
	for key in ["token","boot"]:
		var parts:PackedStringArray=str(result[key]).split("-")
		if parts.size()!=2 or not parts[0].is_valid_int() or not parts[1].is_valid_int() or not result.target in [OPENGL,VULKAN]:
			result[key]=""
	return result

static func receipt(token:String)->String:
	return "user://renderer-handoff-"+token+".txt"

static func write_receipt(path:String,value:String)->bool:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f==null:return false
	f.store_string(value)
	f.close()
	return true

static func read_receipt(path:String)->String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""

static func alternate(mode:String)->String:
	return OPENGL if mode==VULKAN else VULKAN

static func switch_label(mode:String)->String:
	return "Switch to OpenGL" if mode==VULKAN else "Switch to Vulkan (experimental)"
