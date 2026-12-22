extends Control

var layout: Dictionary
var rain := 0.0
var show_map := false
var clock := 0.0

func chart(point: Array) -> Vector2:
	return Vector2(585 + float(point[0])*4, 410 + float(point[1])*0.9)

func ink(at: Vector2, words: String, size: int, color: Color):
	draw_string(ThemeDB.fallback_font,at,words,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _draw():
	if not show_map:
		for i in range(int(rain*135)):
			var x := fposmod(i*113.37 + clock*130,960)
			var y := fposmod(i*57.17 + clock*(485+i%9*17),540)
			draw_line(Vector2(x,y),Vector2(x-8,y+24),Color(0.65,0.77,0.93,0.14),1)
		return
	draw_rect(Rect2(0,0,960,540),Color("#080912cc"))
	draw_rect(Rect2(85,28,790,480),Color("#cdb583"))
	draw_rect(Rect2(98,41,764,454),Color("#ead6aa"))
	var brown := Color("#3d302c")
	var green := Color("#6a7956")
	for i in range(50):
		var x := 113.0 + fposmod(i*37.81,710)
		var y := 95.0 + fposmod(i*29.23,320)
		draw_arc(Vector2(x,y),19,0.4,2.4,9,Color("#cfb990"),1)
	ink(Vector2(124,76),"PORT ALDER DISTRICT",27,brown)
	ink(Vector2(780,92),"N",20,brown)
	draw_line(Vector2(787,101),Vector2(787,134),brown,3)
	for segment in layout.roads:
		var a := chart(segment.from)
		var b := chart(segment.to)
		draw_line(a,b,brown,9)
		draw_line(a,b,Color("#ba873e"),5)
	for segment in layout.roads:
		var a := chart(segment.from)
		var b := chart(segment.to)
		var label_at := (a+b)/2 + Vector2(8,-7)
		if a.x != b.x:
			label_at = Vector2(minf(a.x,b.x)+16,a.y-7)
		elif a.x < 400:
			label_at.x = a.x-121
		ink(label_at,segment.name,15,brown)
	for place in layout.places:
		var pt := chart(place.at)
		draw_circle(pt,4,green)
		ink(pt+Vector2(9,4),place.name,14,brown)
	ink(Vector2(124,461),"Freight gate is north of Alder Street on Pine Highway.",17,brown)
	ink(Vector2(124,484),"M  Fold map",15,brown)
