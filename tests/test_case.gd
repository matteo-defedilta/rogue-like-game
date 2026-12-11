class_name TestCase
extends RefCounted
## Base minimale per i test. Ogni metodo che inizia con `test_` è un test.
## Volutamente semplice: se serviranno funzioni avanzate valuteremo GUT o gdUnit4.

var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func check_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		failures.append("%s (atteso %s, ottenuto %s)" % [message, expected, actual])
