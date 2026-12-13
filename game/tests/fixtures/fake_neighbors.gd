extends Node
## Stands in for the pocket service in client tests: canned answers, and the calls it got.

var answers := {}
var calls: Array = []
var endpoint := "http://127.0.0.1:1"

func available() -> bool:
	return true

func post(path: String, body: Dictionary) -> Dictionary:
	calls.append([path, body])
	return answers.get(path, {"ok": false, "reason": "offline"})
