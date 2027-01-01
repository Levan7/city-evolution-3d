# SPDX-License-Identifier: GPL-2.0-or-later
# Controls and positions are imported from the source TableLayout files.
extends Control
const LANDS=["RiverDelta","DesertArea","TemperateArea","SwampArea","BarrenArea","EstuaryArea","RandomLandscape"]
const SCENARIOS=["Beach","good_times","bad_times","extreme_arid","extreme_wetland","Rocket_98","Transport-Sandbox"]
const RES=[Vector2i(960,640),Vector2i(1024,768),Vector2i(1280,720),Vector2i(1280,800),Vector2i(1366,768),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3840,2160)]
var game
var holder:=Control.new()
var fields:={}
var page:String
var size_index:=1
var land:=0
var scenario:=-1
var goal:=0
var relief:=0
var castle:=false
var world_seed:=randi()
var slot:=""
var resolution:=3
var confirm_slot:=""
var credits:RichTextLabel
var credit_text:=""

func setup(g,which:String):
	game=g
	page=which
	size_index=clampi(game.config.get_value("world","size_index",1),0,game.SIZES.size()-1)
	var bg:=TextureRect.new()
	bg.texture=game.art.texture("images/evolution/settings-bg.png")
	bg.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(holder)
	holder.size=Vector2(1280,800)
	resized.connect(fit)
	fit()
	for d in game.desktop_data[page]:
		var r:Array=d.rect
		var rect:=Rect2(r[0],r[1],r[2],r[3])
		var key:String=d.id
		var ctrl
		if key=="SaveName":
			ctrl=LineEdit.new()
			ctrl.placeholder_text=d.text
			ctrl.max_length=32
			game._place(holder,ctrl,rect)
		elif d.kind=="Paragraph":
			ctrl=game._text(holder,rect,d.text,d.pt)
			ctrl.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			ctrl.horizontal_alignment={"left":0,"center":1,"right":2}.get(d.align,1)
		else:
			ctrl=game.UI.button(d.text,act.bind(key))
			ctrl.clip_text=true
			ctrl.toggle_mode=d.kind=="CheckButton"
			ctrl.add_theme_font_size_override("font_size",d.pt)
			ctrl.add_theme_color_override("font_pressed_color",Color.WHITE)
			for state in ["normal","hover","pressed","hover_pressed","disabled"]:
				var image_key:String={"hover":"image-hover","pressed":"image-checked" if ctrl.toggle_mode else "image-clicked","hover_pressed":"image-checked"}.get(state,"image")
				if d.images.has("image"):
					var style:=StyleBoxTexture.new()
					style.texture=game.art.texture(d.images.get(image_key,d.images.image))
					style.set_content_margin_all(0)
					ctrl.add_theme_stylebox_override(state,style)
			game._place(holder,ctrl,rect)
		if key!="":
			fields[key]=ctrl
			ctrl.name=key
	match page:
		"credits":
			credits=RichTextLabel.new()
			credit_text=FileAccess.get_file_as_string("res://assets/credits.txt")
			game._place(holder,credits,Rect2(50,66,1180,665))
			credits.add_theme_font_size_override("normal_font_size",20)
			act("AboutCreditsButton")
		"newgame":
			land=clampi(int(game.config.get_value("world","land",0)),0,LANDS.size()-1)
			scenario=clampi(int(game.config.get_value("world","scenario",-1)),-1,SCENARIOS.size()-1)
			goal=clampi(int(game.config.get_value("world","goal",0)),0,game.GOALS.size()-1)
			world_seed=clampi(int(game.config.get_value("world","seed",world_seed)),0,4294967295)
			fields.WithVillage.button_pressed=bool(game.config.get_value("world","village",true))
			fields.WithoutTrees.button_pressed=bool(game.config.get_value("world","without_trees",false))
			var seed_button:Button=fields.WorldSeed
			var seed_field:=LineEdit.new()
			seed_field.placeholder_text="World seed"
			seed_field.max_length=10
			seed_field.text=str(world_seed)
			game._place(holder,seed_field,Rect2(seed_button.position,Vector2(179,44)))
			fields.WorldSeedInput=seed_field
			seed_field.name="WorldSeedInput"
			seed_button.position.x+=185
			seed_button.size.x=95
			seed_button.toggle_mode=false
			seed_field.text_changed.connect(func(value:String):
				if value.is_valid_int() and int(value)>=0 and int(value)<=4294967295:
					world_seed=int(value)
					_persist_world())
			for i in SCENARIOS.size(): fields["File"+str(i)].text=SCENARIOS[i].replace("_"," ").replace("-"," ").capitalize()
			relief=clampi(int(game.config.get_value("world","relief",0)),0,3)
			castle=bool(game.config.get_value("world","castle",false))
			fields.Relief=game._key(holder,Rect2(325,736,310,44),"",act.bind("Relief"))
			fields.Castle=game._key(holder,Rect2(645,736,310,44),"",act.bind("Castle"))
			world()
		"options":
			resolution=maxi(0,RES.find(get_window().size))
			fields.GraphicsRenderer=game._key(holder,Rect2(116,644,530,36),"",act.bind("GraphicsRenderer"))
			fields.GraphicsRenderer.name="GraphicsRenderer"
			fields.GraphicsRenderer.tooltip_text="OpenGL is the visual reference. Vulkan is experimental and requires a restart."
			fields.GraphicsStatus=game._text(holder,Rect2(116,680,530,22),"",14)
			fields.ShowFPS=game._key(holder,Rect2(664,644,546,36),"",act.bind("ShowFPS"))
			fields.ShowFPS.name="ShowFPS"
			fields.ShowFPS.toggle_mode=true
			fields.ShowFPS.tooltip_text="Toggle FPS and average frame time in the top-right corner (F10)."
			if game.active:
				var row:=HBoxContainer.new()
				game._place(holder,row,Rect2(116,705,885,30))
				game._check(row,"Street traffic",game.stats.traffic,func(on): game.engine.set_policy("traffic",int(on)))
				game._check(row,"Pedestrians",game.stats.pedestrians,func(on): game.engine.set_policy("pedestrians",int(on)))
				game._check(row,"Hide buildings",game.map.hide_buildings,func(_on): game._hide_high())
			game._key(holder,Rect2(456,740,540,40),"Advanced graphics…",game._open_graphics)
			settings()
		_:
			game._key(holder,Rect2(760,355,280,44),"Browse files…",game._file_picker.bind(page=="savegame"))
			for id in fields:
				if not id.begins_with("File") and id!="Autosave": continue
				var exists:=FileAccess.file_exists(path(id))
				fields[id].disabled=not exists and page=="loadgame"
				if id!="Autosave":
					var label:String=game.config.get_value("slots",id,"Saved city") if exists else "Empty"
					fields[id].text="%d   ·   %s"%[int(id.substr(4))+1,label]
				if slot=="" and not fields[id].disabled: slot=id
			select_slot(slot)

func fit():
	var f:=minf(size.x/1280.0,size.y/800.0)
	holder.scale=Vector2.ONE*f
	holder.position=(size-holder.size*f)*0.5

func path(id:String)->String:
	return game.AUTO_SAVE if id=="Autosave" else "user://Slot %d.scn.gz"%(int(id.substr(4))+1)

func select_slot(id:String):
	slot=id
	confirm_slot=""
	for k in fields:
		if k.begins_with("File") or k=="Autosave": fields[k].set_pressed_no_signal(k==slot)
	if page=="savegame": fields.SaveButton.text="Save"
	else: fields.LoadButton.disabled=slot==""

func world():
	var n:int=game.SIZES[size_index]
	for i in LANDS.size(): fields[LANDS[i]].set_pressed_no_signal(scenario<0 and land==i)
	for i in SCENARIOS.size(): fields["File"+str(i)].set_pressed_no_signal(scenario==i)
	for k in ["MapSizePrev","MapSizeNext","WithVillage","WithoutTrees","WorldSeed","WorldGoal"]:
		fields[k].disabled=scenario>=0 or (land==4 and k in ["WithVillage","WithoutTrees"])
	fields.MapSizeParagraph.text="%s  %d × %d"%[["Small","Medium-small","Medium","Large","Very large","Huge"][size_index],n,n]
	fields.WorldSeed.text="Shuffle"
	fields.WorldSeedInput.editable=scenario<0
	fields.WorldGoal.text=game.GOALS[goal]
	fields.Relief.text="Terrain: "+["Flat","Rolling hills","Mountainous","Alpine"][relief]
	fields.Castle.text="Dracula’s Castle: "+("ON" if castle else "OFF")
	fields.Castle.tooltip_text="Optional private Gothic castle on suitable high ground, with tourism and occasional supernatural stories. No city construction charge."
	fields.Relief.disabled=scenario>=0 or land==4
	fields.Castle.disabled=scenario>=0 or land==4 or relief==0
	fields.StartButton.text="Open city" if scenario>=0 else "Create World"
	fields.WorldSetupSummary.text="Ready-made city. World settings come from the scenario." if scenario>=0 else ("Starter village. Start with $100,000." if land!=4 and fields.WithVillage.button_pressed else "Empty world. Start with $200,000.")

func _persist_world():
	var values={"size_index":size_index,"land":land,"scenario":scenario,"goal":goal,"relief":relief,"castle":castle,"seed":world_seed,"village":fields.WithVillage.button_pressed,"without_trees":fields.WithoutTrees.button_pressed}
	for key in values:
		game.config.set_value("world",key,values[key])
	game._save_preferences()

func settings():
	fields.GraphicsRenderer.text=game.RenderSettings.switch_label(game.RenderSettings.current())
	fields.GraphicsStatus.text="Current: "+game.RenderSettings.active_label()+" · Restart required"
	fields.ShowFPS.set_pressed_no_signal(game.show_fps)
	fields.ShowFPS.text="Show FPS counter: "+("ON" if game.show_fps else "OFF")
	fields.BackgroundMusic.set_pressed_no_signal(game.music_on)
	fields.SoundFX.set_pressed_no_signal(game.sound_on)
	fields.Fullscreen.set_pressed_no_signal(get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN])
	fields.resolutionParagraph.text="%d × %d"%[get_window().size.x,get_window().size.y]
	fields.WorldLenParagraph.text=str(game.SIZES[size_index])
	fields.Soundtrack.text="Soundtrack · "+("Classic" if game.playlist==game.CLASSIC else "Default")
	fields.musicParagraph.text=game.playlist[game.track].get_basename().replace("_"," ") if game.music_on else "Music off"
	for k in ["MusicVolumeMinus","BackgroundMusic","MusicVolumePlus"]: fields[k].tooltip_text="Music %d%%"%game.music_volume
	for k in ["FXVolumeMinus","SoundFX","FXVolumePlus"]: fields[k].tooltip_text="Effects %d%%"%game.effects_volume

func act(id:String):
	var step:=1 if id.ends_with("Next") or id.ends_with("Plus") else -1
	if id=="BackButton":
		game._close_modal()
		return
	if page=="credits":
		var split:=credit_text.find("City Evolution builds on the original LinCity and LinCity-NG")
		credits.text=credit_text.substr(0,split) if id=="AboutCreditsButton" else credit_text.substr(maxi(0,split))
		credits.scroll_to_line(0)
	elif page=="newgame":
		if id in LANDS:
			land=LANDS.find(id)
			scenario=-1
			if land==4:
				fields.WithVillage.button_pressed=false
				fields.WithoutTrees.button_pressed=true
		elif id.begins_with("File"): scenario=int(id.substr(4))
		elif id.begins_with("MapSize"):
			size_index=posmod(size_index+step,game.SIZES.size())
			game.config.set_value("world","size_index",size_index)
			game._save_preferences()
		elif id=="WorldSeed":
			world_seed=randi()
			fields.WorldSeedInput.text=str(world_seed)
		elif id=="WorldGoal": goal=(goal+1)%game.GOALS.size()
		elif id=="Relief": relief=(relief+1)%4
		elif id=="Castle": castle=not castle
		elif id=="StartButton":
			if scenario<0:
				var value:String=fields.WorldSeedInput.text
				if not value.is_valid_int() or int(value)<0 or int(value)>4294967295:
					fields.WorldSetupSummary.text="Enter a seed from 0 to 4294967295."
					return
				world_seed=int(value)
			_persist_world()
			if scenario>=0: game._open_scenario(SCENARIOS[scenario])
			else: game._start_city("Creating city…","Could not create city",game.engine.new_city_relief.bind(land,game.SIZES[size_index],fields.WithVillage.button_pressed,fields.WithoutTrees.button_pressed,world_seed,goal,relief,castle and relief>0))
			return
		_persist_world()
		world()
	elif page=="options":
		match id:
			"GraphicsRenderer":
				game._confirm_renderer_switch()
				return
			"ShowFPS":
				game._set_show_fps(fields.ShowFPS.button_pressed)
				return
			"BackgroundMusic","TrackNext","TrackPrev","Soundtrack":
				if id=="Soundtrack":
					game.playlist=game.AMBIENT if game.playlist==game.CLASSIC else game.CLASSIC
					game.track=0
				elif id in ["TrackPrev","TrackNext"]: game.track=posmod(game.track+(-1 if id=="TrackPrev" else 1),game.playlist.size())
				game.music_on=fields.BackgroundMusic.button_pressed if id=="BackgroundMusic" else true
				game.music.stop()
				game._play_music()
			"SoundFX":
				game.sound_on=fields.SoundFX.button_pressed
				if not game.sound_on:
					game.sound.stop()
					game.rain.stop()
				elif game.active and game.previous_weather in [2,3]: game.rain.play()
			"MusicVolumeMinus","MusicVolumePlus":
				game.music_volume=clampi(game.music_volume+step*5,0,100)
				game.music.volume_db=game._gain(game.music_volume)
			"FXVolumeMinus","FXVolumePlus":
				game.effects_volume=clampi(game.effects_volume+step*5,0,100)
				game.rain.volume_db=-23.0+game._effect_gain(game.effects_volume)
			"WorldLenPrev","WorldLenNext":
				size_index=posmod(size_index+step,game.SIZES.size())
				game.config.set_value("world","size_index",size_index)
			"ResolutionPrev","ResolutionNext":
				get_window().mode=Window.MODE_WINDOWED
				resolution=posmod(resolution+step,RES.size())
				var limit:=DisplayServer.screen_get_usable_rect(get_window().current_screen).size
				if limit.x>0:
					while RES[resolution].x>maxi(limit.x,960) or RES[resolution].y>maxi(limit.y-40,640): resolution=posmod(resolution+step,RES.size())
				get_window().size=RES[resolution]
				get_window().move_to_center()
			"Fullscreen": get_window().mode=Window.MODE_FULLSCREEN if fields.Fullscreen.button_pressed else Window.MODE_WINDOWED
		game._save_preferences()
		settings()
	elif id.begins_with("File") or id=="Autosave": select_slot(id)
	elif id=="LoadButton" and slot!="": game._load_city(path(slot))
	elif id=="SaveButton" and slot!="":
		if FileAccess.file_exists(path(slot)) and confirm_slot!=slot:
			confirm_slot=slot
			fields.SaveButton.text="Overwrite?"
			return
		var label:String=fields.SaveName.text.strip_edges()
		if game._save_city(path(slot)):
			game.config.set_value("slots",slot,game.stats.city_name if label=="" else label)
			game._save_preferences()
			game._close_modal()
