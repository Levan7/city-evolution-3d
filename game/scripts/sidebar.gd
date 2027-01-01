# SPDX-License-Identifier: GPL-2.0-or-later
# Same report rows and native monthly series as the desktop Mps/PBar/EconomyGraph.
extends Control

var report:Dictionary={}
var tab:=1
var finance_page:=0
var fps_history:=PackedFloat32Array()
var font:Font
const INK:=Color("#e2e7e5")
const BACK:=Color("#24343c")

func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	font=get_theme_default_font()

func update_data(data:Dictionary, current_tab:int, subpage:int):
	report=data
	tab=current_tab
	finance_page=subpage
	queue_redraw()

func add_fps(value:float):
	fps_history.push_back(value)
	if fps_history.size()>256: fps_history.remove_at(0)
	if visible and tab==3: queue_redraw()

func _row(y:float, label:String, value:String="", color:=INK, pt:=15):
	draw_string(font,Vector2(6,y),label,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)
	if not value.is_empty():
		draw_string(font,Vector2(6,y),value,HORIZONTAL_ALIGNMENT_RIGHT,size.x-12,pt,color)

func _rows(labels:Array, values:Array, y:=21.0, step:=19.0):
	for i in labels.size():
		_row(y,labels[i],str(values[i]))
		y+=step

func _amount(value:int)->String:
	return str(value)

func _ratio(value:int,total:int)->String:
	return "%d  %.1f%%"%[value,100.0*value/maxi(1,total)]

func _draw():
	if font==null or report.is_empty(): return
	draw_rect(Rect2(Vector2.ZERO,size),BACK)
	if tab==1:
		var values:Array=[report.residents,"%.1f"%report.tech,report.balance]
		for v in report.stock: values.append("N/A" if v<0 else "%.1f%%"%v)
		_rows(["Population","Tech Level","Money","Food","Labor ready","Goods ready","Coal","Ore","Steel"],values,22,19)
	elif tab==2:
		var c:Array=report.cash
		var costs:Array=report.costs
		var p:PackedInt32Array=report.population
		match finance_page:
			0:
				_row(20,"Revenue", "Year %d"%costs[0] if costs[0]>=0 else "No full year")
				_rows(["Income","Coal","Goods","Exports / fares","Service revenue"],c.slice(0,5),38,18)
				_row(128,"Expenses")
				_rows(["Unemp.","Transport","Imports","Others"],c.slice(5,9),146,18)
				_row(225,"Annual net",_amount(c[9]))
				var net:int=report.receipts-report.expenses
				_row(247,"Last month",str(net) if report.has_month else "Pending",Color("#ffb491") if net<0 else Color("#9ee3bd"))
				_row(267,"Month to date",str(report.mtd_receipts-report.mtd_expenses))
				_row(287,"Missing funds",str(report.outstanding))
			1:
				_row(20,"Other Costs")
				_rows(["For year","Interest","Schools / Church","Univers.","Deaths","Windmill","Hospital","Rockets","Fire / Police","Sport","Recycle"],costs,39,18)
			2:
				_row(20,"Population")
				_rows(["Total","Housed","Homeless","Shanties"],Array(p.slice(0,4)),39,18)
				_row(120,"Unemployed (housed)")
				_row(138,"",_ratio(p[4],p[1]))
				_row(157,"Starvation",_ratio(p[5],p[1]))
				_row(176,"Births p.a.",_ratio(p[6],p[0]))
				_row(195,"Deaths p.a.",_ratio(p[7],p[0]))
				_row(214,"Unnat. Deaths",_ratio(p[8],p[7]))
	elif tab==3:
		_draw_graphs()

func _draw_graphs():
	var gray:=Color("#a9a9a9")
	var dark:=Color("#202522")
	var width:=size.x-12
	_row(15,"Economy Overview:","",INK,12)
	var area:=Rect2(6,20,width,118)
	draw_rect(area,gray)
	var h:Array=report.history
	var prior_pop:=Vector2.ZERO
	var prior_pool:=Vector2.ZERO
	var previous:=false
	for i in mini(h[0].size(),floori(width)):
		var pop:int=h[0][i]
		if pop<=0 or i>=h[1].size() or i>=h[2].size() or i>=h[3].size():
			previous=false
			continue
		var x:=area.end.x-i-1
		var nojobs:=area.size.y*minf(1.0,2.0*sqrt(maxf(0,float(h[1][i])/pop)))
		var starve:=area.size.y*minf(1.0,2.0*sqrt(maxf(0,float(h[2][i])/pop)))
		draw_rect(Rect2(x,area.end.y-nojobs,1,nojobs),Color.YELLOW)
		draw_rect(Rect2(x,area.end.y-starve,1,starve),Color.RED)
		var pp:=Vector2(x,area.end.y-1-area.size.y*clampf(log(float(pop)/10000.0)/log(1000.0),0,1))
		var pool:=Vector2(x,area.end.y-1-area.size.y*clampf(2.0*sqrt(maxf(0,float(h[3][i])/pop)),0,1))
		if previous:
			draw_line(prior_pop,pp,Color.SADDLE_BROWN)
			draw_line(prior_pool,pool,Color.BLUE)
		prior_pop=pp
		prior_pool=pool
		previous=true
	_row(154,"Sustainability:","",INK,12)
	draw_rect(Rect2(6,158,width,72),gray)
	var names:=["Mining","Trade","Money","Popul.","Techn.","Fire"]
	var colors:=[Color.ORANGE,Color.BLACK,Color.GREEN,Color.BLUE,Color.YELLOW,Color.RED]
	for i in 6:
		var y:=158.0+i*12
		draw_string(font,Vector2(8,y+10),names[i],HORIZONTAL_ALIGNMENT_LEFT,-1,10,dark)
		var w:=clampf(report.sustain[i],0,1)*(width-58)
		draw_rect(Rect2(56,y+2,maxf(1,w),8),colors[i])
	_row(245,"Frames per Second:","%d"%Engine.get_frames_per_second(),INK,12)
	var fps_area:=Rect2(6,249,width,42)
	draw_rect(fps_area,gray)
	for i in mini(fps_history.size(),floori(width)):
		var height:=fps_area.size.y*clampf(fps_history[fps_history.size()-1-i]/120.0,0,1)
		draw_rect(Rect2(fps_area.end.x-i-1,fps_area.end.y-height,1,height),Color.BLUE)
