## One page of the bestiary (data/bestiary/*.tres). What people say about it is known from the start;
## what helps against it is written in once the hunter has met it.
class_name BestiaryEntry
extends Resource

@export var order: int = 0
@export var title: String = ""
@export var folk_name: String = ""
@export var met_flag: String = ""                 # a key in G.side
@export_multiline var said: String = ""           # what people say
@export_multiline var learned: String = ""        # what the hunter found out
@export var engraving: Texture2D
@export var source: String = ""                   # the sprite the engraving is cut from (tools/print_assets.py.txt)
