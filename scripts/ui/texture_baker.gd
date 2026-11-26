extends RefCounted
## Ağır doku üretimi işçi iş parçacıklarında yapılır. Piksel döngüleri ana iş parçacığını meşgul etmez;
## ana iş parçacığı yalnızca bitmiş görüntüyü dokuya çevirip yerine koyar (kare başına küçük bir iş).
##
## Her iş iki parçadır: `build` bir `Image` döndürür (sahne ağacına ve paylaşılan duruma dokunmaz,
## işçi iş parçacığında çalışır), `finish` hazır `ImageTexture`'ı alıp önbelleğe koyar (ana iş
## parçacığında çalışır). İş parçacığı kullanılamıyorsa iş ana iş parçacığında, sırası geldiğinde yapılır.

var _jobs: Array[Dictionary] = []


## Bu makinede işçi iş parçacığı kullanılabilir mi? (Dış iş parçacığı olmayan web sürümünde değil.)
static func available() -> bool:
	return not OS.has_feature("nothreads")


## Hemen başlayıp bitmesini bekleyen toplu pişirme: menü açılmadan önce gereken dokular çekirdeklere
## yayılır, toplam süre tek tek üretmenin toplamı yerine en uzun işin süresine iner.
static func bake_now(jobs: Array[Dictionary]) -> void:
	var baker := new()
	for job in jobs:
		baker.add(job["build"], job["finish"])
	baker.finish_all()


func pending() -> int:
	return _jobs.size()


## `build`: Callable -> Image. `finish`: Callable(ImageTexture).
func add(build: Callable, finish: Callable) -> void:
	var job := {"build": build, "finish": finish, "image": null, "task": -1}
	if available():
		# çözüm sözlüğü iş bitene kadar yalnızca işçi tarafından yazılır
		job["task"] = WorkerThreadPool.add_task(func(): job["image"] = build.call(), false, "doku")
	_jobs.append(job)


## Hazır olanları sırayla dokuya çevirir; `deadline` (mikrosaniye saati) geçince bırakır.
## `deadline` 0 ise hepsini bekler. Hâlâ bekleyen iş varsa true döner.
func collect(deadline: int) -> bool:
	var index := 0
	while index < _jobs.size():
		var job := _jobs[index]
		if job["task"] >= 0 and deadline > 0 and not WorkerThreadPool.is_task_completed(job["task"]):
			index += 1   # işçi bitirmedi: sıradakilere bak, bunu sonraki kareye bırak
			continue
		_complete(job)
		_jobs.remove_at(index)
		if deadline > 0 and Time.get_ticks_usec() >= deadline:
			break
	return not _jobs.is_empty()


## Bütün işler bitene kadar bekler.
func finish_all() -> void:
	collect(0)


func _complete(job: Dictionary) -> void:
	if job["task"] >= 0:
		WorkerThreadPool.wait_for_task_completion(job["task"])
	var image: Image = job["image"]
	if image == null:
		image = job["build"].call()   # iş parçacığı yok ya da işçi sonuç vermedi: burada üret
	job["finish"].call(ImageTexture.create_from_image(image))
