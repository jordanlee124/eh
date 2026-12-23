class_name Painter
extends Node
## Paints each world's relief into textures once, one world at a time, so the
## globes stay cheap to draw. Same seed, same picture.

const ROCK := preload("res://view/shaders/bake_rock.gdshader")
const GAS := preload("res://view/shaders/bake_gas.gdshader")

static var _cloud: ImageTexture

## Small bodies share a handful of pictures, kept here. Nobody will see them up close.
const POOL := 6
var _pool: Dictionary = {}
var _queue: Array[Dictionary] = []
var _busy: bool = false


## A small tiling cloud pattern shared by the dust, the disc, the sky and comet tails.
static func cloud() -> ImageTexture:
	if _cloud == null:
		var noise := FastNoiseLite.new()
		noise.seed = 7
		noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		noise.frequency = 0.012
		noise.fractal_octaves = 5
		noise.domain_warp_enabled = true
		noise.domain_warp_amplitude = 24.0
		var image: Image = noise.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_cloud = ImageTexture.create_from_image(image)
	return _cloud


static func wide() -> int:
	return 1024 if OS.has_feature("web") else 2048


## For the dozens of small bodies that will mostly be gone within the hour.
func paint_small(noise_seed: int, done: Callable) -> void:
	paint(posmod(noise_seed, POOL), false, 512, done)


## Calls done(textures) when ready: two textures for rock, one for gas.
func paint(noise_seed: int, gas: bool, width: int, done: Callable) -> void:
	_queue.append({"seed": noise_seed, "gas": gas, "width": width, "done": done})
	if not _busy:
		_work()


func waiting() -> int:
	return _queue.size() + (1 if _busy else 0)


func _work() -> void:
	_busy = true
	while not _queue.is_empty():
		var job: Dictionary = _queue.pop_front()
		var textures: Array[Texture2D] = []
		var shared: bool = job.seed < POOL and not job.gas
		if shared and _pool.has(job.seed):
			textures = _pool[job.seed]
		else:
			for layer: int in (1 if job.gas else 2):
				textures.append(await _bake(job, layer))
			if shared:
				_pool[job.seed] = textures
		var done: Callable = job.done
		if done.is_valid():
			done.call(textures)
	_busy = false


func _bake(job: Dictionary, layer: int) -> Texture2D:
	var size := Vector2i(job.width, job.width / 2)
	var board := SubViewport.new()
	board.size = size
	board.transparent_bg = true
	board.disable_3d = true
	board.render_target_update_mode = SubViewport.UPDATE_ONCE
	var paint_with := ShaderMaterial.new()
	paint_with.shader = GAS if job.gas else ROCK
	var luck := RandomNumberGenerator.new()
	luck.seed = job.seed
	paint_with.set_shader_parameter("offset", Vector3(luck.randf(), luck.randf(), luck.randf()) * 60.0)
	if job.gas:
		paint_with.set_shader_parameter("bands", luck.randf_range(4.5, 8.0))
	else:
		paint_with.set_shader_parameter("layer", layer)
	var sheet := ColorRect.new()
	sheet.size = size
	sheet.material = paint_with
	board.add_child(sheet)
	add_child(board)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image: Image = board.get_texture().get_image()
	board.queue_free()
	if image == null: # running with no screen, as the tests do
		return PlaceholderTexture2D.new()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
