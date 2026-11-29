extends Node2D

var passed = 0
var total = 0

func check(cond: bool, label: String) -> void:
    total += 1
    if cond:
        passed += 1
        print("  PASS: " + label)
    else:
        print("  FAIL: " + label)

func _ready() -> void:
    print("=== Paths Tests ===")
    
    # getAtPath shallow
    var obj = {"a": 1, "b": 2, "c": 3}
    check(Paths.get_at_path(obj, ["a"]) == 1, "get shallow a")
    check(Paths.get_at_path(obj, ["b"]) == 2, "get shallow b")
    check(Paths.get_at_path(obj, ["c"]) == 3, "get shallow c")
    
    # getAtPath nested
    var obj2 = {"user": {"name": "Alice", "address": {"city": "NYC", "zip": 10001}}}
    check(Paths.get_at_path(obj2, ["user", "name"]) == "Alice", "get nested name")
    check(Paths.get_at_path(obj2, ["user", "address", "city"]) == "NYC", "get nested city")
    check(Paths.get_at_path(obj2, ["user", "address", "zip"]) == 10001, "get nested zip")
    
    # getAtPath array
    var obj3 = {"items": [10, 20, 30]}
    check(Paths.get_at_path(obj3, ["items", 0]) == 10, "get array 0")
    check(Paths.get_at_path(obj3, ["items", 1]) == 20, "get array 1")
    check(Paths.get_at_path(obj3, ["items", 2]) == 30, "get array 2")
    
    # getAtPath deep
    var obj4 = {"a": {"b": {"c": {"d": {"e": "deep value"}}}}}
    check(Paths.get_at_path(obj4, ["a", "b", "c", "d", "e"]) == "deep value", "get deep")
    
    # setAtPath shallow
    var obj5 = {"a": 1, "b": 2, "c": 3}
    var r5 = Paths.set_at_path(obj5, ["b"], 99)
    check(r5["a"] == 1 and r5["b"] == 99 and r5["c"] == 3, "set shallow value")
    check(obj5["b"] == 2, "set shallow original unchanged")
    
    # setAtPath nested
    var obj6 = {"user": {"name": "Alice", "age": 30}, "admin": false}
    var r6 = Paths.set_at_path(obj6, ["user", "name"], "Bob")
    check(r6["user"]["name"] == "Bob", "set nested name")
    check(r6["user"]["age"] == 30, "set nested preserves age")
    check(obj6["user"]["name"] == "Alice", "set nested original unchanged")
    
    # setAtPath deep
    var obj7 = {"a": {"b": {"c": {"d": {"e": 42}}}}}
    var r7 = Paths.set_at_path(obj7, ["a", "b", "c", "d", "e"], 100)
    check(Paths.get_at_path(r7, ["a", "b", "c", "d", "e"]) == 100, "set deep new value")
    check(Paths.get_at_path(obj7, ["a", "b", "c", "d", "e"]) == 42, "set deep original unchanged")
    
    # setAtPath array
    var obj8 = {"items": [1, 2, 3]}
    var r8 = Paths.set_at_path(obj8, ["items", 1], 99)
    check(r8["items"][0] == 1 and r8["items"][1] == 99 and r8["items"][2] == 3, "set array value")
    check(obj8["items"][1] == 2, "set array original unchanged")
    
    # setAtPath preserves siblings
    var obj9 = {"user": {"name": "Alice", "age": 30, "email": "alice@example.com"}}
    var r9 = Paths.set_at_path(obj9, ["user", "age"], 31)
    check(r9["user"]["name"] == "Alice", "set preserves name")
    check(r9["user"]["age"] == 31, "set preserves age updated")
    check(r9["user"]["email"] == "alice@example.com", "set preserves email")
    
    # round-trip
    var obj10 = {"data": {"users": [{"id": 1, "name": "Alice"}, {"id": 2, "name": "Bob"}]}}
    var orig = Paths.get_at_path(obj10, ["data", "users", 1, "name"])
    check(orig == "Bob", "round-trip get")
    var updated = Paths.set_at_path(obj10, ["data", "users", 1, "name"], "Robert")
    check(Paths.get_at_path(updated, ["data", "users", 1, "name"]) == "Robert", "round-trip set")
    check(Paths.get_at_path(obj10, ["data", "users", 1, "name"]) == "Bob", "round-trip original")
    
    print("=== %d/%d Paths Tests Passed ===" % [passed, total])