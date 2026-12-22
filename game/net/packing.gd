class_name Packing
## Kleine Zahlenformate für die Netzpakete.


static func put_vector(out: StreamPeerBuffer, value: Vector2) -> void:
	out.put_float(value.x)
	out.put_float(value.y)


static func get_vector(from: StreamPeerBuffer) -> Vector2:
	var x := from.get_float()
	return Vector2(x, from.get_float())


static func put_angle(out: StreamPeerBuffer, angle: float) -> void:
	out.put_16(roundi(wrapf(angle, -PI, PI) / PI * 32767.0))


static func get_angle(from: StreamPeerBuffer) -> float:
	return from.get_16() / 32767.0 * PI


## Anteil von 0 bis 1.
static func put_share(out: StreamPeerBuffer, share: float) -> void:
	out.put_u8(roundi(clampf(share, 0.0, 1.0) * 255.0))


static func get_share(from: StreamPeerBuffer) -> float:
	return from.get_u8() / 255.0
