extends SceneTree
# Boot the real menu and render every environment. Can also be run against
# the exported game with an external copy of this script.
var game
func _initialize():call_deferred("run")
func run():
	var main=load("res://main.tscn")
	if not main:
		quit(1)
		return
	game=main.instantiate()
	root.add_child(game)
	await process_frame
	if not game.has_method("command") or game.screen!="main":
		printerr("Startup failed. Could not open the main menu.")
		quit(1)
		return
	print("Menu loaded, Steam ",game.net.available,", TwinKeys ",ClassDB.class_exists("TwinKeys"),", audio ",AudioServer.get_driver_name())
	game.command("local")
	game.command("shared")
	for i in game.Trip.ORDER:
		if i!=0:game._launch(i)
		for frame in 7:await process_frame
		if game.screen!="play" or not game.world or game.deck!=i:
			printerr("Stage failed: ",i)
			quit(1)
			return
		if game.runner!=game.Trip.ORDER.find(i)%2 or game.role_line().is_empty():
			printerr("Incorrect controls at station ",i)
			quit(1)
			return
		print("OK ",game.level_title())
	game.command("leave")
	await process_frame
	print("PASS launch")
	game.command("exit")
