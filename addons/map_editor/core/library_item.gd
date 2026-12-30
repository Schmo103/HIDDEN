@tool
class_name LibraryItem
extends RefCounted
## Something that can be placed: a scene, and how the library shows it.

var path := ""
var label := ""
var category := ""
## Buildings go into their own layer, and the land is levelled under them.
var is_building := false
