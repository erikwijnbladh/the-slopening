extends RefCounted
## Save files are bounded, versioned data, with no executable objects. Write to
## a temporary file before retiring the previous good save to a fallback slot.

const Sand := preload("res://src/world/sand.gd")
const Career := preload("res://src/play/career.gd")
const VERSION := 1
const MAGIC := "COVE"
const MAX_HEADER := 1048576

var path: String


func _init(filename := "user://island.sav") -> void:
	path = filename


func write(book: Career, field: Sand, point: Vector3, yaw: float, pitch: float) -> bool:
	var meta := var_to_bytes({
		"career":book.to_dict(), "position":point, "yaw":yaw, "pitch":pitch,
		"mass":field.mass, "full":field.full
	})
	var volume := field.density.compress(FileAccess.COMPRESSION_ZSTD)
	var tmp := path + ".tmp"
	var stream := FileAccess.open(tmp, FileAccess.WRITE)
	if not stream:
		return false
	stream.store_buffer(MAGIC.to_ascii_buffer())
	stream.store_32(VERSION)
	stream.store_32(meta.size())
	stream.store_32(hash(meta))
	stream.store_32(hash(volume))
	stream.store_buffer(meta)
	stream.store_buffer(volume)
	stream.flush()
	var ok := stream.get_error() == OK
	stream.close()
	if not ok:
		return false
	var dir := DirAccess.open(path.get_base_dir())
	var name := path.get_file()
	if dir.file_exists(name):
		if dir.rename(name, name+".bak") != OK:
			return false
	return dir.rename(name+".tmp",name) == OK


func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path+".bak")


func read() -> Dictionary:
	for suffix in ["", ".bak"]:
		var save := _read_file(path+suffix)
		if save:
			save["fallback"] = not suffix.is_empty()
			return save
	return {}


func _read_file(filename: String) -> Dictionary:
	if not FileAccess.file_exists(filename):
		return {}
	var stream := FileAccess.open(filename, FileAccess.READ)
	if not stream or stream.get_length() < 21 or stream.get_length() > Sand.COUNT + MAX_HEADER:
		return {}
	if stream.get_buffer(4).get_string_from_ascii() != MAGIC or stream.get_32() != VERSION:
		return {}
	var length := stream.get_32()
	if length > MAX_HEADER or length > stream.get_length() - 21:
		return {}
	var meta_hash := stream.get_32()
	var volume_hash := stream.get_32()
	var meta := stream.get_buffer(length)
	var compressed := stream.get_buffer(stream.get_length()-stream.get_position())
	stream.close()
	if hash(meta) != meta_hash or hash(compressed) != volume_hash:
		return {}
	var data = bytes_to_var(meta)
	if not data is Dictionary or not data.get("career") is Dictionary:
		return {}
	if typeof(data.get("position")) != TYPE_VECTOR3 or not data.position.is_finite():
		return {}
	for key in ["yaw","pitch"]:
		if typeof(data.get(key)) != TYPE_FLOAT or not is_finite(data[key]):
			return {}
	if typeof(data.get("mass")) != TYPE_INT or typeof(data.get("full")) != TYPE_INT:
		return {}
	var book := Career.new()
	if not book.load_dict(data.career):
		return {}
	if book.sold + book.sand_units != data.full - data.mass:
		return {}
	var volume := compressed.decompress(Sand.COUNT,FileAccess.COMPRESSION_ZSTD)
	if volume.size() != Sand.COUNT:
		return {}
	data.volume = volume
	return data
