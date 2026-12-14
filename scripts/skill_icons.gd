extends RefCounted

# Original vector icons, rendered by Godot. No raster artwork or reference-game assets.
var cache = {}

func texture(id: String) -> Texture2D:
	if cache.has(id):return cache[id]
	var svg='<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 48 48"><g fill="none" stroke="white" stroke-width="2.7" stroke-linecap="round" stroke-linejoin="round">'+body(id)+'</g></svg>'
	var image=Image.new()
	var status=image.load_svg_from_string(svg)
	if status!=OK:return null
	var result=ImageTexture.create_from_image(image)
	cache[id]=result
	return result

func body(id: String) -> String:
	var parts=id.split("_")
	if parts.size()==2 and int(parts[1])>=5:
		return body(parts[0]+"_"+str([3,2,4,4][int(parts[1])-5]))
	match id:
		"tool_1":return '<path d="M27 5h12v6a6 6 0 0 1-12 0zM33 17 18 32M10 25l14 14-5 5a10 10 0 0 1-14-14z"/>'
		"tool_2":return '<path d="M7 18h29v20H7zM29 18V8h10M12 38v5m18-5v5"/><circle cx="21" cy="28" r="7"/><path d="M21 21v14m-7-7h14m-12-5 10 10m-10 0 10-10"/>'
		"tool_3":return '<path d="M6 29h14V18h8v20H6zM28 23h7m-7 10h7M35 7c7 6-3 7 2 14 9-2 7-11-2-14zM12 38v5"/>'
		"tool_4":return '<path d="M5 19h13v12H5zM18 21l13-8v24l-13-8M35 15l8-7m-7 16h9m-10 9 8 7M27 8h7m3 31v5"/>'
		"work_1":return '<path d="M11 41 7 28l3-8 5 4V11a4 4 0 0 1 8 0v10-13a4 4 0 0 1 8 0v14-9a4 4 0 0 1 8 0v14l-5 14zM15 24l5 6m-8 6h23"/>'
		"work_2":return '<circle cx="24" cy="24" r="13"/><circle cx="24" cy="24" r="4"/><path d="M24 4v10m0 20v10M4 24h10m20 0h10"/>'
		"work_3":return '<path d="M7 20a18 18 0 0 1 31-8l4 5M42 7v10H32M41 28a18 18 0 0 1-31 8l-4-5M6 41V31h10M21 15l-5 11h8l-2 9 11-15h-9l3-5"/>'
		"work_4":return '<path d="m19 5 1 6-5 3-5-2-5 8 5 4v5l-5 3 5 8 6-2 4 2 1 5h9l1-6 4-3 6 2 4-8-5-4v-5l5-3-4-8-6 2-5-3-1-5z"/><circle cx="25" cy="25" r="8"/>'
		"bag_1":return '<path d="M15 12V9a9 9 0 0 1 18 0v3M10 15h28v28H10zM10 24h28M16 31h16v7H16zM16 19v8m16-8v8"/>'
		"bag_2":return '<path d="M13 18h22v19H13zM8 42h32M24 3v10m-5-5 5 5 5-5M4 25h7m-5-5 5 5-5 5M44 25h-7m5-5-5 5 5 5M18 23h12m-12 6h12"/>'
		"bag_3":return '<ellipse cx="24" cy="11" rx="13" ry="6"/><path d="M11 11v27c0 8 26 8 26 0V11M11 24c0 8 26 8 26 0M11 36c0 8 26 8 26 0M19 5V1h10v4"/>'
		"bag_4":return '<path d="M6 8h11v8h-6v14h15v-6h11v17H26v-6H6zM6 6v12m18 6h15M33 4c-11 13-9 17 0 17s11-4 0-17z"/>'
		"move_1":return '<path d="M11 7h14v19l13 4 5 7v6H6V29l5-7zM11 15h9m-9 6h9M7 37h35"/>'
		"move_2":return '<path d="M22 10h10v15l9 3 4 6v6H16V29l6-8zM3 12h12M1 21h13M5 30h8M17 35h26"/>'
		"move_3":return '<path d="M11 5h14v18l13 5 5 6v5H6V26l5-6zM7 33h35M10 39v6m10-6v6m10-6v6m10-6v6M11 13h9"/>'
		"move_4":return '<path d="M8 43V5m0 1c11-7 21 8 32 1v20c-11 7-21-8-32-1M24 12v13m-6-7 6-6 6 7M4 43h16"/>'
		"eco_1":return '<path d="M22 8c9 9-3 10 2 18 7-3 7-9 7-9 12 15 1 24-8 24S5 33 14 22c-1 8 5 9 6 5-4-5 4-11 2-19zM5 16V6h10M5 6l9 9M42 33v10H32m10 0-9-9"/>'
		"eco_2":return '<path d="m28 3-17 24h13l-3 18 18-26H26zM4 13h8M1 22h8M37 36h8"/>'
		"eco_3":return '<circle cx="24" cy="24" r="12"/><path d="M28 18h-7c-5 0-5 6 0 6h6c5 0 5 6 0 6h-7m4-15v18M5 16V6h10M5 6l8 8M43 32v10H33m10 0-8-8"/>'
		"eco_4":return '<path d="M29 5a12 12 0 0 0-13 16L4 34a6 6 0 0 0 9 9l12-14A12 12 0 0 0 41 14l-9 9-8-8z"/><circle cx="9" cy="38" r="1"/><path d="M32 37h12"/>'
		"auto_1":return drone()
		"auto_2":return '<g transform="translate(-4,-4) scale(.78)">'+drone()+'</g><g transform="translate(14,15) scale(.65)">'+drone()+'</g>'
		"auto_3":return '<circle cx="27" cy="25" r="13"/><circle cx="27" cy="25" r="3"/><path d="M27 22c-11-7-14 5-3 6m6-4c11-7 0-16-4-4m2 8c0 13 13 8 5-2M3 11l10 6M1 25h10M3 39l10-6"/>'
		"auto_4":return '<circle cx="24" cy="24" r="19"/><circle cx="24" cy="24" r="12"/><circle cx="24" cy="24" r="5"/><path d="m24 24 15-15M24 5v6M5 24h6m13 13v6m13-19h6"/><circle cx="16" cy="15" r="2" fill="white"/>'
		"lock":return '<rect x="10" y="21" width="28" height="22" rx="4"/><path d="M16 21V12a8 8 0 0 1 16 0v9M24 29v6"/>'
		"check":return '<path d="m10 25 9 9 20-22" stroke-width="5"/>'
	return '<circle cx="24" cy="24" r="15"/>'

func drone() -> String:
	return '<circle cx="10" cy="10" r="7"/><circle cx="38" cy="10" r="7"/><circle cx="10" cy="38" r="7"/><circle cx="38" cy="38" r="7"/><path d="m15 15 6 6m6 6 6 6m0-18-6 6m-6 6-6 6"/><rect x="17" y="17" width="14" height="14" rx="4"/>'
