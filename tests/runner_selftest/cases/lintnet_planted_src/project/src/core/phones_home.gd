extends RefCounted
## Planted for LINT-NET: network calls on lines 7, 8 and 9. This comment names HTTPClient and doesn't count.


static func fetch() -> void:
	# HTTPRequest in a comment doesn't count either.
	var req: HTTPRequest = HTTPRequest.new()
	var peer: Variant = ClassDB.instantiate("WebSocketPeer")
	var addrs: Array = IP.resolve_hostname_addresses("example.com")
	req.free()
	print(peer, addrs)
