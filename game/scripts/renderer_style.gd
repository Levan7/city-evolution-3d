# SPDX-License-Identifier: GPL-2.0-or-later
# The Alpha 9.5 OpenGL scene is the reference. RenderingDevice combines
# light in linear space instead of Compatibility's sRGB additive passes.
# Estimate the sun contribution required to retain the reference contrast,
# leaving ambient/shadow energy and the authored surface pigments alone.
extends RefCounted

const REFERENCE_COSINE:=0.78

static func is_rendering_device()->bool:
	return RenderingServer.get_current_rendering_method() in ["mobile","forward_plus"]

# Optional daylight experiment from the supplied snowy, clear daylight sample.
# Fade back to the authored night energy. Never amplify the OpenGL reference.
static func trial_ambient(ambient:float,darkness:float)->float:
	return lerpf(ambient*0.80,ambient,smoothstep(0.35,0.90,darkness))

static func directional_energy(sun:float,ambient:float,darkness:float,shadows:bool,rd:bool,trial:=false)->float:
	if rd and trial:
		return lerpf(sun*4.0,sun,smoothstep(0.35,0.90,darkness))
	if not rd or not shadows:
		return sun
	# Approximate two display-space light passes by composing their intensities
	# before converting back to linear energy. Calibrate on lit ground, not
	# white pixels: clamp highlight energy to protect texture detail. At night
	# the reference uses its own subdued illumination, not daylight gain.
	var direct:=maxf(0.0,sun*REFERENCE_COSINE)
	var reflected:=maxf(0.0,ambient)
	var display_total:=pow(reflected,1.0/2.2)+pow(direct,1.0/2.2)
	var total:=minf(pow(display_total,2.2),1.46)
	var matched:=maxf(sun,(total-reflected)/REFERENCE_COSINE)
	return lerpf(matched,sun,smoothstep(0.35,0.90,darkness))
