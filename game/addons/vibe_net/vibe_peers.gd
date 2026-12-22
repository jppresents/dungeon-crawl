class_name VibePeers
extends RefCounted
## Wer gerade da ist, und welche Paketnummer zuletzt kam (rein, testbar).
## UDP kann Pakete vertauschen oder doppelt liefern: verarbeitet wird nur, was eine höhere
## Nummer hat als alles vorher vom selben Absender.

## So lange (ms) ohne Paket gilt ein Mitspieler als weg.
var timeout_ms: int = 3000
## So lange (ms) bleibt die letzte Nummer eines Gegangenen gemerkt, damit ein verspätetes Paket
## ihn nicht zurückholt.
var forget_ms: int = 15000

var _numbers: Dictionary[int, int] = {}
var _seen_ms: Dictionary[int, int] = {}
var _present: Dictionary[int, bool] = {}


## true = neues Paket, verarbeiten. false = alt oder doppelt.
func accept(sender: int, number: int, now_ms: int) -> bool:
	if number <= int(_numbers.get(sender, -1)):
		return false
	_numbers[sender] = number
	_seen_ms[sender] = now_ms
	_present[sender] = true
	return true


## Abmeldung; true, wenn der Absender bis dahin da war.
func leave(sender: int, number: int, now_ms: int) -> bool:
	if number < int(_numbers.get(sender, -1)):
		return false
	_numbers[sender] = number
	_seen_ms[sender] = now_ms
	return _present.erase(sender)


## Entfernt stumme Mitspieler und gibt sie zurück.
func expire(now_ms: int) -> Array[int]:
	var gone: Array[int] = []
	for sender: int in _seen_ms.keys():
		var age: int = now_ms - _seen_ms[sender]
		if age > timeout_ms and _present.erase(sender):
			gone.append(sender)
		if age > forget_ms:
			_seen_ms.erase(sender)
			_numbers.erase(sender)
	return gone


## Alle weg (Verbindung beendet); gibt zurück, wer da war.
func clear() -> Array[int]:
	var gone: Array[int] = []
	gone.assign(_present.keys())
	_present.clear()
	_numbers.clear()
	_seen_ms.clear()
	return gone


func count() -> int:
	return _present.size()
