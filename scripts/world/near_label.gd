class_name NearLabel
extends RefCounted
## A label that is read up close and fades out beyond `end_m` (2026-12-06: the world was covered in floating text).
## Its own visibility range, which LegibleLabels leaves as it is.

static func near(l: Label3D, end_m: float) -> void:
	l.visibility_range_end = end_m
	l.visibility_range_end_margin = end_m * 0.25
	l.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
