extends RefCounted
## The historical note: both languages have every section, every citation points at a source,
## every source is cited and linked, and the page opens on each section in both languages.


func _cites(text: String) -> Array:
	var out := []
	var re := RegEx.new()
	re.compile("\\[lb\\](\\d+)\\[rb\\]")
	for m in re.search_all(text):
		out.append(int(m.get_string(1)))
	return out


func test_sections_in_both_languages() -> void:
	T.check(Reference.SECTIONS.size() >= 4, "four sections at least")
	var cited := {}
	for s in Reference.SECTIONS:
		T.eq(s.size(), 4, "a section has its title and text in both languages")
		for k in 4:
			T.check(String(s[k]).strip_edges().length() > (3 if k % 2 == 0 else 300), "section part %d filled: %s" % [k, s[0]])
		var ci := _cites(s[1])
		var ce := _cites(s[3])
		ci.sort()
		ce.sort()
		T.eq(ci, ce, "the same citations in Italian and English: " + s[0])
		for n in ci:
			T.check(n >= 1 and n <= Reference.SOURCES.size(), "citation [%d] has a source" % n)
			cited[n] = true
	for i in Reference.SOURCES.size():
		T.check(cited.has(i + 1), "source %d is cited" % (i + 1))
		T.check(Reference.SOURCES[i][1].size() > 0, "source %d has a link" % (i + 1))
		for u in Reference.SOURCES[i][1]:
			T.check(String(u).begins_with("https://"), "source %d link: %s" % [i + 1, u])


func test_page_opens() -> void:
	var tree := T.tree
	T.check(tree != null, "a scene tree")
	if tree == null:
		return
	var app: Node = load("res://src/main.gd").new()
	app.params = {"noui": "1"}
	tree.root.add_child(app)
	for lang in ["it", "en"]:
		I18n.lang = lang
		var pages := Reference.pages()
		T.eq(pages.size(), Reference.SECTIONS.size() + 1, lang + ": the sections and the sources")
		for i in pages.size():
			app.show_reference(i)
			var rt: RichTextLabel = app.screen.find_child("ReferenceText", true, false)
			T.check(rt != null, "%s page %d: its text" % [lang, i])
			if rt != null:
				var txt := rt.get_parsed_text()
				T.check(txt.length() > 300, "%s page %d: text shown" % [lang, i])
				T.check(not txt.contains("[i]") and not txt.contains("[url"), "%s page %d: BBCode parsed" % [lang, i])
			var maps: Array = app.screen.find_children("*", "Control", true, false).filter(func(c): return c.get_script() == Reference.MapView)
			T.eq(maps.size(), 1 if i == Reference.MAP_PAGE else 0, "%s page %d: the map" % [lang, i])
	I18n.lang = "it"
	app.free()
