# SPDX-License-Identifier: GPL-2.0-or-later
extends Node

const Art = preload("res://scripts/city_art.gd")
const MapView = preload("res://scripts/city_map.gd")
const UI = preload("res://scripts/city_theme.gd")
const TradeChart = preload("res://scripts/trade_chart.gd")
const WeatherView = preload("res://scripts/weather.gd")
const Help = preload("res://scripts/help.gd")
const RenderSettings = preload("res://scripts/renderer_settings.gd")
const LEGACY_RENDERER_RESUME := "user://Renderer Resume.scn.gz"
const QUICK_SAVE := "user://Quick Save.scn.gz"
const AUTO_SAVE := "user://Autosave.scn.gz"
const AUTO_SAVE_SECONDS := 1800.0
const LANDSCAPES := ["River Delta", "Semi-Desert", "Temperate", "Swamp / Wetland", "Flatland", "Wide Estuary", "Random Landscape"]
const GOALS := ["Sandbox", "Clean grid", "Export port"]
const PARK := 75
const SURVEY_GROUPS := {8: "Coal", 97: "Gold", 98: "Oil"}
const SIZES := [50, 100, 150, 200, 300, 400]
const WEATHER := ["Clear", "Clouds", "Rain", "Storm", "Snow"]
const TOOLS := {"Tools": [0, -1, -2, -3, -10, -11, -12], "Homes": [4, 36, 37, 38, 39, 40, 64, 65, 66, 101, 102, 103, 104, 106], "Food": [6, 5, 41, 53, 54, 79, 93, 94, 95, 96], "Services": [26, 13, 30, 22, 31, 63, 70, 88, 89], "Streets": [7, 11, 85], "Buses": [55, 56], "Rail": [9, 57], "Metro": [60, 58], "Elevated": [61, 59, 117, 116], "Freight": [17, 51, 71, 87], "Power": [1, 10, 2, 3, 24, 74, 49, 82, 83], "Mining": [8, 15, 97, 98], "Industry": [29, 27, 28, 12, 18, 52, 67, 68, 69, 72, 73, 86, 99, 100], "Land": [19, 16, 20, 14, 75, 80, 81, 84], "Civic": [25, 23, 62, 76, 77, 78, 90, 91, 92, 105, 107, 108, 109, 110, 111, 112, 113, 114, 115]}
const CATEGORIES := {"Tools": "images/readable/BPPointerButton-category.png", "Homes": "images/readable/BPResidenceButton-category.png", "Food": "images/readable/BPFarmButton-category.png", "Services": "images/readable/BPSchoolButton-category.png", "Streets": "images/readable/BPTransportButton-category.png", "Buses": "images/readable/BPBusButton-category.png", "Rail": "images/readable/BPRailButton-category.png", "Metro": "images/readable/BPMetroButton-category.png", "Elevated": "images/readable/BPElevatedButton-category.png", "Freight": "images/readable/BPFreightButton-category.png", "Power": "images/readable/BPPowerButton-category.png", "Mining": "images/readable/BPMiningButton-category.png", "Industry": "images/readable/BPIndustryButton-category.png", "Land": "images/readable/BPLandButton-category.png", "Civic": "images/readable/BPCivicButton-category.png"}
var inspection_sounds:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/inspection_sounds.json"))
var last_church_bell:int=-1800
const ICONS := {0: 'images/readable/BPMPointerButton-building.png', -1: 'images/readable/BPMBullDozeButton-building.png', -2: 'images/readable/BPMWaterButton-building.png', -3: 'images/readable/BPMEvacuateButton-building.png', 4: 'images/readable/BPMResidence1Button-building.png', 36: 'images/readable/BPMResidence2Button-building.png', 37: 'images/readable/BPMResidence3Button-building.png', 38: 'images/readable/BPMResidence4Button-building.png', 39: 'images/readable/BPMResidence5Button-building.png', 40: 'images/readable/BPMResidence6Button-building.png', 64: 'images/catalog/BuildIvory.png', 65: 'images/catalog/BuildBrick.png', 66: 'images/catalog/BuildSand.png', 101: 'images/tiles/dacha.png', 102: 'images/tiles/villa.png', 103: 'images/tiles/luxuryhome.png', 104: 'images/tiles/residentialtower.png', 106: 'images/tiles/gothic-home.png', 6: 'images/readable/BPMMarketButton-building.png', 5: 'images/readable/BPMFarmButton-building.png', 41: 'images/readable/BPMWaterwellButton-building.png', 53: 'images/readable/BPMCafeButton-building.png', 54: 'images/readable/BPMFoodHallButton-building.png', 79: 'images/tiles/fishing-station.png', 93: 'images/tiles/city-vineyard.png', 94: 'images/tiles/city-winery.png', 95: 'images/tiles/sparkling-cellar.png', 96: 'images/tiles/city-distillery.png', 26: 'images/readable/BPMSchoolButton-building.png', 13: 'images/readable/BPMUniversityButton-building.png', 30: 'images/readable/BPMFireButton-building.png', 22: 'images/readable/BPMHealthButton-building.png', 31: 'images/tiles/lower-revamp10-sports-00.png', 63: 'images/catalog/BuildPolice.png', 70: 'images/tiles/football-stadium.png', 88: 'images/tiles/regional-hospital.png', 89: 'images/tiles/university-campus.png', 7: 'images/readable/BPMTrackButton-building.png', 11: 'images/readable/BPMStreetButton-building.png', 85: 'images/tiles/ev-charging.png', 55: 'images/readable/BPMBusStopButton-building.png', 56: 'images/readable/BPMBusTerminalButton-building.png', 9: 'images/readable/BPMRailButton-building.png', 57: 'images/readable/BPMRailStationButton-building.png', 60: 'images/readable/BPMMetroTrackButton-building.png', 58: 'images/readable/BPMMetroStationButton-building.png', 61: 'images/readable/BPMElevatedTrackButton-building.png', 59: 'images/readable/BPMElevatedStationButton-building.png', 17: 'images/readable/BPMPortButton-building.png', 51: 'images/readable/BPMWarehouseButton-building.png', 71: 'images/tiles/large-warehouse.png', 87: 'images/tiles/delivery-hub.png', 1: 'images/readable/BPMPowerLineButton-building.png', 10: 'images/readable/BPMCoalPSButton-building.png', 2: 'images/readable/BPMSolarPSButton-building.png', 3: 'images/readable/BPMSubstationButton-building.png', 24: 'images/tiles/windmill1w.png', 74: 'images/tiles/nuclear-power.png', 49: 'images/tiles/art01-scale-wind-turbine-00.png', 82: 'images/tiles/utility-solar-farm.png', 83: 'images/tiles/grid-battery.png', 8: 'images/readable/BPMCoalButton-building.png', 15: 'images/readable/BPMOreButton-building.png', 97: 'images/tiles/gold-mine.png', 98: 'images/tiles/oil-well.png', 29: 'images/readable/BPMPotteryButton-building.png', 27: 'images/readable/BPMBlacksmithButton-building.png', 28: 'images/readable/BPMMillButton-building.png', 12: 'images/readable/BPMLIndustryButton-building.png', 18: 'images/readable/BPMHIndustryButton-building.png', 52: 'images/readable/BPMTechCampusButton-building.png', 67: 'images/catalog/BuildGlass.png', 68: 'images/catalog/BuildBronze.png', 69: 'images/catalog/BuildDeco.png', 72: 'images/tiles/computer-factory.png', 73: 'images/tiles/car-factory.png', 86: 'images/tiles/data-center.png', 99: 'images/tiles/oil-refinery.png', 100: 'images/tiles/jewelry-shop.png', 19: 'images/readable/BPMParkButton-building.png', 16: 'images/readable/BPMTipButton-building.png', 20: 'images/readable/BPMRecycleButton-building.png', 14: 'images/readable/BPMCommuneButton-building.png', 75: 'images/readable/BPMCityParkButton-building.png', 80: 'images/tiles/wood-farm.png', 81: 'images/tiles/lumber-sawmill.png', 84: 'images/tiles/waste-energy.png', 25: 'images/readable/BPMMonumentButton-building.png', 23: 'images/readable/BPMRocketButton-building.png', 62: 'images/help-art01/GeorgianChurch-icon.png', 76: 'images/tiles/airport.png', 77: 'images/tiles/racing-circuit.png', 78: 'images/tiles/amusement-park.png', 90: 'images/tiles/city-hotel.png', 91: 'images/tiles/convention-center.png', 92: 'images/tiles/city-museum.png', 105: 'images/tiles/cinema.png', 107: 'images/tiles/gothic-city-hall.png', 108: 'images/tiles/parliament.png', 109: 'images/tiles/courthouse.png', 110: 'images/tiles/municipal-bank.png', 111: 'images/tiles/ski-resort.png', 112: 'images/tiles/golf-course.png', 113: 'images/tiles/concert-hall.png', 114: 'images/tiles/dracula-castle.png', 115: 'images/tiles/lake-resort.png', 116: 'images/tiles/cable-station.png', 117: 'images/tiles/cable-track.png', -10: 'images/readable/BPLandButton-category.png', -11: 'images/readable/BPLandButton-category.png', -12: 'images/readable/BPLandButton-category.png'}
const CAPTIONS := {64: ['Ivory homes', 12, 52, 52, 53], 65: ['Brick homes', 12, 52, 52, 53], 66: ['Sand homes', 12, 52, 52, 53], 101: ['Dacha', 10, 54, 46, 51], 102: ['Villa', 10, 54, 46, 51], 103: ['Luxury apts.', 10, 54, 46, 51], 104: ['Residential tower', 10, 54, 46, 51], 106: ['Gothic home', 10, 54, 46, 51], 79: ['Fishing dock', 11, 54, 48, 53], 93: ['Vineyard', 11, 54, 48, 53], 94: ['Winery', 11, 54, 48, 53], 95: ['Sparkling wine', 10, 54, 48, 53], 96: ['Distillery', 11, 54, 48, 53], 31: ['Sports Palace', 10, 54, 48, 53], 63: ['Police', 12, 52, 52, 53], 70: ['Football stadium', 10, 42, 42, 44], 88: ['Hospital', 11, 54, 48, 53], 89: ['Adv. campus', 11, 54, 48, 53], 85: ['EV charging', 11, 54, 48, 53], 71: ['Distribution ctr.', 10, 42, 42, 44], 87: ['Delivery hub', 11, 54, 48, 53], 24: ['Local windmill', 11, 52, 52, 53], 74: ['Nuclear power', 11, 52, 52, 53], 49: ['Grid turbine', 11, 52, 52, 53], 82: ['Solar farm', 11, 54, 48, 53], 83: ['Grid battery', 11, 54, 48, 53], 97: ['Gold mine', 11, 54, 48, 53], 98: ['Oil well', 11, 54, 48, 53], 67: ['Glass offices', 12, 52, 52, 53], 68: ['Bronze offices', 12, 52, 52, 53], 69: ['Art Deco', 12, 52, 52, 53], 72: ['Computer factory', 10, 42, 42, 44], 73: ['Car factory', 11, 52, 52, 53], 86: ['Data center', 11, 54, 48, 53], 99: ['Oil refinery', 11, 54, 48, 53], 100: ['Jewelry shop', 11, 54, 48, 53], 80: ['Wood farm', 11, 54, 48, 53], 81: ['Sawmill', 11, 54, 48, 53], 84: ['Waste power', 11, 54, 48, 53], 62: ['Church', 12, 52, 52, 53], 76: ['Airport', 10, 70, 50, 53], 77: ['Grand Prix circuit', 10, 70, 50, 53], 78: ['Amusement park', 10, 70, 50, 53], 90: ['Hotel', 11, 54, 48, 53], 91: ['Convention', 11, 54, 48, 53], 92: ['Museum', 11, 54, 48, 53], 105: ['Cinema', 10, 54, 46, 51], 107: ['City hall', 10, 54, 46, 51], 108: ['Parliament', 10, 54, 46, 51], 109: ['Courthouse', 10, 54, 46, 51], 110: ['Municipal bank', 10, 54, 46, 51], 111: ['Ski resort', 10, 54, 46, 51], 112: ['Golf course', 10, 54, 46, 51], 113: ['Concert hall', 10, 54, 46, 51], 114: ['Castle', 11, 54, 46, 51], 115: ['Lake resort', 11, 54, 46, 51], 116: ['Cable station', 11, 54, 46, 51], 117: ['Cable line', 11, 54, 46, 51], -10: ['Raise land ]', 11, 54, 46, 51], -11: ['Lower land [', 11, 54, 46, 51], -12: ['Level land', 11, 54, 46, 51]}
const COMMODITY_MAPS := ["Food","Labor","Coal","Goods","Ore","Steel","Waste","Low-voltage power","High-voltage power","Water","Timber","Grapes","Wine","Sparkling wine","Spirits","Computers","Gold","Crude oil","Fuel gas"]
const SPEED_LABELS := ["Pause", "Play", "Fast", "Max"]
const SPEEDS := [0.0, 10.0, 26.0, 55.0]
const DISTRICT_NAMES := ["Industrial", "Technology", "Farming", "Trade", "University", "Gentrification", "Heritage", "Residential"]
const MODE_NAMES := ["Bus", "Rail", "Metro", "Elevated"]
const AMBIENT := ['CE-02-A-City-Breathing.ogg', 'CE-01-First-Light.ogg', 'CE-03-Winter-Horizon.ogg', 'CE-04-River-Windows.ogg', 'CE-05-The-Last-Tram.ogg', 'CE-06-Gardens-Above-the-City.ogg']
const CLASSIC := [
	"01_pronobozo_lincity.ogg",
	"02_Robert-van-Herk_City-Blues.ogg",
	"03_Robert-van-Herk_Architectural-Contemplations.ogg",
]
const INVALID_TILE := Vector2i(-1, -1)
const QUERY := 0
const BULLDOZE := -1
const FLOOD := -2
const EVACUATE := -3
const PAN := -4
const MAYOR_ZONE := -5
const DISTRICT_ZONE := -6

var engine: Object
var art := Art.new()
var map := MapView.new()
var reference:=preload("res://scripts/reference.gd").new()
var location_marker := preload("res://scripts/location_marker.gd").new()
var weather_layer := WeatherView.new()
var hud: Control
var title: Control
var continue_city: Button
var modal: ColorRect
var modal_body: VBoxContainer
var overlay_theme := UI.theme()
var hud_summary: Label
var news: Label
var tool_label: Label
var speed_buttons: Array[Button] = []
var minimap: TextureRect
var inspector: VBoxContainer
var inspector_panel: PanelContainer
var selected := INVALID_TILE
var build_panel: Panel

var desktop_data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/desktop.json"))
var overlay_index:=0
var commodity_map_index:=-1
var overview_generation:=-1
var detail_index:=0

var config := ConfigFile.new()
var renderer_preference:=RenderSettings.OPENGL
var renderer_switching:=false
var renderer_handoff:=RenderSettings.handoff(OS.get_cmdline_user_args())
var sound := AudioStreamPlayer.new()
var rain := AudioStreamPlayer.new()
var music := AudioStreamPlayer.new()
var track := 0
var playlist := AMBIENT
var sound_on := true
var music_on := true
var music_volume := 80
var effects_volume := 95
var last_flash := -1
var previous_weather := 0
var audio_available := true

var active := false
var city_open := false
var loading_city := false
var startup_ms := 0
var startup_audio: Dictionary = {}
var park_start := INVALID_TILE
var build_buttons := {}
var stats: Dictionary
var catalogue := {}
var speed := 1
var last_speed := 1
var current_tool := QUERY
var held_tile := INVALID_TILE
var drag_tile := INVALID_TILE
var tick_accumulator := 0.0
var animation_accumulator := 0.0
var autosave_elapsed := 0.0
var refresh_accumulator := 0.0
var orbit_held := false
var pan_held := false
var build_drag := false
var route_origin := INVALID_TILE
var route_y_first := false
var property_map := false
var analysis_layer := 0
var route_end := INVALID_TILE
var civic = preload("res://scripts/civic.gd").new()
var zone_origin := INVALID_TILE
var district_type := 1
var district_name := ""
var notice_until := 0
var dialog_open := false


func _ready() -> void:
	startup_ms = Time.get_ticks_msec()
	civic.game = self
	get_tree().node_added.connect(_sound_for_button)
	engine = ClassDB.instantiate("CityEvolutionEngine") if ClassDB.class_exists("CityEvolutionEngine") else null
	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 2
	add_child(ui_layer)
	title = _full_root(ui_layer)
	hud = _full_root(ui_layer)
	hud.hide()
	if engine == null or not art.initialize(engine):
		var error := UI.label("City Evolution’s native simulation could not load. See README.md for platform and build instructions.")
		error.position = Vector2(24, 24)
		title.add_child(error)
		set_process(false)
		return
	audio_available = DisplayServer.get_name() != "headless"
	if audio_available:
		DisplayServer.set_icon(preload("res://assets/io.github.lincity_ng.lincity-ng_2x.png").get_image())
	get_window().min_size = Vector2i(960, 640)
	config.load("user://preferences.cfg")
	if DisplayServer.get_name()!="headless":
		var saved_size:Vector2i=config.get_value("video","window_size",get_window().size)
		if saved_size.x>=960 and saved_size.y>=640:
			get_window().size=saved_size
		if config.get_value("video","fullscreen",false):
			get_window().mode=Window.MODE_FULLSCREEN
	show_fps=bool(config.get_value("video","fps",false))
	# Do not silently restore the retired Forward+ preference. Vulkan is
	# opt-in again, using the new lightweight renderer and a separate key.
	renderer_preference=RenderSettings.normalize(str(config.get_value("video",RenderSettings.PREF_KEY,RenderSettings.OPENGL)))
	if config.has_section_key("video","renderer"):
		config.erase_section_key("video","renderer")
		config.save("user://preferences.cfg")
	if renderer_handoff.safe:
		renderer_preference=RenderSettings.OPENGL
	shadow_quality=clampi(int(config.get_value("video","shadow_quality",2)),0,2)
	graphics_preset=clampi(int(config.get_value("video","graphics_preset",2)),0,3)
	msaa_quality=clampi(int(config.get_value("video","msaa_quality",0)),0,2)
	fps_limit=clampi(int(config.get_value("video","fps_limit",0)),0,3)
	vsync_enabled=bool(config.get_value("video","vsync_enabled",true))
	terrain_detail=clampi(int(config.get_value("video","terrain_detail",2)),0,3)
	water_detail=clampi(int(config.get_value("video","water_detail",2)),0,3)
	_load_animation_preferences(config)
	vegetation_detail=clampi(int(config.get_value("video","vegetation_detail",2)),0,3)
	weather_detail=clampi(int(config.get_value("video","weather_detail",2)),0,3)
	sound_on = config.get_value("audio", "effects", true)
	playlist = CLASSIC if config.get_value("audio","classic",false) else AMBIENT
	music_on = config.get_value("audio", "music", true)
	music_volume = clampi(int(config.get_value("audio", "music_volume", 80)),0,100)
	track = posmod(int(config.get_value("audio","track",0)),playlist.size())
	effects_volume = config.get_value("audio", "effects_volume", 95)
	_install_output_limiter()
	add_child(sound)
	add_child(rain)
	add_child(music)
	rain.volume_db = -23.0 + _effect_gain(effects_volume)
	rain.finished.connect(func():
		if audio_available and active and sound_on and previous_weather in [2, 3]:
			rain.play())
	music.volume_db = _gain(music_volume)
	music.finished.connect(_next_music)
	map.engine = engine
	map.art = art
	add_child(map)
	map.hide()
	var atmosphere := CanvasLayer.new()
	atmosphere.layer = 1
	add_child(atmosphere)
	weather_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reference.world=map
	atmosphere.add_child(reference)
	reference.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmosphere.add_child(weather_layer)
	weather_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_graphics()
	location_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	atmosphere.add_child(location_marker)
	location_marker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	location_marker.hide()
	_build_title()
	_build_hud()
	_build_fps_overlay(ui_layer)
	_begin_background_loading.call_deferred()


func _begin_background_loading() -> void:
	# Allow the title to draw before requesting the rest of the art and audio.
	await get_tree().process_frame
	await get_tree().process_frame
	print("[startup] Title ready in %d ms" % (Time.get_ticks_msec() - startup_ms))
	if not await _renderer_startup():return
	# Construction thumbnails are loaded on demand.
	if not audio_available:
		return
	var rain_path := "res://assets/sounds/RainAmbience.wav"
	if ResourceLoader.load_threaded_request(rain_path, "AudioStream") == OK:
		startup_audio[rain_path] = rain
	if music_on and not music.playing:
		var music_path: String = "res://assets/music/default/" + playlist[track]
		if ResourceLoader.load_threaded_request(music_path, "AudioStream") == OK:
			startup_audio[music_path] = music
		else: _play_music()


func _finish_background_audio() -> void:
	for key: String in startup_audio.keys():
		var status := ResourceLoader.load_threaded_get_status(key)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var player: AudioStreamPlayer = startup_audio[key]
		startup_audio.erase(key)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var stream := ResourceLoader.load_threaded_get(key) as AudioStream
			if player == music and music_on and not music.playing and key.ends_with(playlist[track]):
				music.stream = stream
				music.play()
			elif player == rain:
				rain.stream = stream
				if active and sound_on and previous_weather in [2, 3]:
					rain.play()
		elif player == music and music_on and not music.playing and key.ends_with(playlist[track]):
			_play_music()


func _full_root(parent: Node) -> Control:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = overlay_theme
	parent.add_child(root)
	return root


func _build_title() -> void:
	var background := TextureRect.new()
	background.texture = art.texture("images/evolution/city-menu.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter=Control.MOUSE_FILTER_IGNORE
	title.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu:=_block(title,Rect2(24,-238,360,476),Control.PRESET_CENTER_LEFT)
	menu.add_theme_stylebox_override("panel",UI.box(Color("#132c2bdf"),Color.TRANSPARENT,0,0))
	_text(menu,Rect2(0,0,360,58),"CITY EVOLUTION",30)
	_text(menu,Rect2(0,58,360,32),"Build a city. Shape its future.",16)
	var names:=["Continue city","New world","Load city","Save city","Settings","About / Credits","Exit"]
	var actions:=[_continue,_open_new_city,_desktop.bind("loadgame"),_desktop.bind("savegame"),_open_options,_about,get_tree().quit]
	for i in names.size():
		var b:=_key(menu,Rect2(20,93+48*i,320,42),names[i],actions[i],"main")
		b.focus_mode=Control.FOCUS_ALL
		b.pressed.connect(_title_log.bind(names[i]))
		b.add_theme_font_size_override("font_size",19)
		if i==0:
			continue_city=b
			b.disabled=false
		if i==3:
			title_save=b
			b.disabled=true
			b.modulate=Color(1,1,1,0.43)
			b.tooltip_text="Start or load a city first"
	_text(menu,Rect2(0,442,360,34),"Preview %s   ·   3D Alpha %s"%[str(ProjectSettings.get_setting("application/config/version")).get_slice(".",1),str(ProjectSettings.get_setting("application/config/version")).get_slice("godot3d.",1)],15)

func _sound_for_button(node:Node):
	if node is BaseButton:
		node.pressed.connect(func(): _effect("Click.wav",-5.0))

func _title_log(which:String):
	print("[menu] ",which," at window size ",get_window().size)

var title_save:Button
func _continue():
	if city_open:
		_close_modal()
		title.hide()
		hud.show()
		map.show()
		weather_layer.show()
		active=true
		previous_weather=0
		_apply_sky()
	else:
		var path:=_resume_save()
		if not path.is_empty(): _load_city(path)
		else: _start_city("Creating city…","Could not create city",engine.new_city.bind(0,SIZES[config.get_value("world","size_index",1)],true,false,randi(),0))

func _desktop(which:String):
	_close_modal()
	modal=ColorRect.new()
	modal.theme=overlay_theme
	modal.color=Color("#172831")
	(hud if active else title).add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen=preload("res://scripts/desktop.gd").new()
	modal.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.setup(self,which)

func _about():
	_desktop("credits")

var cash: Label
var map_info: Label
var map_report: Control
var finance_page:=0
var fps_label:Label
var fps_panel:Panel
var top_right_controls:Control
var show_fps:=false
var shadow_quality:=2
var graphics_preset:=2
var msaa_quality:=0
var fps_limit:=0
var vsync_enabled:=true
var terrain_detail:=2
var water_detail:=2
var actor_detail:=2
var vegetation_detail:=2
var weather_detail:=2
var disable_animations:=false
const QUALITY_NAMES:=["Performance","Balanced","High","Ultra"]
const BRUSH_SIZES:=[1,3,5,7,9]
var brush_index:=0
var terrain_drag:=false
var brush_last:=INVALID_TILE
var brush_visited:Dictionary={}
var brush_preview_tile:=INVALID_TILE
var brush_preview_money:=0
var fps_sample_elapsed:=0.0
var showing_height := false
var category_buttons := {}
var drawer := ""
var tabs := []
var page := 0

func _place(parent:Control, child:Control, rect:Rect2, anchor:=Control.PRESET_TOP_LEFT):
	parent.add_child(child)
	child.set_anchors_preset(anchor)
	child.offset_left=rect.position.x
	child.offset_top=rect.position.y
	child.offset_right=rect.end.x
	child.offset_bottom=rect.end.y

func _block(parent:Control,rect:Rect2,anchor:=Control.PRESET_TOP_LEFT) -> Panel:
	var p:=Panel.new()
	p.add_theme_stylebox_override("panel",UI.box(Color("#102333ee"),Color("#55716f"),1,0))
	_place(parent,p,rect,anchor)
	return p

func _text(parent:Control,rect:Rect2,value:String,pt:=14) -> Label:
	var l:=UI.label(value,pt)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.clip_text=true
	_place(parent,l,rect)
	return l

func _skin(b:Button,kind:String):
	for state in ["normal","hover","pressed","hover_pressed"]:
		var suffix:String={"normal":"normal","hover":"hover","pressed":"clicked","hover_pressed":"clicked"}[state]
		if suffix=="clicked" and kind in ["speed","plate"]: suffix="checked"
		var path:="images/evolution/"+kind+"-"+suffix+".png"
		if kind=="plate": path="images/readable/plate-72-"+suffix+".png"
		var mid:="" if suffix=="normal" else "-"+suffix
		if kind=="tab": path="images/gui/buttons/tabbed/tabbed"+mid+"-50.png"
		if kind in ["20","40"]: path="images/gui/buttons/round/button-round"+mid+"-"+kind+".png"
		var style:=StyleBoxTexture.new()
		style.texture=art.texture(path)
		style.set_content_margin_all(0)
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_pressed_color",Color.WHITE)
	b.add_theme_stylebox_override("disabled",b.get_theme_stylebox("normal"))

func _key(parent:Control,rect:Rect2,caption:String,action:Callable,kind:="wide",icon_path:="",id:=999) -> Button:
	var b:=UI.button(caption if icon_path.is_empty() else "",action)
	_skin(b,kind)
	_place(parent,b,rect)
	if not icon_path.is_empty():
		b.tooltip_text=caption
		var image:=TextureRect.new()
		image.texture=art.texture(icon_path)
		image.mouse_filter=Control.MOUSE_FILTER_IGNORE
		image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		var slot:=Rect2(Vector2.ZERO,rect.size)
		if CAPTIONS.has(id):
			var c:Array=CAPTIONS[id]
			slot=Rect2((88-c[2])*0.5,(c[4]-c[3])*0.5,c[2],c[3])
			_text(b,Rect2(1,c[4],86,76-c[4]),c[0],c[1])
		_place(b,image,slot)
	return b

func _build_hud() -> void:
	var i:=0
	for cat:String in TOOLS:
		var b:=_key(hud,Rect2(1+56*(i%2),1+45*floori(i/2.0),54,43),cat,_open_build_group.bind(cat),"plate",CATEGORIES[cat])
		b.toggle_mode=true
		category_buttons[cat]=b
		i+=1
	build_panel=_block(hud,Rect2(112,0,320,466))
	build_panel.add_theme_stylebox_override("panel",UI.box(Color("#132c2bf2"),UI.BORDER,1,0))
	build_panel.hide()
	build_panel.visibility_changed.connect(_highlight)
	var right:=Control.new()
	top_right_controls=right
	right.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(hud,right,Rect2(-200,4,200,124),Control.PRESET_TOP_RIGHT)
	_key(right,Rect2(0,0,200,36),"Mayor",_open_mayor.bind(3))
	_key(right,Rect2(0,44,200,36),"Transport report",_open_transit)
	_key(right,Rect2(0,88,200,36),"Goods & freight",_open_freight)
	var speeds:=_block(hud,Rect2(0,-196,200,156),Control.PRESET_BOTTOM_LEFT)
	_text(speeds,Rect2(0,1,200,29),"GAME SPEED",15)
	for j in 4:
		var path:String="images/evolution/Speed"+["Pause","Normal","Fast","Fastest"][j]+"Button.png"
		var b:=_key(speeds,Rect2(6+48*j,33,44,36),SPEED_LABELS[j],_set_speed.bind(j),"speed",path)
		b.toggle_mode=true
		speed_buttons.append(b)
	_key(speeds,Rect2(4,76,192,34),"City Hall",_open_mayor)
	_key(speeds,Rect2(4,116,192,34),"Menu / Save city",_back_to_title)
	var side:=_block(hud,Rect2(-264,-440,264,400),Control.PRESET_BOTTOM_RIGHT)
	for j in 4:
		var b:=_key(side,Rect2(j*66,0,66,32),["Map","Stats","$","Eco"][j],_turn.bind(j),"tab")
		b.toggle_mode=true
		tabs.append(b)
	minimap=TextureRect.new()
	minimap.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	minimap.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	minimap.mouse_default_cursor_shape=Control.CURSOR_CROSS
	minimap.gui_input.connect(_minimap_input)
	_place(side,minimap,Rect2(0,52,264,264))
	map_info=_text(side,Rect2(0,316,264,20),"",13)
	map_report=preload("res://scripts/sidebar.gd").new()
	_place(side,map_report,Rect2(0,32,264,302))
	_turn(0)
	var icons:=["zoom/zoomout","zoom/zoomin","info/info","info/terrainheight","info/hidehigh","info/statistics","info/mapoverlay","scrollbar/arrow_up","scrollbar/arrow_down"]
	var tips:=["Zoom out","Zoom in","Help","Show terrain height under cursor","Hide buildings","City statistics","District boundaries","Previous page","Next page"]
	var actions:=[map.zoom_by.bind(0.83,false),map.zoom_by.bind(1.2,false),_open_help,_height,_hide_high,_turn.bind(1),_district_overlay,_cycle.bind(-1),_cycle.bind(1)]
	for j in 9:
		var width:=32 if j<7 else 20
		_key(side,Rect2(mini(j,7)*32+maxi(0,j-7)*20,364,width,32),tips[j],actions[j],"40" if j<7 else "20","images/gui/"+icons[j]+".png")
	for j in 10:
		var def:Array=desktop_data.modes[j]
		_key(side,Rect2(3+26*j,338,21,21),def[1],_map_mode.bind(j),"20",def[0])
	inspector_panel = _panel(side, Control.PRESET_TOP_LEFT, Vector2(0,32), Vector2(264,336))
	inspector_panel.add_theme_stylebox_override("panel",UI.box(Color("#24343c"),UI.BORDER,1,0,5,4))
	var report_scroll := ScrollContainer.new()
	report_scroll.custom_minimum_size = Vector2(216, 218)
	report_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inspector_panel.add_child(report_scroll)
	inspector = UI.column(report_scroll, 0)
	inspector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inspector_panel.hide()
	var bottom:=_panel(hud,Control.PRESET_BOTTOM_WIDE,Vector2(0,-40),Vector2.ZERO)
	bottom.add_theme_stylebox_override("panel",UI.box(Color("#102333f5"),UI.BORDER,1,0,12,2))
	var row:=UI.row(bottom,12)
	hud_summary=UI.label("",15)
	tool_label=UI.label("Inspect",14,UI.ACCENT)
	news=UI.label("",14,UI.MUTED)
	news.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	news.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	cash=UI.label("",16,UI.ACCENT)
	for l in [hud_summary,tool_label,news,cash]: row.add_child(l)
	_set_speed(1)

func _height():
	showing_height=not showing_height
	if active and map.relief_enabled:
		map.toggle_flat_planning()
		_refresh_hud(true)
	_report()

func _hide_high():
	map.hide_buildings=not map.hide_buildings
	map.mark_dirty()

func _district_overlay():
	_set_district_outlines(not map.show_districts)

func _set_district_outlines(enabled:bool):
	map.show_districts=enabled
	engine.set_policy("district_outlines",int(enabled))
	map.districts=engine.districts()
	map.mark_dirty()

func _map_mode(index:int):
	property_map=index==10
	analysis_layer=1 if property_map else 0
	map.property_view=analysis_layer>0
	overlay_index=index
	_turn(0)
	_refresh_hud(true)
	if index==9:
		_offer_survey(8,true)

func _commodity_map():
	commodity_map_index=posmod(commodity_map_index+1,COMMODITY_MAPS.size())
	_map_mode(11+commodity_map_index)
	_notice("Commodity map: "+COMMODITY_MAPS[commodity_map_index])

func _analysis_layer(index:int):
	analysis_layer=index
	property_map=index==1
	map.property_view=index>0
	if index>0:engine.set_policy("assess_land",0)
	_refresh_hud(true)

func _cycle(step:int):
	if page==4:
		detail_index=posmod(detail_index+step,3)
		_refresh_inspector()
		return
	if page==2:
		finance_page=posmod(finance_page+step,3)
		_report()
		return
	_turn(posmod(page+step,4))

func _turn(index:int):
	if index==2 and page!=2: finance_page=0
	page=index
	for j in tabs.size(): tabs[j].set_pressed_no_signal(j==page)
	minimap.visible=page==0
	map_report.visible=page in [1,2,3]
	map_info.visible=page==0
	if is_instance_valid(inspector_panel): inspector_panel.visible=page==4
	_report()

func _report():
	if stats.is_empty(): return
	map_info.text="%d × %d   ·   %s residents   ·   %s"%[stats.size,stats.size,_comma(engine.resident_count()),WEATHER[clampi(stats.weather,0,4)]]
	if overlay_index>=11 and overlay_index<11+COMMODITY_MAPS.size():
		map_info.text="Commodity: "+COMMODITY_MAPS[overlay_index-11]+" · 0 to cycle"
	if showing_height and map.hover.x>=0:
		map_info.text="Tile %d, %d   ·   Height %s"%[map.hover.x,map.hover.y,engine.inspect_tile(map.hover).get("relief" if map.relief_enabled else "altitude","—")]
	if tabs.size()==4:
		var eco_color:=Color("#e8eeee")
		if stats.starving_history>0: eco_color=Color("#ed655d")
		elif stats.unemployed_history>0: eco_color=Color("#ecd26c")
		for state in ["font_color","font_pressed_color","font_hover_color"]:
			tabs[3].add_theme_color_override(state,eco_color)
	if page in [1,2,3]:
		map_report.update_data(engine.sidebar_report(),page,finance_page)


func _panel(parent: Control, preset: Control.LayoutPreset, a: Vector2, b: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	panel.set_anchors_preset(preset, false)
	panel.offset_left = a.x
	panel.offset_top = a.y
	panel.offset_right = b.x
	panel.offset_bottom = b.y
	return panel


# Child reports retain the paused parent and its current drag position.
var window_stack:Array=[]
var window_positions:Dictionary={}

func _begin_window(heading:String):
	var prior:String=modal.get_meta("heading","") if is_instance_valid(modal) else ""
	if (prior.begins_with("CITY HALL") and heading in ["CITY ADVISORS","Local press"]) or (prior=="Local press" and heading.begins_with("The City Times —")):
		window_stack.append([modal,modal_body,civic.panel])
		modal=null
		modal_body=null
	else:
		_close_modal()
	modal=ColorRect.new()
	modal.set_meta("heading",heading)
	modal.color=Color.TRANSPARENT
	modal.theme=overlay_theme
	(hud if active else title).add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _dismiss_window():
	if window_stack.is_empty():
		_close_modal()
		return
	modal.hide()
	modal.queue_free()
	var previous:Array=window_stack.pop_back()
	modal=previous[0]
	modal_body=previous[1]
	if is_instance_valid(previous[2]):civic.panel=previous[2]

func _fit_window(win:Control):
	var bounds:Control=win.get_parent()
	var room:Vector2=(bounds.size-win.size*win.scale).max(Vector2.ZERO)
	var key:String=bounds.get_meta("heading")
	win.position=Vector2(window_positions.get(key,room*0.5)).clamp(Vector2.ZERO,room).round()

func _drag_title(handle:Control,win:Control):
	handle.mouse_filter=Control.MOUSE_FILTER_STOP
	handle.mouse_default_cursor_shape=Control.CURSOR_MOVE
	handle.tooltip_text="Drag to move"
	handle.gui_input.connect(func(event:InputEvent):
		if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
			var bounds:Control=win.get_parent()
			var room:Vector2=(bounds.size-win.size*win.scale).max(Vector2.ZERO)
			win.position=(win.position+event.relative*win.scale).clamp(Vector2.ZERO,room)
			window_positions[bounds.get_meta("heading")]=win.position)

func _open_modal(heading: String, width := 440, dismissible := true) -> VBoxContainer:
	_begin_window(heading)
	var window:=PanelContainer.new()
	window.name="Report"
	window.add_theme_stylebox_override("panel",UI.box(Color("#14252d"),Color("#05141c"),1,0,12,12))
	modal.add_child(window)
	var stack:=UI.column(window,8)
	var header:=UI.row(stack,3)
	var label:=UI.label("  "+heading,19,Color("#edf6f6"))
	label.add_theme_stylebox_override("normal",UI.box(Color("#20495a"),UI.BORDER,0,0))
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.clip_text=true
	header.add_child(label)
	_drag_title(label,window)
	if dismissible:header.add_child(UI.button("X",_dismiss_window))
	var scroll:=ScrollContainer.new()
	scroll.name="Contents"
	stack.add_child(scroll)
	modal_body=UI.column(scroll,9)
	modal_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	modal_body.custom_minimum_size.x=width
	var body:=modal_body
	var bounds:=modal
	var fit:=func():
		if not is_instance_valid(window) or not window.is_inside_tree():return
		var desired:=body.get_combined_minimum_size()
		scroll.custom_minimum_size=Vector2(minf(desired.x+20,maxf(bounds.size.x-42,100)),minf(desired.y+2,maxf(bounds.size.y-94,80)))
		window.reset_size()
		_fit_window(window)
	bounds.resized.connect(fit)
	body.minimum_size_changed.connect(fit)
	window.resized.connect(_fit_window.bind(window))
	fit.call_deferred()
	return body

func _close_modal() -> void:
	for previous in window_stack:
		previous[0].hide()
		previous[0].queue_free()
	window_stack.clear()
	if is_instance_valid(modal):
		modal.hide()
		modal.queue_free()
	modal = null
	modal_body = null


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


class Choice extends HBoxContainer:
	signal item_selected(index:int)
	var selected:int
	var choices:Array
	var value:=Label.new()
	func choose(step:int):
		selected=posmod(selected+step,choices.size())
		value.text=str(choices[selected])
		if step: item_selected.emit(selected)

func _options(container: Control, caption: String, items: Array, picked: int) -> Choice:
	var row := UI.row(container)
	var label := UI.label(caption)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var select:=Choice.new()
	select.choices=items
	select.selected=clampi(picked,0,items.size()-1)
	select.add_child(UI.button(" ‹ ",select.choose.bind(-1)))
	select.value.custom_minimum_size.x=162
	select.value.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	select.value.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	select.add_child(select.value)
	select.add_child(UI.button(" › ",select.choose.bind(1)))
	select.choose(0)
	row.add_child(select)
	return select

func _check(container: Control, caption: String, checked: bool, callback: Callable = Callable()) -> CheckButton:
	var result := CheckButton.new()
	result.text = caption
	result.button_pressed = checked
	if callback.is_valid():
		result.toggled.connect(callback)
	container.add_child(result)
	return result


func _wrapped(container: Control, text: String, width: int, color := UI.MUTED) -> Label:
	var label := UI.label(text, 15, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = width
	container.add_child(label)
	return label


func _open_new_city():
	_desktop("newgame")

func _open_scenario(name: String) -> void:
	var data := FileAccess.get_file_as_bytes("res://assets/opening/%s.scn.gz" % name)
	if data.is_empty():
		_show_error("Could not open scenario", "The scenario file is missing.")
		return
	var path := "user://scenario-import.scn.gz"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_show_error("Could not open scenario", "The save folder is unavailable.")
		return
	file.store_buffer(data)
	file.close()
	await _load_city(path)
	DirAccess.remove_absolute(path)


func _file_picker(saving: bool) -> void:
	var dialog := FileDialog.new()
	dialog_open = true
	dialog.title = "Save city" if saving else "Open City Evolution save"
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE if saving else FileDialog.FILE_MODE_OPEN_FILE
	dialog.filters = PackedStringArray(["*.scn.gz,*.sav,*.scn,*.gz ; City Evolution saves"])
	dialog.current_dir = ProjectSettings.globalize_path("user://")
	if saving:
		dialog.current_file = "City.scn.gz"
	add_child(dialog)
	dialog.canceled.connect(func():
		dialog_open = false
		dialog.queue_free())
	dialog.close_requested.connect(func():
		dialog_open = false
		dialog.queue_free())
	dialog.file_selected.connect(func(path: String):
		dialog_open = false
		dialog.queue_free()
		if saving:
			if not path.to_lower().ends_with(".gz"):
				path += ".scn.gz"
			_save_city(path)
		else:
			_load_city(path))
	dialog.popup_centered_clamped(Vector2i(860, 560), 0.95)


func _load_city(path: String) -> void:
	await _start_city("Opening city…", "Could not open city", engine.load_city.bind(ProjectSettings.globalize_path(path)), "City loaded")


func _resume_city() -> void:
	await _start_city("Opening city…", "Could not open city", func(): return "")


func _start_city(heading: String, failure: String, operation: Callable, message := "") -> void:
	if loading_city:
		return
	loading_city = true
	var started := Time.get_ticks_msec()
	var content := _open_modal(heading, 440, false)
	var status := _wrapped(content, "Preparing the simulation", 400)
	await get_tree().process_frame
	await get_tree().process_frame
	var error: String = operation.call()
	if not error.is_empty():
		loading_city = false
		_show_error(failure, error)
		return
	print("[startup] Simulation ready in %d ms" % (Time.get_ticks_msec() - started))
	_prepare_city_view()
	status.text = "Preparing visible terrain and buildings"
	var paths: Array[String] = map.first_view_sprites()
	art.prioritize(paths)
	while not art.is_ready(paths):
		await get_tree().process_frame
	_enter_city()
	loading_city = false
	print("[startup] City view ready in %d ms" % (Time.get_ticks_msec() - started))
	if not message.is_empty():
		_notice(message)


func _save_city(path: String) -> bool:
	if not city_open:
		return false
	engine.set_focus(map.center_tile())
	var error: String = engine.save_city(ProjectSettings.globalize_path(path))
	if error.is_empty():
		_notice("Saved " + path.get_file())
		return true
	else:
		_show_error("Could not save city", error)
		return false


func _show_error(title_text: String, message: String) -> void:
	var content := _open_modal(title_text)
	_wrapped(content, message, 420)


func _prepare_city_view() -> void:
	location_marker.hide()
	reference.hide()
	engine.advance(0,0) # establish the live holiday state before the first render
	stats = engine.snapshot()
	alerts.clear()
	modal_alerts.clear()
	announced_buildings.clear()
	recent_alerts.clear()
	alert_seconds=0
	if is_instance_valid(banner):banner.hide()
	previous_news=stats.headlines
	_refresh_catalogue(false)
	map.map_size = stats.size
	map.relief_enabled=bool(stats.get("relief_enabled",false))
	map.flat_planning=false
	_turn(0)
	map.center_world()
	map.center_on(stats.focus)
	map.mark_dirty()
	map.layer = 0
	property_map=false
	analysis_layer=0
	overlay_index=0
	map.property_view=false
	map.hide_buildings = false
	map.show_districts = stats.district_outlines
	map.survey_group = 0
	map.districts = engine.districts()
	map.darkness = float(stats.darkness) / 1000.0
	map.winter.reset()
	map.storm_fx.reset()
	map.atmosphere_initialized=false
	map.previous_view_ms=-1
	map.visual_time=0
	map.work_time=0.0
	_apply_sky()
	map.advance_atmosphere(0.0,true)
	weather_layer.reset_weather()


func _enter_city() -> void:
	_close_modal()
	_apply_graphics()
	map.show()
	map.update_view()
	active = true
	city_open = true
	hud.show()
	title.hide()
	weather_layer.show()
	_turn(0)
	overlay_index=0
	selected = INVALID_TILE
	zone_origin = INVALID_TILE
	map.zone_start = INVALID_TILE
	park_start = INVALID_TILE
	map.hover = INVALID_TILE
	build_drag = false
	pan_held = false
	last_flash = -1
	rain.stop()
	previous_weather = 0
	tick_accumulator = 0.0
	autosave_elapsed = 0.0
	_set_tool(QUERY)
	_set_speed(1)
	_collect_alerts()
	if stats.get("police_available",false) and stats.missing_funds>0 and alerts.is_empty() and modal_alerts.is_empty():
		_queue_alert("Missing public funds: $%s. Review police funding and courts under Law / Bank."%_comma(stats.missing_funds),true)
	_apply_sky()
	_refresh_hud(true)


func _back_to_title() -> void:
	if reference.visible: reference.toggle()
	_close_modal()
	active = false
	map.hide()
	hud.hide()
	location_marker.hide()
	weather_layer.hide()
	rain.stop()
	continue_city.disabled=false
	title_save.disabled=false
	title_save.modulate=Color.WHITE
	title_save.tooltip_text=""
	engine.set_focus(map.center_tile())
	title.show()


func _open_pause_menu() -> void:
	var content := _open_modal("City menu")
	content.add_child(UI.button("City alerts  ·  N",_alert_log))
	content.add_child(UI.button("Resume", _close_modal))
	content.add_child(UI.button("Budget", _open_budget))
	content.add_child(UI.button("The City Times",_city_times))
	content.add_child(UI.button("Weather", _open_weather))
	content.add_child(UI.button("Controls", _open_controls))
	content.add_child(UI.button("Pan", func(): _close_modal(); _set_tool(PAN)))
	content.add_child(UI.button("Save city…", func(): _file_picker(true)))
	content.add_child(UI.button("Load city", func(): _file_picker(false)))
	content.add_child(UI.button("Settings", _open_options))
	content.add_child(UI.button("Help", _open_help))
	content.add_child(UI.button("Return to title", _confirm_title))


func _confirm_title() -> void:
	var content := _open_modal("Return to title")
	_wrapped(content, "Save your city before returning to keep your progress.", 420)
	content.add_child(UI.button("Save city…", func(): _file_picker(true)))
	content.add_child(UI.button("Return to title", _back_to_title))


func _open_options():
	_desktop("options")

func _build_fps_overlay(layer:CanvasLayer):
	# Separate, mouse-transparent overlay, visible in the title, city and dialogs.
	var root:=_full_root(layer)
	fps_panel=_block(root,Rect2(-200,4,200,24),Control.PRESET_TOP_RIGHT)
	fps_panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	fps_panel.add_theme_stylebox_override("panel",UI.box(Color("#132c2bea"),UI.BORDER,1,0))
	fps_label=_text(fps_panel,Rect2(0,0,200,24),"",14)
	fps_label.add_theme_color_override("font_color",Color("#a4edb7"))
	_refresh_fps_overlay()

func _refresh_fps_overlay():
	if not is_instance_valid(fps_panel):return
	fps_panel.visible=show_fps
	fps_label.visible=show_fps
	# Only translate the two buttons while the counter is enabled.
	top_right_controls.offset_top=32.0 if show_fps else 4.0
	top_right_controls.offset_bottom=156.0 if show_fps else 128.0
	if show_fps:_sample_fps(false)

func _sample_fps(record:=true):
	var fps:=Engine.get_frames_per_second()
	fps_label.text="%d FPS  ·  %.1f ms"%[fps,1000.0/maxf(1.0,fps)] if fps>0 else "FPS —"
	if active and record:map_report.add_fps(fps)

func _set_show_fps(enabled:bool):
	show_fps=enabled
	_refresh_fps_overlay()
	_save_preferences()
	if is_instance_valid(modal) and modal.get_child_count()>0:
		var screen=modal.get_child(0)
		if screen.has_method("settings") and screen.page=="options":screen.settings()

func _confirm_renderer_switch():
	var actual:=RenderSettings.current()
	var target:=RenderSettings.alternate(actual)
	var content:=_open_modal("Graphics renderer",560)
	_wrapped(content,"Current: "+RenderSettings.active_label()+"\nSwitch to "+RenderSettings.label(target)+"? Godot must restart to change the renderer.",520)
	if city_open:_wrapped(content,"Your city will be saved separately and reopened at your current game speed. Existing save slots will not be overwritten.",520)
	if target==RenderSettings.VULKAN:_wrapped(content,"Experimental lightweight Vulkan renderer. OpenGL remains the reference. If the new window cannot start, your current window stays open.",520)
	content.add_child(UI.button("Apply and restart",_restart_renderer.bind(target)))
	content.add_child(UI.button("Cancel",_open_options))

func _renderer_startup()->bool:
	if renderer_handoff.token!="":
		var path:=RenderSettings.receipt(renderer_handoff.token)
		# A timed-out/abandoned request must not open a second game.
		if RenderSettings.read_receipt(path)!="pending":
			get_tree().quit()
			return false
		var actual:=RenderSettings.current()
		if not RenderSettings.matches(renderer_handoff.target):
			RenderSettings.write_receipt(path,"failed")
			get_tree().quit()
			return false
		renderer_preference=actual
		if renderer_handoff.resume:
			# Do not close the parent until the child has also reopened the city.
			await _restore_renderer_city()
			if not city_open:
				RenderSettings.write_receipt(path,"failed")
				get_tree().quit()
				return false
			await get_tree().process_frame
			await get_tree().process_frame
		if RenderSettings.read_receipt(path)!="pending" or not RenderSettings.write_receipt(path,"ready"):
			get_tree().quit()
			return false
		if renderer_handoff.resume:_complete_renderer_resume()
		return true
	if renderer_handoff.safe:
		_save_preferences()
		return true
	if renderer_handoff.boot!="":
		# The external launcher already chose the API before Godot started.
		# If Godot itself fell back, accept the running window and persist GL.
		var path:=RenderSettings.receipt(renderer_handoff.boot)
		if RenderSettings.read_receipt(path)=="pending":
			RenderSettings.write_receipt(path,"ready")
		if not RenderSettings.matches(renderer_handoff.target):
			renderer_preference=RenderSettings.current()
			_save_preferences()
			_show_error("Vulkan unavailable","Godot started using "+RenderSettings.active_label()+". The renderer setting has been restored to OpenGL.")
	# Never boot OpenGL merely to relaunch Vulkan. The packaged launchers
	# select the saved API. Direct editor/engine invocations retain their CLI API.
	return true

func _restore_renderer_city():
	if not FileAccess.file_exists(RenderSettings.RESUME):return
	await _load_city(RenderSettings.RESUME)
	if city_open:
		_set_speed(0)
		engine.set_policy("traffic",int(renderer_handoff.resume_traffic))

func _complete_renderer_resume():
	if city_open:_set_speed(renderer_handoff.resume_speed)

func _restart_renderer(target:String):
	if renderer_switching or not audio_available:return
	renderer_switching=true
	if city_open and not _save_city(RenderSettings.RESUME):
		renderer_switching=false
		return
	var actual:=RenderSettings.current()
	renderer_preference=target
	if not _save_preferences():
		renderer_preference=actual
		renderer_switching=false
		_show_error("Could not save renderer setting","The preferences file could not be written. No restart was attempted.")
		return
	var content:=_open_modal("Restarting graphics…",520,false)
	_wrapped(content,"Starting "+RenderSettings.label(target)+". The current window will remain open until the new renderer is ready.",480)
	var token:="%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var path:=RenderSettings.receipt(token)
	var pid:=-1
	if RenderSettings.write_receipt(path,"pending"):
		var exe:=RenderSettings.launch_path(OS.get_executable_path(),OS.get_environment("APPIMAGE"))
		var args:=RenderSettings.launch_args(target,token,city_open,OS.has_feature("editor") and not OS.has_feature("template"),ProjectSettings.globalize_path("res://"),DisplayServer.get_name(),speed,bool(engine.snapshot().get("traffic",true)) if city_open else true)
		pid=OS.create_process(exe,args)
	if pid>0:
		var deadline:=Time.get_ticks_msec()+60000
		while Time.get_ticks_msec()<deadline and is_inside_tree():
			var result:=RenderSettings.read_receipt(path)
			if result=="ready":
				DirAccess.remove_absolute(path)
				get_tree().quit()
				return
			if result=="failed" or not OS.is_process_running(pid):break
			await get_tree().create_timer(0.15).timeout
		# Invalidate late handoffs rather than killing unrelated processes.
	DirAccess.remove_absolute(path)
	renderer_preference=actual
	_save_preferences()
	renderer_switching=false
	_show_error("Renderer could not start","The requested renderer did not start successfully. Your city and current renderer are unchanged. You can try again in Settings.")

# Alpha 11.2 presets wrote the old keys automatically. Do not treat those
# values as a player's explicit request to remove city life.
func _load_animation_preferences(prefs:ConfigFile):
	actor_detail=clampi(int(prefs.get_value("video","city_actor_detail",2)),0,3)
	disable_animations=bool(prefs.get_value("video","disable_animations",false))

func _save_preferences() -> bool:
	if DisplayServer.get_name()!="headless":
		config.set_value("video","fullscreen",get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN])
		if get_window().mode==Window.MODE_WINDOWED:
			config.set_value("video","window_size",get_window().size)
	config.set_value("video","fps",show_fps)
	config.set_value("video",RenderSettings.PREF_KEY,renderer_preference)
	config.set_value("video","shadow_quality",shadow_quality)
	for key in ["graphics_preset","msaa_quality","fps_limit","vsync_enabled","terrain_detail","water_detail","vegetation_detail","weather_detail","disable_animations"]:
		config.set_value("video",key,get(key))
	config.set_value("video","city_actor_detail",actor_detail)
	for legacy_key in ["actor_detail","building_animations"]:
		if config.has_section_key("video",legacy_key):config.erase_section_key("video",legacy_key)
	config.set_value("audio","classic",playlist==CLASSIC)
	config.set_value("audio","track",track)
	config.set_value("audio", "effects", sound_on)
	config.set_value("audio", "music", music_on)
	config.set_value("audio", "music_volume", music_volume)
	config.set_value("audio", "effects_volume", effects_volume)
	if config.save("user://preferences.cfg")!=OK:
		push_warning("Could not write preferences.cfg")
		return false
	return true


func _open_controls() -> void:
	var content := _open_modal("Controls")
	for line in [
		"Left click  ·  Use selected tool",
		"Right drag  ·  Grab and pan the camera",
		"WASD, arrows or Shift + middle drag  ·  Pan",
		"Middle drag  ·  Orbit and tilt    Q / E  ·  Rotate",
		"F  ·  Free flight    Q / E  ·  Down / up    Shift  ·  Faster",
		"O  ·  Change projection    Home  ·  Recenter",
		"V  ·  Compare original sprites and 3D",
		"Mouse wheel or two-finger vertical scroll  ·  Zoom in / out",
		"Touchpad pinch  ·  Zoom in / out",
		"Screen edge  ·  Scroll; Ctrl while dragging  ·  Switch route bend",
		"Space  ·  Pause or resume the simulation",
		"F1  ·  Help browser    F10  ·  FPS counter",
		"F6  ·  City Hall    F7  ·  Budget    Shift + F7  ·  Cycle sky",
		"1–9  ·  Map overlays    0  ·  Commodity map    `  ·  Normal map    B  ·  Bulldoze",
		"F8  ·  Cycle shadows (off / medium / high)",
		"F5 or F12 / F9  ·  Quick save or quick load",
		"Esc  ·  Close panel or open city menu",
		"H  ·  Hide or show large buildings",
	]:
		content.add_child(UI.label(line))


func _resume_save() -> String:
	var recent := ""
	var candidates:=[QUICK_SAVE,AUTO_SAVE,LEGACY_RENDERER_RESUME]
	for i in 6: candidates.append("user://Slot %d.scn.gz"%(i+1))
	for candidate: String in candidates:
		if FileAccess.file_exists(candidate):
			if recent.is_empty() or FileAccess.get_modified_time(candidate) > FileAccess.get_modified_time(recent):
				recent = candidate
	return recent


func _open_help(topic := "help") -> void:
	var content := _open_modal("City Evolution help", 580)
	var browser := Help.new()
	content.add_child(browser)
	browser.show_topic(topic)


func _refresh_catalogue(announce: bool) -> void:
	var unlocked := PackedStringArray()
	for row: Dictionary in engine.catalogue():
		var id: int = row.id
		if row.unlocked and not announced_buildings.has(id):
			announced_buildings[id]=true
			if announce: unlocked.append(row.name)
		catalogue[id] = row
		if build_panel.visible and build_buttons.has(id):
			_build_button_status(build_buttons[id], row)
	if not unlocked.is_empty():
		var message:="Now available · " + ", ".join(unlocked)
		_notice(message)
		_queue_modal_alert({"title":"New Buildings and Tools","text":"Available in the build menu:\n"+"\n".join(unlocked),"icon":"invention"})


func _build_button_status(button: Button, item: Dictionary) -> void:
	button.tooltip_text = "%s · %d × %d · $%s" % [item.name,item.size,item.size,_comma(item.cost)]
	if item.get("fixed_upkeep",0)>0:
		button.tooltip_text+=" · $%s/month even if idle"%_comma(item.fixed_upkeep)
	if item.has("tech"):
		button.tooltip_text+=" · Tech %.1f%%"%item.tech
	if not item.unlocked and not str(item.reason).is_empty():
		button.tooltip_text += "\n" + item.reason
	if item.id==19: button.tooltip_text+="\nShift + click for Park (Pond)"
	button.disabled = not item.unlocked
	button.modulate = Color.WHITE if item.unlocked else Color(0.45,0.48,0.49,0.72)


func _highlight():
	for cat in category_buttons:
		category_buttons[cat].set_pressed_no_signal(cat==drawer if build_panel.visible else current_tool in TOOLS[cat])

func _open_build_group(category: String) -> void:
	if build_panel.visible and drawer==category:
		build_panel.hide()
		return
	drawer=category
	_clear(build_panel)
	build_buttons.clear()
	var ids:Array=TOOLS[category]
	build_panel.size.y=66+80*ceili(ids.size()/3.0)
	_text(build_panel,Rect2(12,0,255,36),category.to_upper(),18).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_text(build_panel,Rect2(12,36,296,24),"Choose a building or route",13).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	_key(build_panel,Rect2(278,4,34,30),"×",build_panel.hide)
	for i in ids.size():
		var id:int=ids[i]
		var rect:=Rect2(17+99*(i%3),62+80*floori(i/3.0),88,76)
		var tip:String={0:"Inspect",-1:"Bulldoze",-2:"Water",-3:"Evacuate",-10:"Raise",-11:"Lower",-12:"Level"}.get(id,"")
		var b:=_key(build_panel,rect,tip,_pick_build_tool.bind(id) if id>0 else _set_tool.bind(id),"plate",ICONS[id],id)
		b.toggle_mode=true
		b.set_pressed_no_signal(id==current_tool)
		if catalogue.has(id): _build_button_status(b,catalogue[id])
		if id in [-10,-11,-12]:
			b.disabled=not map.relief_enabled
			b.tooltip_text="Drag to sculpt. [ / ] changes brush size; Esc cancels the stroke." if map.relief_enabled else "Requires a natural relief world."
		if id==0:b.tooltip_text="Inspect (X)"
		b.gui_input.connect(_icon_input.bind(id))
		build_buttons[id]=b
	build_panel.show()
	_highlight()

func _pick_build_tool(id: int) -> void:
	if id==19 and Input.is_key_pressed(KEY_SHIFT): id=50
	if catalogue.has(id) and not catalogue[id].unlocked:
		_notice(str(catalogue[id].reason))
		return
	_set_tool(id)
	_offer_survey(id,false)


func _offer_survey(id:int,from_map:bool=false):
	var info: Dictionary = engine.survey_info(id)
	if info.is_empty() or info.done or (not info.qualified and not from_map):
		return
	var content := _open_modal("%s deposit survey" % SURVEY_GROUPS[id])
	_wrapped(content, "Survey the map for $%s to discover %s deposits. Results remain available in this city." % [_comma(info.cost),SURVEY_GROUPS[id].to_lower()], 420)
	if not info.funded:
		_wrapped(content, "The city needs more cash to purchase this survey.", 420)
	var survey := UI.button("Yes — buy survey", func():
		var error: String = engine.buy_survey(id)
		_close_modal()
		map.overlay_hash=-1
		map.mark_dirty()
		_refresh_hud(true)
		_notice("Survey complete · Deposits highlighted" if error.is_empty() else error))
	survey.disabled = not info.funded
	content.add_child(survey)
	content.add_child(UI.button("No",_close_modal))


func _set_tool(id: int) -> void:
	current_tool = id
	_end_brush()
	_cancel_route()
	_highlight()
	map.inspecting = id == QUERY
	park_start = INVALID_TILE
	map.survey_group = id if SURVEY_GROUPS.has(id) else 0
	map.mark_dirty()
	build_panel.hide()
	zone_origin = INVALID_TILE
	map.zone_start = INVALID_TILE
	map.zone_type = district_type if id==DISTRICT_ZONE else (9 if id==MAYOR_ZONE else 0)
	map.can_place=true
	map.centered_footprint=id in [-10,-11,-12]
	map.footprint = int(catalogue[id].size) if catalogue.has(id) else (BRUSH_SIZES[brush_index] if map.centered_footprint else 1)
	brush_preview_tile=INVALID_TILE
	map.hover=INVALID_TILE
	map.coverage_key=0
	if id in [60,61,117]:
		map.layer = 2 if id==60 else (3 if id==61 else 4)
		map.mark_dirty()
	elif id > 0 and map.layer > 1:
		map.layer = 0
		map.mark_dirty()
	var labels := {QUERY: "Query Tool", BULLDOZE: "Bulldoze", FLOOD: "Water", EVACUATE: "Evacuate", PAN: "Pan", MAYOR_ZONE: "Mayor’s work area", DISTRICT_ZONE: "Draw district",-10:"Raise terrain",-11:"Lower terrain",-12:"Level terrain"}
	tool_label.text = catalogue[id].name if catalogue.has(id) else labels.get(id, "")
	if id in [-10,-11,-12]:_brush_caption()


func _set_speed(id: int) -> void:
	speed = id
	if speed > 0:
		last_speed = speed
	tick_accumulator = 0.0
	for i in speed_buttons.size():
		speed_buttons[i].set_pressed_no_signal(i == speed)


func _process(delta: float) -> void:
	art.pump()
	_finish_background_audio()
	fps_sample_elapsed+=delta
	if fps_sample_elapsed>=0.25:
		fps_sample_elapsed=0
		if show_fps or active:_sample_fps()
	if renderer_switching or loading_city or not active:
		return
	_show_alerts(delta)
	weather_layer.holiday_tick(delta)
	_update_rain_fade()
	if not dialog_open and not is_instance_valid(modal):
		var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		direction += Vector2(int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W)))
		if not map.fly and not pan_held and not orbit_held and get_window().has_focus():
			var point := get_viewport().get_mouse_position()
			var bounds := get_viewport().get_visible_rect()
			if bounds.has_point(point):
				var edge := Vector2(float(point.x >= bounds.size.x-8)-float(point.x<8),float(point.y>=bounds.size.y-8)-float(point.y<8))
				direction += edge
		var vertical := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
		if direction != Vector2.ZERO or vertical != 0:
			map.move_camera(direction,vertical,delta)
		var over_ui := get_viewport().gui_get_hovered_control()
		var candidate := map.tile_under_pointer() if over_ui == null and not pan_held and current_tool != PAN else INVALID_TILE
		if current_tool==QUERY and candidate!=map.hover:
			var hit:Dictionary=engine.inspect_tile(candidate) if candidate.x>=0 else {}
			candidate=hit.get("anchor",candidate)
			map.footprint=maxi(1,hit.get("size",1))
		if build_drag:
			var end:=map.tile_under_pointer()
			if over_ui==null and _valid_tile(end):
				_update_route(end)
			else:
				map.clear_route()
				route_end=INVALID_TILE
		if current_tool in [-10,-11,-12] and (candidate!=brush_preview_tile or int(stats.get("money",0))!=brush_preview_money):
			_preview_brush(candidate)
		if terrain_drag and over_ui==null and _valid_tile(candidate):_drag_brush(candidate)
		if candidate != map.hover:
			map.hover = candidate
			if showing_height: _report()
			if current_tool == PARK:
				var start := candidate if park_start == INVALID_TILE else park_start
				map.can_place = engine.park_check(start, candidate).is_empty()
			elif current_tool in [DISTRICT_ZONE,MAYOR_ZONE]:
				var start:=candidate if park_start==INVALID_TILE else park_start
				map.can_place=_valid_tile(candidate) and _valid_tile(start)
				if current_tool==DISTRICT_ZONE:
					map.can_place=map.can_place and engine.districts().size()<12 and (park_start==INVALID_TILE or (candidate.x!=start.x and candidate.y!=start.y))
			elif current_tool not in [-10,-11,-12]:
				map.can_place = (current_tool <= 0 and current_tool not in [-10,-11,-12]) or engine.build_check(current_tool, candidate).is_empty()
	else:
		map.hover = INVALID_TILE

	# Coverage mirrors the native group and path rules, not a guessed radius.
	if current_tool>0 and map.hover!=INVALID_TILE and not is_instance_valid(modal):
		map.show_coverage(current_tool,map.hover,false)
	elif current_tool==QUERY and page==4 and _valid_tile(selected) and not is_instance_valid(modal):
		map.show_coverage(0,selected,true)
	else: map.show_coverage(0,INVALID_TILE,false)

	animation_accumulator += delta
	if not dialog_open and not is_instance_valid(modal):
		tick_accumulator += delta * SPEEDS[speed]
		if speed > 0 and not stats.ended:
			map.work_time += delta * 1000.0
			autosave_elapsed += delta
			if autosave_elapsed >= AUTO_SAVE_SECONDS:
				autosave_elapsed = 0.0
				_save_city(AUTO_SAVE)
	if animation_accumulator >= 1.0 / 30.0:
		var days := mini(floori(tick_accumulator), 8) if not is_instance_valid(modal) and not dialog_open else 0
		tick_accumulator -= days
		engine.set_policy("season_running", int(speed > 0 and not stats.ended and not dialog_open and not is_instance_valid(modal)))
		var elapsed_ms:=roundi(animation_accumulator * 1000.0)
		# Native street paths advance even when the calendar is paused. Use
		# that same elapsed clock for the 3D gait/pose, not the seasonal clock.
		map.visual_time=(map.visual_time+clampi(elapsed_ms,0,250))%3600000
		var error: String = engine.advance(days, elapsed_ms)
		animation_accumulator = 0.0
		if not error.is_empty():
			_set_speed(0)
			_notice(error)
		stats = engine.snapshot()
		_apply_sky()
		# Animation-only ticks advance actors, not the static city geometry.
		# Actual simulation days and editing tools request a terrain refresh.
		if days>0:map.mark_dirty()
		if map.show_districts and days > 0:
			map.districts = engine.districts()
		if days > 0:
			_refresh_catalogue(true)
			if current_tool==PARK and park_start != INVALID_TILE and map.hover != INVALID_TILE:
				map.can_place = engine.park_check(park_start, map.hover).is_empty()
			_collect_alerts()
		map.update_view()
	refresh_accumulator += delta
	if refresh_accumulator >= 0.65:
		refresh_accumulator = 0.0
		_refresh_hud(true)


func _apply_graphics():
	_apply_shadow_quality()
	map.terrain_detail=terrain_detail
	map.water_detail=water_detail
	map.actor_detail=actor_detail
	if map.vegetation_detail!=vegetation_detail:
		map.vegetation_detail=vegetation_detail
		map.mark_dirty()
	map.set_animations_disabled(disable_animations)
	weather_layer.set_animations_disabled(disable_animations)
	weather_layer.detail=weather_detail
	get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][msaa_quality]
	Engine.max_fps=[0,30,60,120][fps_limit]
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED)

func _set_graphics_preset(index:int):
	graphics_preset=clampi(index,0,3)
	shadow_quality=[0,1,2,2][graphics_preset]
	terrain_detail=graphics_preset
	water_detail=graphics_preset
	vegetation_detail=graphics_preset
	weather_detail=graphics_preset
	msaa_quality=2 if graphics_preset==3 else 0
	_apply_graphics()
	_save_preferences()

func _graphics_choice(body:Control, caption:String, key:String, values:Array):
	_options(body,caption,values,int(get(key))).item_selected.connect(func(index:int):
		set(key,index)
		_apply_graphics()
		_save_preferences())

func _open_graphics():
	var body:=_open_modal("Graphics quality",540)
	_options(body,"Apply preset",QUALITY_NAMES,graphics_preset).item_selected.connect(func(index:int):
		_set_graphics_preset(index)
		_open_graphics.call_deferred())
	_graphics_choice(body,"Shadows","shadow_quality",["Off","Medium","High"])
	_graphics_choice(body,"Terrain detail","terrain_detail",["Low","Medium","High","Ultra"])
	_graphics_choice(body,"Water detail","water_detail",["Low","Medium","High","Ultra"])
	_graphics_choice(body,"Traffic detail","actor_detail",["Low","Medium","High","Ultra"])
	_graphics_choice(body,"Vegetation detail","vegetation_detail",["Low","Medium","High","Ultra"])
	_graphics_choice(body,"Precipitation detail","weather_detail",["Low","Medium","High","Ultra"])
	_graphics_choice(body,"Anti-aliasing (MSAA)","msaa_quality",["Off","2×","4×"])
	_graphics_choice(body,"Frame rate limit","fps_limit",["Unlimited","30 FPS","60 FPS","120 FPS"])
	_check(body,"VSync",vsync_enabled,func(on:bool):vsync_enabled=on;_apply_graphics();_save_preferences())
	_check(body,"Disable animations (not recommended)",disable_animations,func(on:bool):disable_animations=on;_apply_graphics();_save_preferences())
	_wrapped(body,"Animations are on by default in every preset. Disabling them hides moving traffic and decorative effects and holds machinery still; simulation and night lighting continue.",540)
	_wrapped(body,"Changes apply immediately and are saved. OpenGL remains the reference renderer; Vulkan is experimental.",540)
	body.add_child(UI.button("Back to settings",_open_options))

func _open_freight():
	var d:Dictionary=engine.freight_report()
	var body:=_open_modal("Goods & freight",690)
	_wrapped(body,"Stock ready for the next day: Goods %s · Labor %s" % [_readiness(d.goods_ready),_readiness(d.labor_ready)],690)
	if d.day<0:
		_wrapped(body,"No recorded freight day yet. Run the simulation for one day.",690)
	else:
		_wrapped(body,"Latest completed warehouse pass · Day %d · %d of %d warehouses connected" % [d.day,d.connected,d.warehouses],690)
		var grid:=GridContainer.new()
		grid.columns=5
		body.add_child(grid)
		for title_text in ["Commodity","Local cart","Route cargo","Capacity used","Full tiles"]:
			grid.add_child(UI.label(title_text,15))
		for row in d.rows:
			for value in [row.name,_comma(row.cart),_comma(row.route),"%s / %s" % [_comma(row.used),_comma(row.capacity)],str(row.saturated)]:
				grid.add_child(UI.label(str(value),15))
		_wrapped(body,"Capacity counts commodity-specific road/rail tile usage, not the number of goods delivered. Local market deliveries are not warehouse route traffic.",690)
	for a in engine.advice():
		var title_text:String=a.title
		if not title_text.to_lower().contains("goods") and not title_text.to_lower().contains("labor"):continue
		_wrapped(body,title_text+": "+a.text,690)
		for location in a.locations.slice(0,5):
			var tile:Vector2i=location
			body.add_child(UI.button("Visit (%d, %d)" % [tile.x,tile.y],_focus_advice.bind(tile)))
	body.add_child(UI.button("Refresh",_open_freight))

func _readiness(value:int)->String:
	return "N/A" if value<0 else "%.1f%%" % (value/10.0)

func _apply_shadow_quality():
	map.sun.shadow_enabled=shadow_quality>0
	map.sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if shadow_quality==1 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	map.sun.directional_shadow_max_distance=65 if shadow_quality==1 else 90

func _update_rain_fade():
	if not audio_available or not sound_on:
		if rain.playing:rain.stop()
		return
	var fade:float=weather_layer.rain_opacity
	if fade>0.01 or weather_layer.weather in [2,3]:
		if not rain.playing:rain.play()
		rain.volume_db=-23.0+_effect_gain(effects_volume)+linear_to_db(maxf(fade,0.0001))
	elif rain.playing:rain.stop()

func _apply_sky() -> void:
	map.darkness = float(stats.darkness) / 1000.0
	map.castle_tile=stats.get("castle",INVALID_TILE)
	map.castle_visit=stats.get("castle_visit",INVALID_TILE)
	map.mayor_zone_start=stats.mayor_zone_start
	map.mayor_zone_end=stats.mayor_zone_end
	if stats.mayor_district>=0 and stats.mayor_district<map.districts.size():
		map.mayor_zone_start=map.districts[stats.mayor_district].start
		map.mayor_zone_end=map.districts[stats.mayor_district].end
	map.snow = clampf(stats.snow / 12000.0, 0, 1)
	map.weather = stats.weather
	map.festive=stats.get("holiday",false)
	map.models.mat.set_shader_parameter("visual_season",int(stats.display_season))
	map.people_visible=stats.get("pedestrians",true)
	weather_layer.weather = stats.weather
	weather_layer.visual_time = stats.time
	weather_layer.lightning = stats.flash >= 0 and reference.visible and not disable_animations
	weather_layer.queue_redraw()
	if stats.weather != previous_weather:
		previous_weather = stats.weather
		if audio_available and sound_on and previous_weather in [2, 3] and not rain.playing:
			rain.volume_db=-80.0
			rain.play()
	if stats.flash >= 0 and stats.flash != last_flash:
		last_flash = stats.flash
		if not disable_animations:map.storm_fx.strike(int(stats.flash),map.focus,map.map_size,map.camera)
		_effect("Thunder.wav", -13.0)


# Treat traditional wheel notches and high-resolution trackpad scrolling alike.
func _zoom_input(event: InputEvent) -> bool:
	var factor:=1.0
	if event is InputEventMouseButton and event.pressed:
		if event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			return false
		var steps:float=event.factor
		if not is_finite(steps) or steps<=0.0:
			steps=1.0
		var direction:=1.0 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1.0
		factor=pow(1.18 if map.fly else 1.15,direction*minf(steps,4.0))
	elif event is InputEventPanGesture:
		# Some desktop backends emit native two-finger gestures instead of wheel events.
		# Match vertical scroll direction; leave horizontal scrolling alone.
		if not event.delta.is_finite() or is_zero_approx(event.delta.y) or absf(event.delta.x)>absf(event.delta.y):
			return false
		factor=pow(1.18 if map.fly else 1.15,clampf(-event.delta.y,-4.0,4.0))
	elif event is InputEventMagnifyGesture:
		if not is_finite(event.factor) or event.factor<=0.0:
			return false
		factor=clampf(event.factor,0.25,4.0)
	else:
		return false
	map.zoom_by(factor,not map.fly)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if renderer_switching or loading_city or dialog_open:
		return
	if not active:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE and is_instance_valid(modal):
			_close_modal()
			get_viewport().set_input_as_handled()
		return
	if not is_instance_valid(modal) and _zoom_input(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not is_instance_valid(modal):
		location_marker.hide()
	if map.fly and event is InputEventMouseMotion:
		map.orbit(event.relative)
		return
	if map.fly and event is InputEventMouseButton:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if map.fly and event.keycode in [KEY_F,KEY_ESCAPE]:
			map.toggle_fly()
			_notice("City camera restored")
			return
		if event.keycode == KEY_CTRL and build_drag:
			route_y_first=not route_y_first
			route_end=INVALID_TILE
			return
		if event.keycode == KEY_ESCAPE:
			if terrain_drag:
				_end_brush()
			elif build_drag:
				_cancel_route()
			elif park_start!=INVALID_TILE:
				park_start=INVALID_TILE
				map.zone_start=INVALID_TILE
			elif is_instance_valid(modal):
				_dismiss_window()
			elif build_panel.visible:
				build_panel.hide()
			elif current_tool!=QUERY:
				_set_tool(QUERY)
			else:
				_open_pause_menu()
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(modal):
			return
		match event.keycode:
			KEY_F:
				if not pan_held and not orbit_held and not build_drag and park_start==INVALID_TILE:
					map.toggle_fly()
					_notice("Fly   ·   Mouse to look   ·   WASD to move   ·   Q/E down/up   ·   F to return")
			KEY_V:
				if analysis_layer>0:
					_analysis_layer(0)
					_map_mode(0)
					return
				reference.toggle()
				_notice("Original sprite comparison · V to return to 3D" if reference.visible else "3D camera")
			KEY_N: _alert_log()
			KEY_L: _analysis_layer((analysis_layer+1)%7)
			KEY_O: map.projection()
			KEY_HOME: map.center_world()
			KEY_F1:
				if map.fly: map.toggle_fly()
				_open_help()
			KEY_SPACE: _set_speed(last_speed if speed == 0 else 0)
			KEY_F6: _open_mayor()
			KEY_F7:
				if event.shift_pressed:
					engine.set_policy("sky",(int(engine.snapshot().sky_mode)+1)%3)
					_notice("Sky: "+["Automatic cycle","Permanent day","Permanent night"][int(engine.snapshot().sky_mode)])
				else: _open_budget()
			KEY_B: _set_tool(BULLDOZE)
			KEY_X: _set_tool(QUERY)
			KEY_T:
				map.toggle_flat_planning()
				_refresh_hud(true)
				_notice("Flat planning" if map.flat_planning else "Natural terrain")
			KEY_BRACKETLEFT,KEY_BRACKETRIGHT:
				if current_tool in [-10,-11,-12] and not terrain_drag:
					brush_index=clampi(brush_index+(1 if event.keycode==KEY_BRACKETRIGHT else -1),0,BRUSH_SIZES.size()-1)
					map.footprint=BRUSH_SIZES[brush_index]
					brush_preview_tile=INVALID_TILE
					_brush_caption()
			KEY_BACKSLASH:
				if map.relief_enabled:_set_tool(-12)
			KEY_QUOTELEFT: _map_mode(0)
			KEY_0: _commodity_map()
			KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
				_map_mode(event.keycode-KEY_0)
			KEY_F8:
				shadow_quality=(shadow_quality+1)%3
				_apply_shadow_quality()
				_save_preferences()
				_notice("Shadows: "+["Off","Medium","High"][shadow_quality])
			KEY_F5,KEY_F12: _save_city(QUICK_SAVE)
			KEY_F9:
				if map.fly: map.toggle_fly()
				if FileAccess.file_exists(QUICK_SAVE):
					_load_city(QUICK_SAVE)
				else:
					_notice("No quick save yet")
			KEY_H:
				map.hide_buildings = not map.hide_buildings
				map.mark_dirty()
			_: return
		get_viewport().set_input_as_handled()
	if is_instance_valid(modal):
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_MIDDLE:
				orbit_held = not event.shift_pressed
				pan_held = event.shift_pressed
			MOUSE_BUTTON_LEFT:
				drag_tile = map.tile_under_pointer()
				if current_tool==QUERY and event.double_click and _market_at(drag_tile):
					get_viewport().set_input_as_handled()
					return
				if current_tool in [-10,-11,-12] and _valid_tile(drag_tile):
					terrain_drag=true
					brush_visited.clear()
					brush_last=INVALID_TILE
					_drag_brush(drag_tile)
				elif current_tool in [1,7,9,11,60,61,117,BULLDOZE,FLOOD] and _valid_tile(drag_tile):
					build_drag=true
					route_origin=drag_tile
					route_y_first=event.ctrl_pressed
					_update_route(drag_tile)
				elif current_tool == PAN:
					pan_held = true
				elif current_tool in [PARK,MAYOR_ZONE,DISTRICT_ZONE] and _valid_tile(drag_tile):
					if park_start == INVALID_TILE:
						park_start = drag_tile
						map.zone_start = drag_tile
				else:
					_use_tool(drag_tile, current_tool)
			MOUSE_BUTTON_RIGHT: pan_held=true; _cancel_route(); _end_brush()
			_: return
		get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		if orbit_held:
			map.orbit(event.relative)
		elif pan_held:
			map.pan(event.relative)
		elif build_drag:
			_update_route(map.tile_under_pointer())


func _input(event: InputEvent) -> void:
	if renderer_switching:
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F10 and is_instance_valid(fps_panel):
		_set_show_fps(not show_fps)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion and active and not map.fly and (pan_held or orbit_held):
		if pan_held: map.pan(event.relative)
		else: map.orbit(event.relative)
		get_viewport().set_input_as_handled()
		return
	# Finalize map drags even when a pointer is released over the HUD.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT] or (event.button_index == MOUSE_BUTTON_LEFT and current_tool == PAN):
			pan_held = false
			orbit_held = false
		if event.button_index == MOUSE_BUTTON_LEFT:
			_end_brush()
			if park_start != INVALID_TILE:
				var end: Vector2i = map.tile_under_pointer()
				# Releasing over HUD cancels the preview.
				if get_viewport().gui_get_hovered_control() == null and not is_instance_valid(modal) and _valid_tile(end):
					if current_tool==PARK:
						_place_park(park_start,end)
					elif current_tool==DISTRICT_ZONE:
						_finish_district(park_start,end)
					elif current_tool==MAYOR_ZONE and _valid_tile(end):
						engine.set_mayor_zone(park_start,end)
						_set_tool(QUERY)
						_open_mayor(3)
				if _valid_tile(end) or get_viewport().gui_get_hovered_control()!=null or is_instance_valid(modal):
					park_start = INVALID_TILE
					map.zone_start = INVALID_TILE
				else:_notice("Select a valid end tile, or press Escape to cancel")
			if build_drag and get_viewport().gui_get_hovered_control()==null and not is_instance_valid(modal):
				_commit_route(map.tile_under_pointer())
			_cancel_route()
			drag_tile = INVALID_TILE


func _place_park(start: Vector2i, end: Vector2i) -> void:
	var error: String = engine.build_park(start, end)
	if not error.is_empty():
		_notice(error)
		return
	var dimensions := (end - start).abs() + Vector2i.ONE
	map.mark_dirty()
	_notice("Built a %d × %d City Park" % [dimensions.x, dimensions.y])
	_effect("Build1.wav", -11.0)


func _valid_tile(tile:Vector2i)->bool:
	return tile.x>=1 and tile.y>=1 and tile.x<map.map_size-1 and tile.y<map.map_size-1

func _route_tiles(a:Vector2i,b:Vector2i,y_first:bool,area:=false)->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	if not _valid_tile(a) or not _valid_tile(b): return result
	if area:
		for y in range(mini(a.y,b.y),maxi(a.y,b.y)+1):
			for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1): result.append(Vector2i(x,y))
		return result
	var p:=a
	result.append(p)
	while p!=b:
		if p.y!=b.y and (y_first or p.x==b.x): p.y+=signi(b.y-p.y)
		else: p.x+=signi(b.x-p.x)
		result.append(p)
	return result

func _route_allowed(tile:Vector2i)->bool:
	return current_tool<=0 or engine.build_check(current_tool,tile).is_empty()

func _update_route(end:Vector2i):
	if not _valid_tile(end) or route_origin==INVALID_TILE:
		map.clear_route()
		route_end=INVALID_TILE
		return
	if end==route_end:return
	route_end=end
	var tiles:=_route_tiles(route_origin,end,route_y_first,current_tool==BULLDOZE)
	var valid:=PackedByteArray()
	for tile in tiles: valid.append(int(_route_allowed(tile)))
	map.show_route(tiles,valid)

func _commit_route(end:Vector2i):
	var tiles:=_route_tiles(route_origin,end,route_y_first,current_tool==BULLDOZE)
	var built:=0
	# Like the desktop renderer, skip blocked tiles without abandoning the remainder.
	for tile in tiles:
		if _route_allowed(tile):
			if engine.edit_tile(current_tool,tile,map.layer).is_empty(): built+=1
	if built:
		if current_tool in [7,9,11]: engine.grade_routes(Rect2i(route_origin.min(end), (route_origin-end).abs()+Vector2i.ONE))
		map.mark_dirty()
		_effect("Build1.wav",-6.0)
		_notice("%d tiles edited"%built)

func _cancel_route():
	build_drag=false
	route_origin=INVALID_TILE
	route_end=INVALID_TILE
	map.clear_route()

func _brush_caption():
	var n:int=BRUSH_SIZES[brush_index]
	tool_label.text="%s %d×%d" % [{-10:"Raise",-11:"Lower",-12:"Level"}.get(current_tool,"Terrain"),n,n]

func _preview_brush(tile:Vector2i):
	brush_preview_tile=tile
	brush_preview_money=int(stats.get("money",0))
	if not _valid_tile(tile):
		map.can_place=false
		return
	var plan:Dictionary=engine.terrain_brush(current_tool,tile,BRUSH_SIZES[brush_index],false)
	map.can_place=plan.error.is_empty()
	_notice("Brush cost $%s · [ / ] size" % _comma(plan.cost) if map.can_place else plan.error)

func _end_brush():
	terrain_drag=false
	brush_last=INVALID_TILE
	brush_visited.clear()

func _drag_brush(tile:Vector2i):
	if tile==brush_last:return
	# Spaced stamps avoid repeatedly charging nearly the same area.
	var n:int=BRUSH_SIZES[brush_index]
	if brush_last!=INVALID_TILE and maxi(absi(tile.x-brush_last.x),absi(tile.y-brush_last.y))<n:return
	if brush_visited.has(tile):return
	brush_visited[tile]=true
	brush_last=tile
	var result:Dictionary=engine.terrain_brush(current_tool,tile,n,true)
	if result.error.is_empty():
		map.mark_dirty()
		_notice("Terrain changed · $%s" % _comma(result.cost))
	else:_notice(result.error)
	brush_preview_tile=INVALID_TILE

func _use_tool(tile: Vector2i, id: int, quiet := false) -> void:
	if tile.x < 1 or tile.y < 1 or tile.x >= map.map_size - 1 or tile.y >= map.map_size - 1:
		return
	if id == QUERY:
		_select(tile)
		return
	if id in [MAYOR_ZONE, DISTRICT_ZONE]:
		if zone_origin == INVALID_TILE:
			zone_origin = tile
			map.zone_start = tile
			_notice("Select the opposite corner")
		else:
			if id == DISTRICT_ZONE:
				_finish_district(zone_origin,tile)
			else:
				engine.set_mayor_zone(zone_origin, tile)
				_set_tool(QUERY)
				_open_mayor()
		return
	var error: String = engine.edit_tile(id, tile, map.layer)
	if error.is_empty():
		if not quiet:
			_effect("Build1.wav" if id > 0 or id==FLOOD else "Click.wav", -11.0)
		map.mark_dirty()
		if tile == selected:
			_refresh_inspector()
	elif not quiet:
		_notice(error)


# Independent of the status line, which hover help and simulation ticks replace.
var announced_buildings:Dictionary={}
const NOTIFICATION_SKINS:={
	"yesbutton":[preload("res://assets/images/gui/dialogs/yesbutton.png"),preload("res://assets/images/gui/dialogs/yesbutton-hover.png"),preload("res://assets/images/gui/dialogs/yesbutton-clicked.png")],
	"nobutton":[preload("res://assets/images/gui/dialogs/nobutton.png"),preload("res://assets/images/gui/dialogs/nobutton-hover.png"),preload("res://assets/images/gui/dialogs/nobutton-clicked.png")]
}
var modal_alerts:Array[Dictionary]=[]
var alerts:Array[String]=[]
var recent_alerts:Array[String]=[]
var previous_news:=PackedStringArray()
var banner:Panel
var banner_text:Label
var banner_review:Button
var banner_close:Button
var banner_layout_width:float=-1.0
var alert_seconds:=0.0

func _queue_alert(message:String,urgent:=false):
	if message.is_empty() or alerts.has(message):return
	recent_alerts.push_front(message)
	if recent_alerts.size()>64:recent_alerts.pop_back()
	if urgent and alert_seconds<=0:
		alerts.push_front(message)
	else:alerts.append(message)
	if alerts.size()>32:alerts.pop_back()

# Important simulation events use an acknowledged, paused dialog, just like
# the 2D game's DialogBuilder. News-only items remain non-blocking.
func _queue_modal_alert(event:Dictionary):
	var line:String=str(event.title)+": "+str(event.text)
	if modal_alerts.has(event):return
	modal_alerts.append(event)
	recent_alerts.push_front(line)
	if recent_alerts.size()>64:recent_alerts.pop_back()

func _notification_button(panel:Control,caption:String,rect:Rect2,action:Callable)->Button:
	var b:=UI.button(caption,action)
	if caption in ["OK","Later","Launch now"]:
		var stem:="nobutton" if caption=="Later" else "yesbutton"
		for i in 3:
			var state:String=["normal","hover","pressed"][i]
			var style:=StyleBoxTexture.new()
			style.texture=NOTIFICATION_SKINS[stem][i]
			b.add_theme_stylebox_override(state,style)
	else:
		for state in ["normal","hover","pressed"]:
			b.add_theme_stylebox_override(state,UI.box(Color("#202d9b") if state=="normal" else Color("#3e53cc"),Color("#8195e2"),1,4,6,2))
	_place(panel,b,rect)
	return b

func _show_modal_alert(event:Dictionary):
	_end_brush()
	# End any in-progress editing gesture before drawing an acknowledged
	# modal, and prevent a stale selection preview from flashing beneath it.
	_cancel_route()
	pan_held=false
	orbit_held=false
	held_tile=INVALID_TILE
	drag_tile=INVALID_TILE
	map.hover=INVALID_TILE
	_begin_window(event.title)
	modal.set_meta("notification",true)
	tick_accumulator=0.0
	var panel:=Panel.new()
	panel.name="Notification"
	# Assemble and size the popup offscreen; reveal it once the complete
	# layout is ready, rather than painting its first, unlaid-out frame.
	panel.hide()
	panel.clip_contents=true
	panel.add_theme_stylebox_override("panel",UI.box(Color("#14252d"),Color("#233840"),4,0))
	modal.add_child(panel)
	panel.size=Vector2(700,540)
	var bounds:=modal
	var fit:=func():
		if not is_instance_valid(panel):return
		panel.scale=Vector2.ONE*minf(1.0,minf((bounds.size.x-12)/700.0,(bounds.size.y-12)/540.0))
		_fit_window(panel)
	bounds.resized.connect(fit)
	fit.call()
	var cap:=ColorRect.new()
	cap.color=Color("#27443e")
	_place(panel,cap,Rect2(10,10,680,32))
	_drag_title(cap,panel)
	_text(panel,Rect2(10,10,680,32),event.title,22)
	var img:=TextureRect.new()
	img.texture=preload("res://assets/images/gui/dialogs/invention.png") if event.get("icon")=="invention" else (preload("res://assets/images/gui/dialogs/warning.png") if event.get("icon")=="warning" else preload("res://assets/images/gui/dialogs/info.png"))
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_place(panel,img,Rect2(26,230,64,64))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_place(panel,scroll,Rect2(104,45,572,416))
	var body:=UI.column(scroll,5)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var label:=UI.label(event.text,19,Color("#edf1ed"))
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x=548
	body.add_child(label)
	var loc:Vector2i=event.get("location",INVALID_TILE)
	if event.get("launch",false):
		_notification_button(panel,"Launch now",Rect2(185,493,145,30),func():
			engine.launch_rocket(loc)
			_close_modal())
		_notification_button(panel,"Later",Rect2(370,493,145,30),_close_modal)
	elif _valid_tile(loc):
		_notification_button(panel,"Go to location",Rect2(160,493,175,30),func():
			_focus_advice(loc))
		_notification_button(panel,"OK",Rect2(385,493,100,30),_close_modal)
	else:
		_notification_button(panel,"OK",Rect2(300,493,100,30),_close_modal)
	var reveal:=func():
		if not is_instance_valid(panel) or not is_instance_valid(bounds) or modal!=bounds:return
		fit.call()
		panel.show()
	reveal.call_deferred()
	_effect("Click.wav",-10.0)

func _collect_alerts():
	var scandal:=false
	var outbreak:=false
	for event:Dictionary in engine.take_messages():
		scandal=scandal or event.title=="Corruption scandal"
		outbreak=outbreak or event.title=="Pollution outbreak"
		_queue_modal_alert(event)
	# News is newest first, capped at 48. Match the previous prefix even
	# after rollover or when identical event text occurs in successive issues.
	var lines:PackedStringArray=stats.headlines
	if lines==previous_news:return
	var added:=lines.size()
	for i in lines.size():
		if lines.slice(i)==previous_news.slice(0,lines.size()-i):
			added=i
			break
	for i in range(added-1,-1,-1):
		var line:=lines[i]
		if line.begins_with("Year "):continue
		if line.begins_with("Corruption") and (scandal or not stats.get("police_available",false)):continue
		if outbreak and line.to_lower().contains("zombie"):continue
		_queue_alert(line,line.begins_with("Corruption") or line.begins_with("Election "))
	previous_news=lines

func _dismiss_alert():
	if not alerts.is_empty():alerts.pop_front()
	alert_seconds=0
	if is_instance_valid(banner):banner.hide()

# A PanelContainer with a wrapping label could briefly calculate its minimum
# height at zero width on the first alert, producing a full-height stripe.
# Give every child an explicit rectangle before making the panel visible.
func _create_alert_banner():
	banner=Panel.new()
	banner.name="CityAlerts"
	banner.hide()
	banner.clip_contents=true
	banner.add_theme_stylebox_override("panel",UI.box(Color("#122630fa"),Color("#cfad68"),1,3))
	hud.add_child(banner)
	banner_text=UI.label("",16,Color("#ffe0a1"))
	banner_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	banner_text.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	banner_text.max_lines_visible=6
	banner_text.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	banner.add_child(banner_text)
	banner_review=UI.button("Review",_alert_log)
	banner.add_child(banner_review)
	banner_close=UI.button("×",_dismiss_alert)
	banner.add_child(banner_close)
	banner_layout_width=-1.0

func _layout_alert_banner():
	var width:=clampf(hud.size.x-430,300,610)
	var review_size:=banner_review.get_combined_minimum_size()
	var close_size:=banner_close.get_combined_minimum_size()
	var text_width:=maxf(80.0,width-24.0-20.0-review_size.x-close_size.x)
	var font:=banner_text.get_theme_font("font")
	var font_size:=banner_text.get_theme_font_size("font_size")
	var measured:=font.get_multiline_string_size(banner_text.text,HORIZONTAL_ALIGNMENT_LEFT,text_width,font_size,6,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE)
	var line_height:=font.get_height(font_size)+banner_text.get_theme_constant("line_spacing")
	var height:=ceilf(maxf(maxf(review_size.y,close_size.y),minf(measured.y+6.0*banner_text.get_theme_constant("line_spacing"),line_height*6.0))+16.0)
	banner.size=Vector2(width,height)
	banner.position=Vector2(roundf((hud.size.x-width)*0.5),10)
	banner_text.position=Vector2(12,8)
	banner_text.size=Vector2(text_width,height-16)
	banner_review.position=Vector2(12+text_width+10,roundf((height-review_size.y)*0.5))
	banner_review.size=review_size
	banner_close.position=Vector2(width-12-close_size.x,roundf((height-close_size.y)*0.5))
	banner_close.size=close_size
	banner_layout_width=hud.size.x

func _show_alerts(delta:float):
	if not modal_alerts.is_empty() and not is_instance_valid(modal) and not dialog_open and not map.fly:
		if is_instance_valid(banner):banner.hide()
		_show_modal_alert(modal_alerts.pop_front())
		return
	if alerts.is_empty() or is_instance_valid(modal) or map.fly:
		if is_instance_valid(banner):banner.hide()
		return
	if not is_instance_valid(banner):_create_alert_banner()
	if alert_seconds<=0:
		alert_seconds=8.0
		banner_text.text=alerts[0]
		banner_layout_width=-1.0
	if banner_layout_width!=hud.size.x:_layout_alert_banner()
	banner.show()
	alert_seconds-=delta
	if alert_seconds<=0:_dismiss_alert()

# Locate reported incidents using their actual recorded coordinates. Water
# events may have many affected homes, so use current native advisor data.
func _alert_locations(line:String)->Array[Vector2i]:
	var found:Array[Vector2i]=[]
	var coords:=RegEx.new()
	coords.compile(r"\((\d+),\s*(\d+)\)")
	for hit in coords.search_all(line):
		var tile:=Vector2i(hit.get_string(1).to_int(),hit.get_string(2).to_int())
		if _valid_tile(tile) and not found.has(tile):found.append(tile)
	var lower:=line.to_lower()
	if lower.contains("water") or lower.contains("heat wave"):
		for issue:Dictionary in engine.advice():
			if not str(issue.title).to_lower().contains("water shortage"):continue
			for tile:Vector2i in issue.locations:
				if _valid_tile(tile) and not found.has(tile):found.append(tile)
	return found

func _alert_log():
	var body:=_open_modal("City alerts",540)
	var links:=UI.row(body)
	links.add_child(UI.button("Law / Bank",_open_budget.bind(3)))
	links.add_child(UI.button("City Times",_city_times))
	if recent_alerts.is_empty():_wrapped(body,"No alerts in this session.",520)
	var lines:=recent_alerts.duplicate()
	if not alerts.is_empty():
		lines.erase(alerts[0])
		lines.push_front(alerts[0])
	for line:String in lines:
		_wrapped(body,line,520,UI.TEXT)
		var places:=_alert_locations(line)
		for tile:Vector2i in places.slice(0,8):
			var site:Dictionary=engine.inspect_tile(tile)
			body.add_child(UI.button("Go to %s (%d, %d)"%[site.get("name","location"),tile.x,tile.y],_focus_advice.bind(tile)))
		if places.is_empty() and ("water" in line.to_lower() or "heat wave" in line.to_lower()):
			_wrapped(body,"No water shortage locations currently reported.",520,UI.MUTED)

func _notice(text: String) -> void:
	if is_instance_valid(news):
		news.text = text
		news.tooltip_text = text
		notice_until = Time.get_ticks_msec() + 5000


func _refresh_hud(refresh_map: bool) -> void:
	stats = engine.snapshot()
	var label := str(stats.city_name)
	var year := 1 + floori(float(stats.day) / 1200.0)
	var month := 1 + floori(float(int(stats.day) % 1200) / 100.0)
	hud_summary.text="%02d. %s %d"%[1+floori((int(stats.day)%100)*0.3),["Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"][month-1],year-1]
	hud_summary.tooltip_text=label
	cash.text=_comma(stats.money).replace(","," ")+" $"
	_report()
	if Time.get_ticks_msec() >= notice_until:
		var headlines: PackedStringArray = stats.headlines
		news.text = "Show information about selected building." if current_tool==QUERY else (headlines[0] if not headlines.is_empty() else "")
		news.tooltip_text = news.text
	if refresh_map:
		var hovered:=get_viewport().gui_get_hovered_control()
		if page==4 and (hovered==null or not inspector_panel.is_ancestor_of(hovered)): _refresh_inspector()
		var rgb: PackedByteArray = engine.map_overlay(overlay_index)
		var image := Image.create_from_data(stats.size, stats.size, false, Image.FORMAT_RGB8, rgb)
		if minimap.texture is ImageTexture and minimap.texture.get_width() == stats.size:
			minimap.texture.update(image)
		else:
			minimap.texture = ImageTexture.create_from_image(image)
		if analysis_layer>0:
			var overlay:PackedByteArray=engine.analysis_overlay(analysis_layer)
			var overlay_image:=Image.create_from_data(stats.size,stats.size,false,Image.FORMAT_RGBA8,overlay)
			map.set_property_overlay(ImageTexture.create_from_image(overlay_image))
		var generation:int=engine.map_revision()
		if generation!=overview_generation or not is_instance_valid(map.overview):
			overview_generation=generation
			var overview_image:Image=image if overlay_index==0 else Image.create_from_data(stats.size,stats.size,false,Image.FORMAT_RGB8,engine.map_overlay(0))
			if is_instance_valid(map.overview) and map.overview.material_override.albedo_texture.get_width()==stats.size:
				map.overview.material_override.albedo_texture.update(overview_image)
			else:
				map.set_overview(ImageTexture.create_from_image(overview_image))


func _minimap_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile := Vector2i(event.position / minimap.size * float(map.map_size))
		map.center_on(tile)
		minimap.accept_event()


func _select(tile: Vector2i) -> void:
	detail_index=posmod(detail_index+1,3) if page==4 and selected==tile else 0
	selected = tile
	_turn(4)
	_refresh_inspector()
	_inspection_sound(engine.inspect_tile(tile))


func _inspection_sample(data:Dictionary)->String:
	if data.get("id",-1)==62:
		return "ChurchBell.wav" if Time.get_ticks_msec()-last_church_bell>=1800 else "Click.wav"
	for resource in [data.get("sound_resource",""),data.get("base_resource","")]:
		var samples:Array=inspection_sounds.get(resource,[])
		if not samples.is_empty():return str(samples.pick_random())
	return "Click.wav"

func _inspection_sound(data:Dictionary):
	var file:=_inspection_sample(data)
	if not ResourceLoader.exists("res://assets/sounds/"+file):file="Click.wav"
	if file=="ChurchBell.wav":last_church_bell=Time.get_ticks_msec()
	_effect(file,-15.0 if file=="Click.wav" else -12.0)


func _refresh_inspector() -> void:
	_clear(inspector)
	var data: Dictionary = engine.inspect_tile(selected)
	if page!=4: return
	if data.is_empty():
		_turn(0)
		return
	var lines:PackedStringArray=data.get("production_lines" if detail_index==1 else "inventory_lines",PackedStringArray())
	if detail_index==2 or lines.is_empty():
		lines=PackedStringArray([str(data.name),"Location\t%d, %d"%[data.anchor.x,data.anchor.y],"Pollution\t%d"%data.pollution,"Altitude\t%s"%data.get("altitude","—")])
		if data.has("status"): lines.append(data.status)
		if data.has("residents"): lines.append("Residents\t%s / %s"%[data.residents,data.capacity])
	if data.has("completion"):
		var gauge:=ProgressBar.new()
		gauge.name="Construction"
		gauge.max_value=data.labor_goal
		gauge.value=data.labor_used
		gauge.custom_minimum_size.y=22
		inspector.add_child(gauge)
		var progress:="Complete" if data.completion>=100 else ("Building" if data.building_now else "Construction")
		inspector.add_child(UI.label("%s  ·  %d / %d labor"%[progress,data.labor_used,data.labor_goal],13))
	for entry in lines:
		var parts:=entry.split("\t")
		var row:=UI.row(inspector,3)
		for i in parts.size():
			var label:=UI.label(parts[i],14)
			if i==0:
				label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
				label.clip_text=true
				label.tooltip_text=parts[i]
				label.mouse_filter=Control.MOUSE_FILTER_PASS
			else:
				label.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
				label.custom_minimum_size.x=57
			row.add_child(label)
	for note in data.get("notes",[]):
		_wrapped(inspector,str(note),235,Color("#ebce8d"))
	if data.get("rocket_ready", false):
		inspector.add_child(UI.button("Launch rocket", _confirm_rocket.bind(Vector2i(data.anchor))))
	if data.id==6:
		inspector.add_child(UI.button("Trade",_open_market_trade.bind(Vector2i(data.anchor))))
	if data.has("residents"):
		if data.powered:_wrapped(inspector,"Electricity: supplied today",235,UI.TEXT)
		_wrapped(inspector,"Power stored: %d · daily need: %d"%[data.power_stock,data.power_needed],235,UI.MUTED)
		inspector.add_child(UI.label("Property value  $"+_comma(data.get("property",0))+"/tile",14))
	if data.id == 17:
		if data.port_labor<data.port_labor_needed:
			_wrapped(inspector,"Trade blocked: needs labor (%d / %d)"%[data.port_labor,data.port_labor_needed],235,Color("#ebce8d"))
		var actions := UI.row(inspector)
		actions.add_child(UI.button("Trade", _open_port_trade.bind(Vector2i(data.anchor))))
		actions.add_child(UI.button("History", _open_port_history.bind(Vector2i(data.anchor), data.stock)))


func _confirm_rocket(tile:Vector2i):
	var content:=_open_modal("A Rocket is Ready for Launch")
	_wrapped(content,"Launch this rocket?",420)
	var row:=UI.row(content)
	row.add_child(UI.button("Yes",func():
		_close_modal()
		if engine.launch_rocket(tile):
			_notice("Rocket launching")
			_refresh_inspector()
		else: _notice("Rocket is no longer ready for launch.")))
	row.add_child(UI.button("No",_close_modal))

func _open_port_trade(tile: Vector2i) -> void:
	var data: Dictionary = engine.inspect_tile(tile)
	if data.get("id") != 17:
		return
	tile=data.anchor
	var content := _open_modal("Port trade (%d, %d)"%[tile.x,tile.y], 540)
	var status:="Workforce: %d / %d · %d active days last month"%[data.port_labor,data.port_labor_needed,data.port_active_days]
	_wrapped(content,status,520,Color("#ffbb8b") if data.port_labor<data.port_labor_needed else UI.TEXT)
	if data.port_labor<data.port_labor_needed:
		_wrapped(content,"Trade is blocked by insufficient labor. Connect a staffed market and nearby homes to the port.",520)
	_wrapped(content,"Last month: exported $%.2f · imported $%s\nThis month: exported $%.2f · imported $%s"%[data.port_exports,_comma(data.port_imports),data.port_exports_mtd,_comma(data.port_imports_mtd)],520)
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size = Vector2(480, 330)
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(scroller)
	var rows:=GridContainer.new()
	rows.columns=4
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroller.add_child(rows)
	for caption in ["Product","Stock","Import","Export"]:
		var heading:=UI.label(caption,17)
		heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(heading)
	for stock:Dictionary in data.stock:
		if not stock.has("trade"): continue
		var label:=UI.label(stock.name)
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		rows.add_child(label)
		rows.add_child(UI.label("%d / %d"%[stock.amount,stock.capacity],13))
		var buy:=_trade_check(rows,stock.trade==1,stock.can_import)
		var sell:=_trade_check(rows,stock.trade==2,stock.can_export)
		buy.toggled.connect(_port_change.bind(tile,stock.id,1,sell))
		sell.toggled.connect(_port_change.bind(tile,stock.id,2,buy))
	content.add_child(UI.button("History", _open_port_history.bind(tile, data.stock)))


func _trade_check(parent:Control,on:bool,available:=true)->Button:
	var container:=CenterContainer.new()
	parent.add_child(container)
	var button:=Button.new()
	button.toggle_mode=true
	button.button_pressed=on
	button.custom_minimum_size=Vector2(32,32)
	container.add_child(button)
	var base:="images/gui/checkbox/checkbox"+("" if available else "_red")
	if not available:button.tooltip_text="Trade temporarily closed"
	for state in ["normal","hover","pressed","hover_pressed"]:
		var style:=StyleBoxTexture.new()
		style.texture=art.texture(base+("_checked" if state.contains("pressed") else "")+".png")
		style.set_content_margin_all(0)
		button.add_theme_stylebox_override(state,style)
	return button

func _port_change(on:bool,tile:Vector2i,stock_id:int,mode:int,other:Button):
	if engine.port_trade(tile,stock_id,mode if on else 0) and on:
		other.set_pressed_no_signal(false)

func _open_port_history(tile: Vector2i, stock: Array) -> void:
	var content := _open_modal("Port trade history", 610)
	var periods := [1, 12, 60, 120, 600, 1200]
	var period := _options(content, "Period", ["1 month", "1 year", "5 years", "10 years", "50 years", "100 years"], 1)
	var names := ["All products · money"]
	var ids := [-1]
	for item: Dictionary in stock:
		if item.has("trade"):
			names.append(item.name + " · units")
			ids.append(int(item.id))
	var category := _options(content, "Measure", names, 0)
	var graph := TradeChart.new()
	graph.custom_minimum_size = Vector2(610, 220)
	content.add_child(graph)
	var legend := UI.row(content, 18)
	legend.add_child(UI.label("Imports", 14, TradeChart.IMPORT_COLOR))
	legend.add_child(UI.label("Exports", 14, TradeChart.EXPORT_COLOR))
	var amounts := UI.label("", 14, UI.MUTED)
	content.add_child(amounts)
	var refresh := func(_unused := 0):
		var records: Array = engine.port_history(tile, periods[period.selected])
		var product: int = ids[category.selected]
		var bought := 0
		var sold := 0
		for entry: Dictionary in records:
			bought += int(entry.imports) if product < 0 else entry.imported[product]
			sold += int(entry.exports_cents) if product < 0 else entry.exported[product]
		amounts.text = "%d recorded months   ·   Imported %s   ·   Exported %s" % [
			records.size(), "$" + _comma(bought) if product < 0 else _comma(bought),
			"$%.2f" % (sold / 100.0) if product < 0 else _comma(sold)]
		graph.months = records
		graph.product = product
		graph.bucket_size = 12 if periods[period.selected] > 120 else 1
		graph.queue_redraw()
	period.item_selected.connect(refresh)
	category.item_selected.connect(refresh)
	refresh.call()


func _open_mayor(tab:=0)->void:
	civic.hall(tab)

func _open_districts()->void:
	civic.hall(1)

func _open_district(index: int, district: Dictionary) -> void:
	var content := _open_modal(district.name, 480)
	_wrapped(content, district.description, 450)
	var type := _options(content, "District type", DISTRICT_NAMES, district.type - 1)
	var field := LineEdit.new()
	field.text = district.name
	field.max_length = 28
	content.add_child(field)
	var actions := UI.row(content)
	actions.add_child(UI.button("Apply", func():
		engine.edit_district(index, type.selected + 1, field.text)
		map.districts = engine.districts()
		_open_districts()))
	actions.add_child(UI.button("View on map", func():
		_close_modal()
		_set_district_outlines(true)
		map.center_on(Vector2i((Vector2(district.start) + Vector2(district.end)) * 0.5))))
	actions.add_child(UI.button("Remove district", func():
		engine.edit_district(index, 0, "")
		map.districts = engine.districts()
		_open_districts()))


func _open_plan()->void:
	civic.hall(2)

func _plan_action(action: int) -> void:
	engine.set_policy("plan_action", action)
	_open_plan()


func _plan_budget(delta: int) -> void:
	engine.set_policy("plan_budget", delta)
	_open_plan()


func _open_workforce() -> void:
	var workforce: Dictionary = engine.workforce()
	var content := _open_modal("Skilled workforce", 480)
	_wrapped(content, "Training and staffing at the last monthly assessment.", 450)
	for row in [
		["Technicians", workforce.technicians, workforce.technicians_needed, workforce.technicians_trained],
		["Engineers", workforce.engineers, workforce.engineers_needed, workforce.engineers_trained],
	]:
		content.add_child(UI.label("%s   %s / %s needed   ·   +%s trained" % [
			row[0], _comma(row[1]), _comma(row[2]), _comma(row[3])]))
	content.add_child(UI.label("Schools working %d   ·   Universities working %d" % [
		workforce.schools_working, workforce.universities_working], 14, UI.MUTED))
	content.add_child(UI.label("Retired or left last month %d" % workforce.workers_lost, 14, UI.MUTED))
	content.add_child(HSeparator.new())
	if workforce.factories > 0:
		content.add_child(UI.label("Factories   %d   ·   %.1f%% base speed" % [
			workforce.factories, workforce.factory_speed]))
	if workforce.campuses > 0:
		content.add_child(UI.label("Technology campuses   %d   ·   %.1f%% base speed" % [
			workforce.campuses, workforce.campus_speed]))
	var links := UI.row(content)
	links.add_child(UI.button("City Advisors", _open_advisors))
	links.add_child(UI.button("City Hall", _open_mayor))


func _open_advisors()->void:
	civic.advisors()

func _advisor_detail(department:int)->void:
	var reports:Array=engine.cabinet()
	if department<0 or department>=reports.size():return
	var report:Dictionary=reports[department]
	civic.frame(report.office+" — "+report.name,800,660)
	civic.portrait(report.portrait,12,53,108)
	civic.label(report.headline,132,53,650,40,21,UI.ACCENT,true)
	civic.label(["Briefing ready","Review needed","URGENT"][report.severity],132,98,650,28,18,Color("#8acbd8"))
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_place(civic.panel,scroll,Rect2(12,169,776,432))
	var list:=UI.column(scroll,8)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for value:String in [report.opening,report.recommendation]:
		_wrapped(list,value,744)
	list.add_child(UI.label("Department report",19,UI.ACCENT))
	_wrapped(list,report.summary,744)
	_wrapped(list,report.guidance,744)
	if engine.snapshot().plan_state==2:
		list.add_child(UI.button("Review active plan — "+engine.snapshot().plan_focus,civic.hall.bind(2)))
	else:
		list.add_child(UI.button("Draft plan — "+report.focus_name,func():engine.set_policy("advisor_focus",report.focus);civic.hall(2)))
		_wrapped(list,"Replaces an unapproved draft. Review costs in Plan. Auto-approval follows your Mayor settings.",744)
	_add_advice_items(list,report.issues,744)
	var tools:Array=[]
	for item:Dictionary in engine.catalogue():
		if item.department!=department:continue
		var line:="%s — $%s, built %d. %s"%[item.name,_comma(item.cost),item.count,"Unlocked. Check site access." if item.unlocked else item.reason]
		if not item.receives.is_empty():line+=" Receives "+", ".join(item.receives)+"."
		if not item.supplies.is_empty():line+=" Supplies "+", ".join(item.supplies)+"."
		tools.append(line)
	if department==3:tools.append_array(["Query — inspect stocks and service access.","Bulldoze — remove structures manually.","Water — reshape the shoreline manually.","Evacuate — clear inventory before removal."])
	tools.sort()
	list.add_child(UI.label("Department tools (%d)"%tools.size(),19,UI.ACCENT))
	for line:String in tools:_wrapped(list,line,744)
	civic.button("Back to advisors",240,611,320,36,_open_advisors)


func _add_advice_items(list:Control,items:Array,width:int):
	for item:Dictionary in items:
		list.add_child(UI.label(["","Review — ","URGENT — "][item.severity]+item.title,17,UI.ACCENT))
		_wrapped(list,item.text,width)
		var count:=0
		for tile:Vector2i in item.locations:
			if count>=4:break
			var hit:Dictionary=engine.inspect_tile(tile)
			if hit.is_empty():continue
			list.add_child(UI.button("Go to %s (%d, %d)"%[hit.name,tile.x,tile.y],_focus_advice.bind(tile)))
			count+=1


func _all_advice()->void:
	civic.frame("All advice",800,660)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	_place(civic.panel,scroll,Rect2(12,53,776,546))
	var list:=UI.column(scroll,9)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	_add_advice_items(list,engine.advice(),744)
	civic.button("Back to advisors",240,611,320,36,_open_advisors)

func _focus_advice(tile: Vector2i) -> void:
	_close_modal()
	if not _valid_tile(tile):return
	_set_tool(QUERY)
	var site:Dictionary=engine.inspect_tile(tile)
	var origin:Vector2i=site.get("anchor",tile)
	var width:int=maxi(1,site.get("size",1))
	map.center_on(origin+Vector2i.ONE*floori(width*0.5))
	selected=INVALID_TILE
	_select(origin)
	location_marker.mark(map.camera,origin,width,map)


func _open_budget(tab:=0)->void:
	civic.budget(tab)

func _slider(container: Control, caption: String, key: String, amount: int, maximum: int, step: int) -> void:
	_percent_slider(container, caption, amount, maximum, step, func(value): engine.set_policy(key, value))


func _percent_slider(container: Control, caption: String, amount: int, maximum: int, step: int, action: Callable) -> void:
	var row := UI.row(container, 12)
	var label := UI.label(caption)
	label.custom_minimum_size.x = 130
	row.add_child(label)
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.max_value = maximum
	slider.step = step
	slider.value = amount
	row.add_child(slider)
	var value_label := UI.label("%d%%" % amount, 15, UI.ACCENT)
	value_label.custom_minimum_size.x = 56
	row.add_child(value_label)
	slider.value_changed.connect(func(value):
		value_label.text = "%d%%" % int(value)
		action.call(int(value)))


func _open_transit()->void:
	civic.transit()

func _open_weather() -> void:
	stats = engine.snapshot()
	var content := _open_modal("Weather and lighting")
	var sky := _options(content, "Day and night", ["Cycle", "Permanent day", "Permanent night"], stats.sky_mode)
	sky.item_selected.connect(func(index): engine.set_policy("sky", index))
	var conditions := _options(content, "Weather", ["Changing"] + WEATHER, stats.weather_mode)
	conditions.item_selected.connect(func(index): engine.set_policy("weather", index))


func _audio_slider(container: Control, caption: String, amount: int, action: Callable) -> void:
	_percent_slider(container, caption, amount, 100, 5, action)


func _install_output_limiter():
	# Preserve user gains and prevent coincident music/weather/FX peaks clipping.
	# Install once even if the scene is recreated.
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i) is AudioEffectHardLimiter:
			return
	var limiter:=AudioEffectHardLimiter.new()
	limiter.ceiling_db=-0.5
	AudioServer.add_bus_effect(0,limiter)

func _gain(level: int) -> float:
	return -80.0 if level == 0 else linear_to_db(level / 100.0)

func _effect_gain(level: int) -> float:
	# Reduce all effects by 7% in linear amplitude, about -0.63 dB.
	# Retain the existing user-set volume and do not affect music.
	return -80.0 if level == 0 else linear_to_db(level / 100.0 * 0.93)


func _next_music() -> void:
	track = (track+1)%playlist.size()
	_play_music()
	_save_preferences()
	if is_instance_valid(modal) and modal.get_child_count()>0:
		var screen=modal.get_child(0)
		if screen.has_method("settings") and screen.page=="options": screen.settings()


func _play_music() -> void:
	if not audio_available or not music_on:
		return
	music.stop()
	music.stream = art_stream("music/default/" + playlist[track])
	if music.stream:
		music.play()
	else:
		push_warning("Could not load selected soundtrack: "+playlist[track])


func _exit_tree() -> void:
	art.finish_pending()
	for path: String in startup_audio.keys():
		ResourceLoader.load_threaded_get(path)
	startup_audio.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(map) and map.is_inside_tree():
		if map.fly:map.toggle_fly()
		orbit_held=false
		pan_held=false
		_cancel_route()
		park_start=INVALID_TILE
		map.zone_start=INVALID_TILE
	if what == NOTIFICATION_WM_CLOSE_REQUEST and music.is_inside_tree():
		music.stop()
		rain.stop()
		sound.stop()


func _effect(file: String, volume: float) -> void:
	if audio_available and sound_on:
		sound.stream = art_stream("sounds/" + file)
		sound.volume_db = volume + _effect_gain(effects_volume)
		if sound.stream:
			sound.play()


func art_stream(path: String) -> AudioStream:
	return load("res://assets/" + path)


func _comma(value: int) -> String:
	var result := str(absi(value))
	var i := result.length() - 3
	while i > 0:
		result = result.insert(i, ",")
		i -= 3
	return ("−" if value < 0 else "") + result

const TOPICS := {0: 'query', -1: 'bulldoze', -2: 'river', -3: 'evacuate', 4: 'residential', 36: 'residential', 37: 'residential', 38: 'residential', 39: 'residential', 40: 'residential', 64: 'ivory-homes', 65: 'brick-homes', 66: 'sand-homes', 106: 'gothic-home', 101: 'dacha', 102: 'villa', 103: 'luxury-apartments', 104: 'residential-skyscraper', 6: 'market', 5: 'farm', 41: 'waterwell', 53: 'cafe', 54: 'foodhall', 79: 'fishing-station', 93: 'city-vineyard', 94: 'city-winery', 95: 'sparkling-cellar', 96: 'city-distillery', 26: 'school', 13: 'university', 30: 'firestation', 22: 'health', 31: 'cricket', 63: 'police', 70: 'football-stadium', 88: 'regional-hospital', 89: 'university-campus', 7: 'track', 11: 'road', 85: 'ev-charging', 55: 'bus-stop', 56: 'bus-terminal', 9: 'rail', 57: 'rail-station', 60: 'metro-track', 58: 'metro-station', 61: 'elevated-track', 59: 'elevated-station', 17: 'port', 51: 'warehouse', 71: 'distribution-center', 87: 'delivery-hub', 1: 'powerline', 10: 'powerscoal', 2: 'powerssolar', 3: 'substation', 24: 'windmill', 49: 'windmill', 74: 'nuclear-power', 82: 'utility-solar-farm', 83: 'grid-battery', 8: 'coalmine', 15: 'oremine', 97: 'gold-mine', 98: 'oil-well', 29: 'pottery', 27: 'blacksmith', 28: 'mill', 12: 'industryl', 18: 'industryh', 52: 'technology-campus', 67: 'glass-offices', 68: 'bronze-offices', 69: 'deco-offices', 72: 'computer-factory', 73: 'car-factory', 86: 'data-center', 99: 'oil-refinery', 100: 'jewelry-shop', 19: 'park', 75: 'city-park', 16: 'tip', 20: 'recycle', 14: 'commune', 80: 'wood-farm', 81: 'lumber-sawmill', 84: 'waste-energy', 25: 'monument', 23: 'rocket', 62: 'church', 76: 'airport', 77: 'racing-circuit', 78: 'amusement-park', 90: 'city-hotel', 91: 'convention-center', 92: 'city-museum', 107: 'city-hall', 108: 'parliament', 105: 'cinema', 109: 'courthouse', 110: 'municipal-bank', 111: 'ski-resort', 112: 'golf-course', 113: 'concert-hall', 114: 'dracula-castle', 115: 'lake-resort', 116: 'cable-station', 117: 'cable-track'}
func _icon_input(event:InputEvent,id:int):
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT:
		if TOPICS.has(id):_open_help(TOPICS[id])
		elif id in [-10,-11,-12]:_show_modal_alert({"title":"Earthworks","text":"Raise or lower clear land by one level, or level a 3×3 area to its centre. $50 per changed tile-level. Water and occupied infrastructure are protected.","icon":"info"})

func _market_at(tile:Vector2i)->bool:
	if not _valid_tile(tile):return false
	var hit:Dictionary=engine.inspect_tile(tile)
	if hit.get("id",-1) not in [6,17]:return false
	_select(hit.anchor)
	if hit.id==17:_open_port_trade(hit.anchor)
	else:_open_market_trade(hit.anchor)
	return true

func _open_market_trade(tile: Vector2i):
	var data:Dictionary=engine.inspect_tile(tile)
	if data.get("id",-1)!=6:return
	tile=data.anchor
	# Bind the direction to the market's real take/give rules, including any
	# additional commodities supported by the native simulation.
	var goods:Dictionary={}
	for good in data.stock:
		if good.has("buy"):goods[good.id]=good
	var order:=[1,0,2,4,3,5,6,9]
	for key in goods:
		if key not in order:order.append(key)
	var height:=137+goods.size()*39
	civic.frame("Market  (%d, %d)"%[tile.x,tile.y],412,height,true)
	civic.label("Product",18,48,165,44,18)
	for i in 2:
		var col:=civic.label(["Receive\nlocally","Supply\nlocally"][i],178+i*110,46,110,46,17)
		col.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var changes:Dictionary={}
	var y:=96
	for id in order:
		if not goods.has(id):continue
		var good:Dictionary=goods[id]
		civic.label(good.name,18,y,160,32,17)
		var toggles:=[]
		for i in 2:
			var box:=_trade_check(civic.panel,good.buy if i==0 else good.sell)
			box.get_parent().position=Vector2(217+i*110,y)
			box.get_parent().size=Vector2(32,32)
			box.name=("Receive" if i==0 else "Supply")+str(id)
			box.tooltip_text=("%s %s locally\nStock %d / %d"%["Receive" if i==0 else "Supply",good.name,good.amount,good.capacity])
			toggles.append(box)
		changes[id]=toggles
		y+=39
	civic.button("Cancel",18,y,116,32,_close_modal)
	civic.button("Apply",180,y,210,32,func():
		for id in changes:
			engine.market_trade(tile,id,true,changes[id][0].button_pressed)
			engine.market_trade(tile,id,false,changes[id][1].button_pressed)
		_close_modal()
		_refresh_inspector()
		_notice("Market trading rules saved"))

func _begin_property_zone(type:int):
	district_type=type
	district_name=""
	_close_modal()
	_set_tool(DISTRICT_ZONE)
	_set_district_outlines(true)
	_notice("Drag a rectangle on the map; Esc cancels")

func _finish_district(start:Vector2i,end:Vector2i):
	if not _valid_tile(start) or not _valid_tile(end) or not engine.add_district(district_type,start,end,""):
		zone_origin=INVALID_TILE
		map.zone_start=INVALID_TILE
		_notice("Draw a district at least 2 × 2 tiles, or check the 12-district limit")
		return
	map.districts=engine.districts()
	_set_tool(QUERY)
	_set_district_outlines(true)
	civic.selection=map.districts.size()-1
	civic.rename_district(map.districts[-1])

func _open_property():
	civic.property()

func _property_sites():
	var content:=_open_modal("Residential sites and redevelopment proposals",510)
	var items:Array=engine.property_sites()
	if items.is_empty(): _wrapped(content,"Build homes to see residential value estimates here.",490)
	for item:Dictionary in items:
		var tile:Vector2i=item.tile
		if item.proposal:
			content.add_child(UI.button("Review "+str(item.name)+" proposal at %d, %d"%[tile.x,tile.y],_confirm_redevelopment.bind(item)))
		else:
			content.add_child(UI.button("%s   $%s/tile   %d, %d"%[item.name,_comma(item.price),tile.x,tile.y],_focus_advice.bind(tile)))
	content.add_child(UI.button("Property",_open_property))

func _confirm_redevelopment(item:Dictionary):
	var content:=_open_modal("Convert idle factory")
	_wrapped(content,"Replace the idle factory with "+str(item.name)+" for $"+_comma(item.price)+". This removes the old factory.",420)
	content.add_child(UI.button("Approve construction",func():
		if engine.redevelop(item.tile):
			map.mark_dirty()
			_focus_advice(item.tile)
		else:
			_notice("This proposal is no longer available.")
			_property_sites()))
	content.add_child(UI.button("Back",_property_sites))

func _open_goals():
	stats=engine.snapshot()
	var content:=_open_modal("Goals and achievements",510)
	_wrapped(content,stats.goal_status,490)
	content.add_child(HSeparator.new())
	var names:=["Clean grid with 12 powered neighborhoods","Export port economy","Tourist destination"]
	for i in 3:
		var earned:bool=(int(stats.achievements)&(1<<i))!=0
		content.add_child(UI.label(("Earned  ·  " if earned else "In progress  ·  ")+names[i],15,UI.ACCENT if earned else UI.MUTED))

func _paper_label(parent:Control,value:String,pt:int,width:int,center:=false) -> Label:
	var l:=UI.label(value,pt,Color("#34261c"))
	var f:=SystemFont.new()
	f.font_names=PackedStringArray(["Georgia","Liberation Serif","DejaVu Serif"])
	l.add_theme_font_override("font",f)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x=width
	if center:l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l

func _city_times():
	stats=engine.snapshot()
	var content:=_open_modal("Local press",730)
	var paper:=PanelContainer.new()
	paper.add_theme_stylebox_override("panel",UI.box(Color("#ecdbb9"),Color("#67503a"),1,0,16,12))
	content.add_child(paper)
	var column:=UI.column(paper,8)
	_paper_label(column,"THE CITY TIMES",38,690,true)
	_paper_label(column,"%s  ·  %s  ·  Year %d / Month %d"%[stats.city_name if not str(stats.city_name).is_empty() else "Local edition",stats.season,int(stats.day/1200),int(stats.day/100)%12+1],16,690,true)
	column.add_child(HSeparator.new())
	var advice:Array=engine.advice()
	_paper_label(column,advice[0].title if not advice.is_empty() else "A quiet month at City Hall",27,690,true)
	var row:=UI.row(column,12)
	_paper_label(row,advice[0].text if not advice.is_empty() else "The council reports no urgent problems. Building activity and city finances are reviewed each month.",17,220)
	_paper_label(row,advice[1].title+"\n"+advice[1].text if advice.size()>1 else "Public approval is %s%% this month."%stats.approval,16,220)
	var picture:=TextureRect.new()
	picture.texture=art.texture("images/readable/paper-museum.png")
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size=Vector2(220,180)
	row.add_child(picture)
	column.add_child(HSeparator.new())
	var footer:=UI.row(column,12)
	var business:=UI.column(footer)
	_paper_label(business,"BUSINESS",20,258)
	_paper_label(business,"Treasury $%s. Monthly receipts $%s, operating costs $%s."%[_comma(stats.money),_comma(stats.monthly_receipts),_comma(stats.operating_cost)],16,258)
	var neighbors:=UI.column(footer)
	_paper_label(neighbors,"AROUND TOWN",20,420)
	_paper_label(neighbors,"Public approval %d%%. Farm yield %d%% of normal this season."%[stats.approval,stats.harvest],16,420)
	var actions:=UI.row(content)
	actions.add_child(UI.button("Locate current issues",_paper_issues))
	actions.add_child(UI.button("Monthly city history",_paper_archive.bind(false)))
	actions.add_child(UI.button("News and incidents",_paper_archive.bind(true)))

func _paper_issues():
	var list:=_open_modal("The City Times — current problems",690)
	var advice:Array=engine.advice()
	if advice.is_empty():_wrapped(list,"No current council warnings.",650)
	for item:Dictionary in advice:
		list.add_child(HSeparator.new())
		list.add_child(UI.label(item.title,19,UI.ACCENT))
		_wrapped(list,item.text,650)
		for tile:Vector2i in item.locations:
			var hit:Dictionary=engine.inspect_tile(tile)
			if hit.is_empty():continue
			var site:=str(hit.name)
			if hit.has("district"):site+=" in "+str(hit.district)
			var label:String="%s (%d, %d)"%[site,tile.x,tile.y]
			if item.title in ["Homes short of goods","Businesses and services short of goods"]:
				for stock:Dictionary in hit.stock:
					if stock.id==3:
						label+=" — %d of %d goods needed"%[stock.amount,stock.daily_need]
						break
			elif item.title=="Goods production blocked" and not str(hit.get("supply_block","")).is_empty():
				label+=" — "+str(hit.supply_block)
			var button:=UI.button("Go to "+label,_focus_advice.bind(tile))
			button.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
			button.tooltip_text=label
			list.add_child(button)
	list.add_child(UI.button("Back to newspaper",_dismiss_window if not window_stack.is_empty() else _city_times))

func _paper_archive(incidents:=false):
	var list:=_open_modal("The City Times — news and incidents" if incidents else "The City Times — monthly history",650)
	var news:Dictionary=engine.city_news()
	if incidents:
		_wrapped(list,"Historical events may already be resolved. Locate current issues to find active problems.",610)
		var period:=""
		for item:Dictionary in news.incidents:
			if item.period!=period:
				period=item.period
				list.add_child(HSeparator.new())
				list.add_child(UI.label(period,18,UI.ACCENT))
			_wrapped(list,item.text,610)
		if news.incidents.is_empty():_wrapped(list,"No recorded incidents yet.",610)
	else:
		for item:Dictionary in news.months:
			list.add_child(HSeparator.new())
			list.add_child(UI.label(item.date,19,UI.ACCENT))
			_wrapped(list,item.summary,610)
			_wrapped(list,item.treasury,610)
		if news.months.is_empty():_wrapped(list,"The first edition arrives at the monthly review.",610)
	list.add_child(UI.button("Back to newspaper",_dismiss_window if not window_stack.is_empty() else _city_times))
