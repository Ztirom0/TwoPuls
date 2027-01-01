extends RefCounted

enum { BRIDGE, STORE, BOAT, COLD, DIVE, TRAIN, YARD }
const ORDER:=[0,1,5,6,2,7,8,9,10,11,12,13,14,15,16,17,18,3,4]
# The two hand-built maps have their own movement and geometry.
# Remaining entries set the track length (m) and base speed (m/s).
const LEGS:=[
	[-1,0,0.,"KRANHALLE"],
	[-1,0,0.,"NEGATIVLAGER"],
	[BOAT,500,4.0,"PUMPWERK"],
	[COLD,416,3.55,"KÜHLHAUS"],
	[DIVE,306,2.55,"FLUTSTOLLEN"],
	[TRAIN,830,6.6,"WERKSBAHN"],
	[YARD,446,3.85,"SCHROTTPLATZ"],
	[BRIDGE,456,3.8,"HÄNGEBÜHNE"],
	[BOAT,518,4.0,"ÜBERLAUFBECKEN"],
	[YARD,492,3.85,"SCHMELZWERK"],
	[COLD,444,3.55,"TIEFSPEICHER"],
	[DIVE,331,2.55,"DRUCKSTOLLEN"],
	[STORE,408,3.35,"CONTAINERHOF"],
	[TRAIN,846,6.6,"RÜCKFAHRT"]
]
static func title(index:int)->String:
	return preload("res://scripts/course.gd").TITLES[index] if index<5 else LEGS[index-5][3]
static func next(index:int)->int:
	return ORDER[ORDER.find(index)+1]
