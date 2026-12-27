# SPDX-License-Identifier: GPL-2.0-or-later
# Diagnostic only. Do not gate releases until both the 2D and 3D simulation
# serialize their per-world economic RNG. This deliberately bypasses game frames.
extends SceneTree

func _initialize():
	run.call_deferred()

func replay(engine:Object,path:String)->Array:
	var error:String=engine.load_city(path)
	assert(error.is_empty(),error)
	var samples:Array=[]
	for month in 4:
		var left:=100
		while left>0:
			var step:=mini(32,left)
			assert(engine.advance(step,0).is_empty())
			left-=step
		var s:Dictionary=engine.snapshot()
		samples.append([s.day,s.population,s.money,s.tech,s.buildings])
	return samples

func run():
	var engine:Object=ClassDB.instantiate("CityEvolutionEngine")
	var art=preload("res://scripts/city_art.gd").new()
	assert(art.initialize(engine))
	var path:=ProjectSettings.globalize_path("res://assets/opening/good_times.scn.gz")
	var first:=replay(engine,path)
	var second:=replay(engine,path)
	print("Engine-only replay: [day, population, money, tech, buildings]")
	print("A: ",first)
	print("B: ",second)
	if first==second: print("Replay matched this time; repeat across processes and platforms.")
	else: print("Replay diverged. Shared simulation RNG/state is not yet reproducible.")
	quit()
