# SPDX-License-Identifier: GPL-2.0-or-later
# Desktop civic windows. Coordinates correspond to the 2D CE window layouts.
extends RefCounted
const UI=preload("res://scripts/city_theme.gd")
const BLUE=Color("#8acbd8")
const GOLD=Color("#f1cc78")
const FAINT=Color("#a7b8bf")
var game
var panel:Panel
var data:Dictionary
var selection:=0

func frame(title:String,w:int,h:int,green:=false):
	game._begin_window(title)
	data=game.engine.snapshot()
	panel=Panel.new()
	panel.add_theme_stylebox_override("panel",UI.box(Color("#14252d"),Color("#05141c"),1,0))
	game.modal.add_child(panel)
	panel.size=Vector2(w,h)
	var target:=panel
	var bounds:Control=game.modal
	var fit:=func():
		if not is_instance_valid(target):return
		var size:Vector2=bounds.size
		var factor:=minf(1.0,minf((size.x-12)/w,(size.y-12)/h))
		target.scale=Vector2.ONE*factor
		game._fit_window(target)
	game.modal.resized.connect(fit)
	fit.call()
	var cap:=ColorRect.new()
	cap.color=Color("#27443e") if green else Color("#1b465a")
	game._drag_title(cap,panel)
	game._place(panel,cap,Rect2(12,12,w-44,30))
	label(title,12,12,w-44,30,20)
	button("X",w-32,12,24,30,game._dismiss_window)

func label(value:String,x:float,y:float,w:float,h:float,pt:=17,color:=Color("#e8efef"),wrap:=false)->Label:
	var l:=UI.label(value,pt,color)
	l.vertical_alignment=VERTICAL_ALIGNMENT_TOP if wrap else VERTICAL_ALIGNMENT_CENTER
	l.clip_text=true
	if wrap:l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	game._place(panel,l,Rect2(x,y,w,h))
	return l

func button(value:String,x:float,y:float,w:float,h:float,action:Callable,selected:=false)->Button:
	var b:=UI.button(value,action)
	b.clip_text=true
	b.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","disabled"]:
		var color:=Color("#24343c") if state=="normal" else Color("#39564f")
		if selected:color=Color("#39564f")
		b.add_theme_stylebox_override(state,UI.box(color,Color("#677981"),1,0,4,1))
	game._place(panel,b,Rect2(x,y,w,h))
	return b

func tabs(names:Array,selected:int,y:int,width:int,action:Callable):
	var cell:=float(width-24)/names.size()
	for i in names.size():button(names[i],12+i*cell,y,cell,36,action.bind(i),selected==i)

func onoff(value:bool)->String:return "ON" if value else "OFF"
func toggle(value:bool)->String:return "allowed" if value else "blocked"
func change(key:String,value:int,refresh:Callable):
	game.engine.set_policy(key,value)
	game.map.mark_dirty()
	refresh.call()

func pair(a:String,b:String,y:int,left:Callable,right:Callable):
	button(a,46,y,320,36,left)
	button(b,434,y,320,36,right)

func scroll_text(lines:Array,x:int,y:int,w:int,h:int,color:=Color("#e8efef")):
	var sc:=ScrollContainer.new()
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	game._place(panel,sc,Rect2(x,y,w,h))
	var list:=UI.column(sc,4)
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	for line in lines:
		var l:=UI.label(str(line),17,color)
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x=w-22
		list.add_child(l)

func hall(tab:=0):
	frame("CITY HALL (CITY PAUSED)",800,660)
	var s:=data
	var refresh:=hall.bind(tab)
	label("Happy people: %d%% | Homes with electricity: %d/%d"%[s.approval,s.powered_homes,s.homes],12,46,776,30,18)
	label("Past elections: %d | Last result: %d%% | Next in %d days"%[s.elections,s.last_vote,maxi(0,s.next_election-s.day)],12,80,776,30,18)
	label("Businesses: %d working | %d jobs | %d amenities"%[s.businesses,s.jobs,s.amenities],12,114,776,28,18)
	tabs(["Overview","Districts","Plan","Mayor","City Outlook"],tab,149,800,hall)
	button("Back to my city",85,608,320,36,game._close_modal)
	button("Budget / public services",493,608,280,36,game._open_budget)
	match tab:
		0:
			var work:Dictionary=game.engine.workforce()
			label("City: %s   |   Happy people: %d%%   |   Homes with power: %d/%d"%[s.city_name if not s.city_name.is_empty() else "(no name yet)",s.approval,s.powered_homes,s.homes],12,187,776,26,18,GOLD)
			label("WORKFORCE",12,216,776,24,18,BLUE)
			label("Technicians (trained by schools): %d live here, %d needed"%[work.technicians,work.technicians_needed],12,240,776,23)
			label("Engineers (trained by universities): %d live here, %d needed"%[work.engineers,work.engineers_needed],12,263,776,23)
			label("%d technology campuses | Last month: +%d technicians, +%d engineers trained; %d left."%[work.campuses,work.technicians_trained,work.engineers_trained,work.workers_lost],12,286,776,42,16,FAINT,true)
			label("ADVISORS",12,329,776,22,18,BLUE)
			var advice:Array=[]
			for a in game.engine.advice():advice.append(a.title+": "+a.text)
			if advice.is_empty():advice.append("No items from city advisors.")
			scroll_text(advice,12,350,776,85)
			pair("The City Times","Map overlays",438,game._city_times,map_overlays)
			pair("Rename the city","Advisors",474,rename_city,game._open_advisors)
			label("Income tax limit %d%%  |  Approval of 60%% passes a proposal. Below 50%% restores the 30%% limit."%s.tax_limit,12,512,776,24,15,FAINT)
			button("Withdraw tax proposal" if s.tax_referendum else ("Maximum tax limit reached" if s.tax_limit>=70 else "Propose %d%% income tax limit"%(s.tax_limit+10)),240,536,320,36,change.bind("tax_referendum",int(not s.tax_referendum),refresh))
		1:
			var districts:Array=game.engine.districts()
			selection=clampi(selection,0,maxi(0,districts.size()-1))
			label("DISTRICTS: %d of 12"%districts.size(),12,188,776,24,18,BLUE)
			var d:Dictionary={} if districts.is_empty() else districts[selection]
			if d.is_empty():
				label("No districts yet. Choose a type, press Draw zone, then drag a rectangle on the map.",12,214,776,32,17,FAINT,true)
				label("A zone may cover buildings you already built. Matching buildings form a cluster with real bonuses.",12,246,776,50,17,FAINT,true)
			else:
				label("Selected %d of %d: %s"%[selection+1,districts.size(),d.name],12,216,776,28,18,GOLD)
				scroll_text([d.description],12,245,776,107)
			label("Map outlines: residential mint green, historic gold, industrial orange, technology blue, farming green, trade yellow, university purple.",12,365,776,45,15,GOLD,true)
			pair("New zone type: "+game.DISTRICT_NAMES[game.district_type-1],"Draw zone on the map",411,func():game.district_type=game.district_type%game.DISTRICT_NAMES.size()+1;refresh.call(),func():game._begin_property_zone(game.district_type))
			pair("< Previous district","Next district >",449,func():selection=maxi(0,selection-1);refresh.call(),func():selection=mini(districts.size()-1,selection+1);refresh.call())
			pair("Rename (type the name)","Make selected this type",487,func():if not d.is_empty(): rename_district(d),func():if not d.is_empty():game.engine.edit_district(selection,game.district_type,d.name);sync_districts())
			pair("Delete selected district","Hide district outlines" if game.map.show_districts else "Show district outlines",525,func():if not d.is_empty():game.engine.edit_district(selection,0,"");sync_districts(),func():game._set_district_outlines(not game.map.show_districts);sync_districts())
		2:
			scroll_text(Array(game.engine.plan_lines()),12,190,776,230,BLUE)
			var step:=maxi(5000,s.plan_budget/10)
			pair("Approve plan" if s.plan_state==1 else ("Plan is running" if s.plan_state==2 else "Approve plan (none yet)"),"Reject plan" if s.plan_state==1 else ("Reject plan (already running)" if s.plan_state==2 else "Reject plan (none yet)"),438,change.bind("plan_action",0,refresh),change.bind("plan_action",1,refresh))
			pair(("Change focus: " if s.plan_state==1 else "Focus locked: ")+s.plan_focus,"Auto-approve plans: "+(("on" if s.mayor else "paused") if s.plan_auto else "off"),478,change.bind("plan_action",2,refresh),change.bind("plan_auto",int(not s.plan_auto),refresh))
			pair("Budget -10%","Budget +10%",518,change.bind("plan_budget",-step,refresh),change.bind("plan_budget",step,refresh))
		3:
			var pace:String=["careful","normal","fast"][clampi(s.mayor_pace-1,0,2)]
			label("THE MAYOR IS ON: he builds inside his area and budget" if s.mayor else "THE MAYOR IS OFF: he only gives advice and builds nothing",12,204,776,32,20,BLUE if s.mayor else Color("#ed8278"))
			label("Works in: "+s.mayor_scope,12,237,776,25)
			label("Budget: $%d a year (spent $%d). Pace %s. Cash reserve $%s."%[s.mayor_budget,s.mayor_spent,pace,game._comma(s.reserve)],12,264,776,45,17,FAINT,true)
			scroll_text([s.mayor_report],12,308,776,56,GOLD)
			pair("Turn the mayor OFF" if s.mayor else "Turn the mayor ON","Full autonomy: "+onoff(s.autonomy),372,change.bind("mayor",int(not s.mayor),refresh),change.bind("autonomy",int(not s.autonomy),refresh))
			pair("Area: "+s.mayor_scope,"Draw a work zone on the map",414,cycle_area,func():game._close_modal();game._set_tool(game.MAYOR_ZONE);game._set_district_outlines(true);game._notice("Drag a rectangle for the mayor's work area"))
			pair("Lower plan budget" if s.plan_state==2 else ("Annual cap inactive (full control)" if s.autonomy else "Lower annual cap: $"+str(s.mayor_budget)),"Raise plan budget" if s.plan_state==2 else ("Uses cash minus reserve" if s.autonomy else "Raise annual cap: $"+str(s.mayor_budget)),451,mayor_cap.bind(-1),mayor_cap.bind(1))
			pair("Pace: "+pace,"Roads: "+toggle(s.mayor_roads),488,change.bind("mayor_pace",s.mayor_pace%3+1,refresh),change.bind("mayor_roads",int(not s.mayor_roads),refresh))
			pair("Basic services: "+toggle(s.mayor_services),"Parks: "+toggle(s.mayor_parks),525,change.bind("mayor_services",int(not s.mayor_services),refresh),change.bind("mayor_parks",int(not s.mayor_parks),refresh))
		4:
			label("Spiritual wellbeing: %d%% homes | %d churches open. Sunlight for solar: %d%%."%[s.spiritual,s.churches,s.solar],12,205,776,45,18,Color.WHITE,true)
			var seasons:=["Winter","Spring","Summer","Autumn"]
			var mode:="Quick · 2 min" if s.quick_seasons else ("Auto · %d h"%[1 if s.season_clock<14400000 else 2] if s.season_choice==-1 else "Fixed")
			var description:String="Scenery · "+seasons[s.display_season]+"   |   "+mode
			if s.holiday:description="Holiday winter through Jan 15   |   Select scenery for after the event"
			label(description,12,239,776,30,17,GOLD)
			var names:=["Auto","Spring","Summer","Autumn","Winter","Quick"]
			for i in names.size():
				var value:int=[-1,1,2,3,0,4][i]
				button(names[i],12+i*130,273,126,36,change.bind("season_choice",value,refresh),s.season_choice==value)
			label("Crops and peak tourism follow the city calendar ("+s.season+").",12,311,776,28,16,FAINT)
			button("Sky: "+["Cycle","Permanent day","Permanent night"][s.sky_mode],12,350,241,36,change.bind("sky",(int(s.sky_mode)+1)%3,refresh))
			var forecast:="Holiday snow" if s.holiday else ("Snow" if s.weather_mode==5 else ("Clear" if s.weather_mode==1 else "Automatic"))
			button("Weather: "+forecast,258,350,268,36,change.bind("weather",5 if s.weather_mode==0 else (1 if s.weather_mode==5 else 0),refresh)).disabled=s.holiday
			button("People visible - hide" if s.pedestrians else "People hidden - show",531,350,257,36,change.bind("pedestrians",int(not s.pedestrians),refresh))
			label("%s. Visitor demand %d. Grid trade %d¢ per unit."%[["No regional alert","Heat wave","River flooding","Grid outage"][clampi(s.regional_event,0,3)],s.visitor_demand,s.grid_trade],12,414,776,44,17,Color.WHITE,true)
			label(s.goal_status,12,478,776,45,17,Color.WHITE,true)
			button("Property and redevelopment",240,550,320,36,game._open_property)
			button("Goals and achievements",12,550,215,36,game._open_goals)

func rename_city():
	var content:VBoxContainer=game._open_modal("Rename the city")
	var field:=LineEdit.new()
	field.text=data.city_name
	field.max_length=28
	content.add_child(field)
	var save:=func():game.engine.rename_city(field.text);hall(0)
	field.text_submitted.connect(func(_value):save.call())
	content.add_child(UI.button("Save",save))
	field.grab_focus()

func rename_district(d:Dictionary):
	var content:VBoxContainer=game._open_modal("Rename district")
	var field:=LineEdit.new()
	field.text=d.name
	field.max_length=28
	content.add_child(field)
	var save:=func():game.engine.edit_district(selection,d.type,field.text);sync_districts()
	field.text_submitted.connect(func(_value):save.call())
	content.add_child(UI.button("Save",save))
	field.grab_focus()
	field.select_all()

func sync_districts():
	game.map.districts=game.engine.districts()
	game.map.mark_dirty()
	hall(1)

func cycle_area():
	var count:int=game.engine.districts().size()
	var next:int=data.mayor_district+1
	if next<count:game.engine.set_policy("mayor_district",next)
	else:game.engine.set_policy("mayor_scope_city",0)
	hall(3)

func mayor_cap(direction:int):
	if data.plan_state==2:
		change("plan_budget",direction*maxi(5000,data.plan_budget/10),hall.bind(3))
		return
	if data.autonomy:
		game._notice("Annual cap applies in limited control. Full autonomy uses cash minus its reserve.")
		return
	var choices:=[5000,10000,25000,50000,100000,250000,500000,1000000]
	var value:int=data.mayor_budget
	if direction<0:choices.reverse()
	for cap in choices:
		if (cap-value)*direction>0:
			change("mayor_budget",cap,hall.bind(3))
			return

func adjust(caption:String,key:String,value:int,step:int,y:int,refresh:Callable):
	label(caption,12,y,398,34,17)
	button("-",418,y,150,34,change.bind(key,value-step,refresh))
	button("+",588,y,150,34,change.bind(key,value+step,refresh))

func budget(tab:=0):
	frame("BUDGET AND PUBLIC SERVICES (CITY PAUSED)",760,600,true)
	var s:=data
	var refresh:=budget.bind(tab)
	label("Cash $%s   |   Monthly baseline: revenue $%s, running costs $%s, balance %+d"%[game._comma(s.money),game._comma(s.monthly_receipts),game._comma(s.operating_cost),s.monthly_receipts-s.operating_cost],12,45,736,34,17,FAINT)
	tabs(["Taxes","Services","Automation","Law / Bank"],tab,87,760,budget)
	button("Back to my city",220,548,320,36,game._close_modal)
	label("Manual changes turn off that automation. Tax receipts arrive monthly. "+(s.funding_note if not s.funding_note.is_empty() else "Services need facilities, staff and goods."),12,494,736,48,15,FAINT,true)
	match tab:
		0:
			adjust("Income tax: %d%% (limit %d%%)"%[s.tax,s.tax_limit],"tax",s.tax,1,130,refresh)
			adjust("Goods tax: %d%%"%s.goods_tax,"goods_tax",s.goods_tax,1,170,refresh)
			adjust("Social support: %d   (help for the jobless)"%s.social,"social",s.social,5,210,refresh)
			adjust("Tax ceiling for automation: %d%%"%s.tax_ceiling,"tax_ceiling",s.tax_ceiling,1,250,refresh)
			label(s.tax_advice,12,318,736,62,16,FAINT,true)
			button("Taxes are automatic (click to stop)" if s.auto_tax else "Set taxes automatically now",60,393,640,46,change.bind("auto_tax",int(not s.auto_tax),refresh))
		1:
			for i in 4:
				var name:String=["Education","Health","Fire","Police"][i]
				adjust("%s funding: %d%%  (%d facilities)"%[name,s.funding[i],s.facilities[i]],"fund_%d"%i,s.funding[i],5,130+i*40,refresh)
			label("Flu cases: %d | Pollution illness: %d | Education: %d%% | Incident risk: %d%% | Crews: %d. Below 100%% reduces operating days. Above 100%% increases capacity."%[s.flu_cases,s.sick,s.education/10,s.crime/10,s.crews],12,316,736,62,16,FAINT,true)
			button("Auto funding: ON (click to stop)" if s.auto_budget else "Apply recommended funding and turn on auto funding",60,393,640,46,change.bind("auto_budget",int(not s.auto_budget),refresh))
		2:
			button("Full autonomy: "+onoff(s.autonomy),60,145,640,40,change.bind("autonomy",int(not s.autonomy),refresh))
			button("Mayor: area, budget and pace",60,195,640,38,hall.bind(3))
			adjust("Cash reserve: $%s"%game._comma(s.reserve),"reserve",s.reserve,25000,252,refresh)
			button("Flu transmission: "+onoff(s.flu),60,310,640,38,change.bind("flu",int(not s.flu),refresh))
			label("Full autonomy: the mayor builds and manages his area and enables automatic taxes and funding. Auto-adjust taxes applies the advisor's rate at once, then reviews monthly. Auto funding applies now, then reviews monthly.",12,373,736,100,17,FAINT,true)
		3:
			label("Crime reports: %d | thefts solved: %d | justice coverage: %d%%"%[s.crime_reports,s.thefts_solved,s.justice],12,142,736,38,18)
			label("Missing public funds: $%s | recovered this year: $%s"%[game._comma(s.missing_funds),game._comma(s.recovered_funds)],12,184,736,40,17)
			adjust("Annual lending interest: %d%%"%s.bank_rate,"bank_rate",s.bank_rate,1,246,refresh)
			label("Banks: %d | annualized default risk: %d%% | last monthly net: $%s"%[s.banks,s.bank_default,game._comma(s.bank_net)],12,302,736,55,17,FAINT,true)

func transit():
	game.engine.set_policy("refresh_transit",0)
	frame("TRANSPORT REPORT",800,654,true)
	var s:=data
	label("%d homes with job access | Shopping trips %d/month | Fares about $%d/month"%[s.served_homes,s.shopping_trips,s.fare_revenue],10,45,780,35)
	for i in 6:
		var y:=92+i*42
		var fare:int=s.fares[i] if i<5 else s.airport_fare
		var key:String="fare_%d"%i if i<5 else "airport_fare"
		var desc:String
		if i<5:desc="%s: %d trips/month | %d connected | %d disconnected | %d unstaffed"%[["Bus","Rail","Underground","Elevated","Cable car"][i],s.passengers[i],s.connected[i],s.disconnected[i],s.unstaffed[i]]
		else:desc="Regional airports: %d operating / %d built | %d tickets per active airport/day"%[s.airports_operating,s.airports,s.airport_tickets]
		label(desc,10,y,580,40,17,Color.WHITE,true)
		button("−",603,y,48,32,change.bind(key,fare-1,transit))
		var l:=label("$%d%s"%[fare," / trip" if i<5 else ""],655,y,75,32,16)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		button("+",733,y,48,32,change.bind(key,fare+1,transit))
	label("Higher fares reduce demand. Ground fares are assessed monthly. Flights cost $0 to $20 per ticket and earn revenue on operating days.",10,352,780,58,17,FAINT,true)
	button(["Normal city view","Show all transit","Underground track view","Elevated track view","Cable line view"][game.map.layer],40,412,720,36,func():game.map.layer=(game.map.layer+1)%5;game.map.mark_dirty();transit())
	button("Refresh service report",35,460,340,36,transit)
	button("Close report",425,460,340,36,game._close_modal)
	var total:int=s.stop_upkeep+s.terminal_upkeep+s.station_upkeep+s.freight_upkeep+s.road_upkeep+s.rail_upkeep
	label("FIXED UPKEEP PER MONTH     $%s"%game._comma(total),26,511,744,28,18,GOLD)
	label("Bus stops $%s    ·    Terminals $%s    ·    Rail / metro / cable $%s    ·    Freight $%s"%[game._comma(s.stop_upkeep),game._comma(s.terminal_upkeep),game._comma(s.station_upkeep),game._comma(s.freight_upkeep)],26,542,744,48,16,Color.WHITE,true)
	label("Roads $%s · Rail $%s / month · Construction this year $%s. Idle facilities still cost money."%[game._comma(s.road_upkeep),game._comma(s.rail_upkeep),game._comma(s.capital_ytd)],26,594,744,50,16,FAINT,true)

func property():
	frame("Property and redevelopment",660,503,true)
	label("See land value or designate a district. Prices are estimates per tile.",16,52,628,42,17,FAINT,true)
	button("Show property prices on the map",110,100,440,40,func():game._close_modal();game._map_mode(10);game._analysis_layer(1))
	button("Return to normal map",110,150,440,40,func():game._close_modal();game._map_mode(0))
	button("Draw a gentrification zone",110,200,440,40,game._begin_property_zone.bind(6))
	button("Draw a historic district",110,250,440,40,game._begin_property_zone.bind(7))
	button("View top sites and conversion proposals",110,300,440,40,game._property_sites)
	label("L cycles map views. V returns to the normal map.",16,348,628,37,16,FAINT)
	label("Drag on the map to designate a zone. Esc cancels. Historic districts preserve building levels. Gentrification can speed up redevelopment.",16,385,628,60,16,FAINT,true)
	button("Back to City Outlook",170,451,320,36,hall.bind(4))

func portrait(id:int,x:int,y:int,span:int):
	var picture:=TextureRect.new()
	picture.texture=game.art.texture("images/advisors/%d.png"%id)
	picture.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter=Control.MOUSE_FILTER_IGNORE
	game._place(panel,picture,Rect2(x,y,span,span))

func advisors():
	frame("CITY ADVISORS",800,574)
	label("Founding administration   |   First review at the next election" if data.elections==0 else "Election %d   |   %d%% approval   |   %s"%[data.elections,data.last_vote,"All advisors retained" if data.last_vote>=60 else "Appointments reviewed"],12,44,776,38,18,GOLD)
	var reports:Array=game.engine.cabinet()
	for i in reports.size():
		var r:Dictionary=reports[i]
		var x:=16+(i%3)*260
		var y:=89+floori(i/3.0)*132
		portrait(r.portrait,x,y+15,88)
		button(r.office,x+102,y,144,36,game._advisor_detail.bind(i))
		label(r.name,x+102,y+39,144,25,16)
		label(["Briefing ready","Review needed","URGENT"][r.severity],x+102,y+64,144,34,15,BLUE)
	label("Select a department for its report, map locations and five-year proposal.",12,478,776,30,16,FAINT)
	button("All advice",69,518,144,36,game._all_advice)
	button("City plan",328,518,144,36,hall.bind(2))
	button("Back",587,518,144,36,game._dismiss_window if not game.window_stack.is_empty() else hall.bind(0))

func map_overlays():
	frame("Map overlays",660,480,true)
	label("Select a view below. Choose Normal view to clear the overlay.",16,47,628,30,17,FAINT)
	var names:=["Normal view","Property prices • red below $606, green $1,000+ per tile","Development • red L1, yellow L2, green L3","Goods • red below target, green supplied","Labor • red below target, green staffed","Power • red homes without electricity","Pollution • green below 50, red at 200+"]
	for i in names.size():button(names[i],35,83+i*44,590,39,choose_view.bind(i))
	button("Hide district outlines" if game.map.show_districts else "Show district outlines",35,399,290,39,func():game._set_district_outlines(not game.map.show_districts);game._close_modal())
	button("Commodity stock maps",335,399,290,39,func():game._close_modal();game._commodity_map())

func choose_view(index:int):
	game._close_modal()
	game._analysis_layer(index)
