class_name ChunkLibrary
extends RefCounted

## The pool of hand-authored chunks (twelve of the 12-15 planned). Each zone draws
## from its own tagged pool; see ChunkAssembler for how they are stitched.

static var _chunks: Array[ChunkTemplate] = []


static func all() -> Array[ChunkTemplate]:
	if _chunks.is_empty():
		_chunks = _author()
	return _chunks


static func pool(zone: int, tag: String) -> Array[ChunkTemplate]:
	var found: Array[ChunkTemplate] = []
	for chunk in all():
		if chunk.zone == zone and chunk.tag == tag:
			found.append(chunk)
	return found


static func by_id(chunk_id: String) -> ChunkTemplate:
	for chunk in all():
		if chunk.id == chunk_id:
			return chunk
	return null


static func _author() -> Array[ChunkTemplate]:
	var built: Array[ChunkTemplate] = []
	for id in RelicSource.content.chunks:
		built.append(ChunkTemplate.from_info(RelicSource.content.chunk(id)))
	return built
