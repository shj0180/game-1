extends Node
## 击杀奖励：每击杀一只妖魔，通过游戏服务器代理调用学科平台外部灵石接口 +5 灵石。
## 代理转发由 tools/serve_web.py 的 /api/ext/stone/point 完成（钥匙只在服务器端持有，不进网页包）。
## Web 端走同源（window.location.origin），桌面端走本机 8008 的代理。

const REWARD_STONES := 5
const REASON := "单词防线击杀妖魔"
const PROXY_PATH := "/api/ext/stone/point"
const DEFAULT_BASE := "http://127.0.0.1:8008"
const MAX_ATTEMPTS := 8
const REQUEST_TIMEOUT := 6.0

## 可在测试/调试时置为 false 关掉网络请求。
var enabled := true

var _http: HTTPRequest
var _retry_timer: Timer
var _queue: Array = []  # [{delta, reason, ref, attempts}]
var _inflight := false
var _session_id := ""
var _kill_seq := 0

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		enabled = false
	_session_id = "%d%04d" % [int(Time.get_unix_time_from_system() * 1000.0), randi() % 10000]
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT
	add_child(_http)
	_http.request_completed.connect(_on_request_completed)
	_retry_timer = Timer.new()
	_retry_timer.one_shot = true
	add_child(_retry_timer)
	_retry_timer.timeout.connect(_pump)

## 击杀一只妖魔 → 入队一次 +5 灵石（同一 kill 的 ref 固定，重试不会重复计）。
func reward_kill() -> void:
	if not enabled:
		return
	_kill_seq += 1
	var ref := "wd-%s-%d" % [_session_id, _kill_seq]
	_queue.append({"delta": REWARD_STONES, "reason": REASON, "ref": ref, "attempts": 0})
	_pump()

func pending_count() -> int:
	return _queue.size() + (1 if _inflight else 0)

func _base_url() -> String:
	var env_base := OS.get_environment("STONE_API_BASE")
	if env_base != "":
		return env_base
	if OS.has_feature("web"):
		var origin = JavaScriptBridge.eval("window.location.origin", true)
		if origin is String and String(origin) != "":
			return String(origin)
	return DEFAULT_BASE

func _pump() -> void:
	if _inflight or _queue.is_empty():
		return
	var job: Dictionary = _queue[0]
	_inflight = true
	var url := _base_url() + PROXY_PATH
	var body := JSON.stringify({"delta": job["delta"], "reason": job["reason"], "ref": job["ref"]})
	var headers := PackedStringArray(["Content-Type: application/json"])
	var err := _http.request(url, headers, HTTPClient.METHOD_POST, body)
	if err != OK:
		_inflight = false
		_retry_later(job)

func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_inflight = false
	if _queue.is_empty():
		return
	var job: Dictionary = _queue[0]
	var data = null
	if result == HTTPRequest.RESULT_SUCCESS and response_code == 200:
		data = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary and bool(data.get("ok", false)):
		_queue.pop_front()
		_pump()
		return
	# 明确不会再成功的错误直接丢弃，其余（网络失败/上游不可达）用同一个 ref 重试
	if data is Dictionary and data.has("error"):
		var e := String(data.get("error", ""))
		if e == "bad_key" or e == "bad_delta" or e == "empty_purse" or e == "duplicate" or e == "forbidden" or e == "bad_json":
			push_warning("[stone] 奖励被拒（不重试）: %s %s" % [e, String(data.get("detail", ""))])
			_queue.pop_front()
			_pump()
			return
	_retry_later(job)

func _retry_later(job: Dictionary) -> void:
	job["attempts"] = int(job.get("attempts", 0)) + 1
	if int(job["attempts"]) >= MAX_ATTEMPTS:
		push_warning("[stone] 奖励请求重试 %d 次仍失败，放弃 ref=%s" % [MAX_ATTEMPTS, String(job.get("ref", ""))])
		if not _queue.is_empty():
			_queue.pop_front()
		_pump()
		return
	var wait := minf(pow(2.0, float(job["attempts"]) - 1.0), 15.0)
	_retry_timer.start(wait)
