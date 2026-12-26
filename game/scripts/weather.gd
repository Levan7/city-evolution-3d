# SPDX-License-Identifier: GPL-2.0-or-later
extends Control

var weather := 0
var visual_time := 0
var lightning := false


func _draw() -> void:
	if weather < 2:
		_draw_fireworks()
		return
	var snow := weather == 4
	for i in clampi(int(size.x*size.y/(2000.0 if snow else (3000.0 if weather==3 else 5200.0))),160,1500):
		var t := float(visual_time)
		var y := fposmod(i * 51.43 + t * (0.065+0.028*(i%5) if snow else 0.85), size.y)
		var x := fposmod(i * 91.02 - t * (0.05 if snow else 0.22) + sin(i+t*0.0017)*22.0+sin(i)*59.0, size.x)
		if snow:
			draw_circle(Vector2(x, y), 1.2 + float(i % 4) * 0.45, Color(0.94, 0.98, 1.0, 0.79))
		else:
			draw_line(Vector2(x, y), Vector2(x - 5.0, y + 15.0), Color(0.72, 0.83, 0.95, 0.57), 1.25)
	if lightning:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.88, 0.91, 1.0, 0.18))
	_draw_fireworks()

# Preview 38.3 uses a runtime-only clock, armed at December 31 23:59.
# Opening a saved city on January 1 does not start a show.
var armed_year:=-1
var last_show:=-1
var firework_ms:=-1.0
var last_poll:=0.0

func holiday_tick(delta:float):
	if firework_ms>=0:
		firework_ms+=delta*1000
		if firework_ms>=24000:firework_ms=-1
		queue_redraw()
	last_poll+=delta
	if last_poll<(0.10 if armed_year>=0 else 1.0):return
	last_poll=0
	observe_calendar(Time.get_datetime_dict_from_system())

func observe_calendar(t:Dictionary):
	var eve:bool=t.month==12 and t.day==31 and t.hour==23 and t.minute==59
	var midnight:bool=t.month==1 and t.day==1 and t.hour==0 and t.minute==0 and t.second<10
	var start:bool=midnight and armed_year==t.year and t.year>last_show
	armed_year=t.year+1 if eve else -1
	if start:
		last_show=t.year
		firework_ms=0
		queue_redraw()

func _draw_fireworks():
	if firework_ms<0:return
	var seconds:=firework_ms/1000.0
	var scale_factor:=minf(size.x/1280.0,size.y/720.0)
	var colors:=[Color("#ffc54d"),Color("#66e8ff"),Color("#ff6a8e"),Color("#ac91ff"),Color("#67ffb9")]
	for i in 23:
		var launch:float=1.22*i if i<14 else 17.1+(i-14)*0.48
		var rise:float=0.78+0.07*(i%4)
		var t:=seconds-launch-rise
		if t < -rise or t>=2.05:continue
		var hue:Color=colors[i%5]
		var center:=size*Vector2(0.21+0.58*((i*7+5)%17)/16.0,0.22+0.19*((i*5+2)%9)/8.0)
		if t<0:
			var u:float=-t/rise
			var head:=center+Vector2((1 if i%2 else -1)*43*scale_factor*u,size.y*(0.18*u+0.29*u*u))
			draw_circle(head,3.0*scale_factor,hue)
			draw_line(head,head+Vector2(0,18)*scale_factor,hue,1.5*scale_factor)
		else:
			for j in 48:
				var life:=1.25+0.075*((j*7+i)%11)
				if t>=life:continue
				var angle:=2.399963*j+i*0.84
				var speed:=float(92 if j%3==0 else 170)+float((j*31+i*17)%59)
				var velocity:=Vector2(cos(angle),sin(angle))*speed
				var age:=maxf(0.0,t-0.115)
				var head:=center+(velocity*((1.0-exp(-1.55*t))/1.55)+Vector2(8,37)*t*t)*scale_factor
				var tail:=center+(velocity*((1.0-exp(-1.55*age))/1.55)+Vector2(8,37)*age*age)*scale_factor
				var c:=hue
				c.a=clampf((life-t)*1.5,0,1)
				draw_line(tail,head,c,1.3*scale_factor)
				draw_circle(head,1.1*scale_factor,c)
