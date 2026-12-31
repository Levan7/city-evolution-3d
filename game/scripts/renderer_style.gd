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

# Calibrated against one saved Alpha 9.6 city. Keep the reference renderer unchanged.
static func apply_mobile_curve(env:Environment):
	# Vulkan lights in linear colour space and comes out darker than OpenGL. This tone curve
	# (measured from matching renders of one saved city) brings it back to the OpenGL look.
	var curve:=Gradient.new()
	curve.offsets=PackedFloat32Array([0.0000, 0.0625, 0.1250, 0.1875, 0.2500, 0.3125, 0.3750, 0.4375, 0.5000, 0.5625, 0.6250, 0.6875, 0.7500, 0.8125, 0.8750, 0.9375, 1.0000])
	curve.colors=PackedColorArray([Color(0.000,0.000,0.000), Color(0.063,0.120,0.073), Color(0.172,0.140,0.138), Color(0.205,0.212,0.208), Color(0.288,0.311,0.279), Color(0.334,0.356,0.348), Color(0.412,0.402,0.447), Color(0.493,0.484,0.474), Color(0.556,0.563,0.571), Color(0.626,0.641,0.628), Color(0.705,0.711,0.705), Color(0.796,0.802,0.791), Color(0.861,0.877,0.878), Color(0.937,0.941,0.950), Color(0.991,0.991,0.992), Color(0.997,0.999,0.999), Color(1.000,1.000,1.000)])
	var lut:=GradientTexture1D.new()
	lut.gradient=curve
	lut.width=256
	env.adjustment_enabled=true
	env.adjustment_color_correction=lut
