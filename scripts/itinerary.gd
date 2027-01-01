extends RefCounted

enum { BRIDGE, STORE, BOAT, COLD, DIVE, TRAIN, YARD }
const ORDER:=[0,1,5,6,2,7,8,9,10,11,12,13,14,15,16,17,18,3,4]
# Distances in metres. The second visit to each type uses a different route,
# new hazards and a different objective.
const LEGS:=[
	[BRIDGE,420,3.8,"KRANHALLE","Zwischen den Lasten fehlt der Boden. Folgt den grünen Kanten."],
	[STORE,376,3.35,"HOCHREGALLAGER","Er hört jeden Splitter. Bleibt auf den schwarzen Gummimatten."],
	[BOAT,500,4.0,"PUMPWERK","Das Beiboot treibt ab. Paddelt gemeinsam links und rechts im Wechsel."],
	[COLD,416,3.55,"KÜHLHAUS","Eure Maske friert zu. Wischt sie gemeinsam mit links frei."],
	[DIVE,306,2.55,"FLUTSTOLLEN","Holt unter den grünen Lampen Luft. Unter den Schotten müsst ihr tauchen."],
	[TRAIN,830,6.6,"WERKSBAHN","W beschleunigt, S bremst. Stellt die Weiche in Richtung der grünen Lampe."],
	[YARD,446,3.85,"SCHROTTPLATZ","Die Hunde sind weg. Lenkt das Wesen mit einem Wurf auf die Fässer ab."],
	[BRIDGE,456,3.8,"HÄNGEBÜHNE","Die Lasten schwingen. Schaut vor dem Absprung auf die Ketten."],
	[BOAT,518,4.0,"ÜBERLAUFBECKEN","Die Turbinen laufen wieder. Die Strömung drückt euch gegen die Pfeiler."],
	[YARD,492,3.85,"ZERLEGEHOF","Das Tor zur Stadt ist verschweißt. Unter den Wracks führt ein Weg zurück."],
	[COLD,444,3.55,"TIEFSPEICHER","Die Tür steht offen. Eure eigenen Fußspuren führen schon hinein."],
	[DIVE,331,2.55,"DRUCKSTOLLEN","Die Notbeleuchtung ist ausgefallen. Folgt den Blasen zum nächsten Luftloch."],
	[STORE,408,3.35,"VERSANDHALLE","Es wartet hinter den Regalen. Wenn es ruft, bleibt tief und still."],
	[TRAIN,846,6.6,"RÜCKFAHRT","Die letzte Bahn führt direkt zur Gießerei. Vor roten Kurven bremsen."]
]
static func title(index:int)->String:
	return preload("res://scripts/course.gd").TITLES[index] if index<5 else LEGS[index-5][3]
static func next(index:int)->int:
	return ORDER[ORDER.find(index)+1]

static func objective(kind:int)->String:
	return ["Überquert die Lasten.","Bleibt leise.","Haltet das Boot auf Kurs.","Erreicht den Kälteschutz.","Findet die Luftlöcher.","Erreicht die Endstation.","Lenkt den Jäger ab."][kind]
