class_name RichText
extends RefCounted
## Static helpers for rich text in player-facing lines (dialogue, later quest
## text): short tags that colour important words.
##
## Lines in the localization tables may use these tags around words, and any
## of RichTextLabel's own BBCode ([b], [i], [color=#hex]...):
##   [quest]The Lost Book[/quest]   a quest's name (gold)
##   [item]old book[/item]          an item (pale blue)
##   [place]the house[/place]       a place (green)
## to_bbcode() turns the tags into BBCode colours for a RichTextLabel with
## bbcode_enabled. Translators keep the tags around the matching words.
## Documentation/Localization.md → "Rich text".

## Tag name -> its colour.
const TAG_COLORS: Dictionary[String, Color] = {
	"quest": UiStyle.COLOR_GOLD,
	"item": Color("#8fc7ff"),
	"place": UiStyle.COLOR_GAIN,
}


## Returns text with its colour tags ([quest]...[/quest]) turned into BBCode
## ([color=#eac45c]...[/color]). Other BBCode is left as it is.
static func to_bbcode(text: String) -> String:
	for tag: String in TAG_COLORS:
		var color := "[color=#%s]" % TAG_COLORS[tag].to_html(false)
		text = text.replace("[%s]" % tag, color).replace("[/%s]" % tag, "[/color]")
	return text

