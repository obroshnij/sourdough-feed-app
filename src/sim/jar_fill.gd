class_name JarFill
extends RefCounted
## Volume to height in classic_jar (data-models §11.5, architecture §18, art-direction §25.5). Pure: the table is
## a copy of art's assets/3d/classic_jar_fill_table.json (made by measure_jar_volume.py --table on jar_v0.glb), so
## the sim never reads a file (hard rule 1). A core test fails when the copy and the JSON differ.
##
## Heights are meters above the inner floor (the GLB's y 0.008), one per STEP_ML from 0 ml. Lookup rule (art's):
## linear between the 5 ml entries, and any volume of SNAP_FROM_ML or more gives the last entry, the lip, so a jar
## filled to SimConstants.BRIM_G never shows a gap under the lip. The first 10 ml are not linear (the floor fillet).

const STEP_ML: float = 5.0
## The JSON's brim_snap_ml, equal to SimConstants.BRIM_ML. Art's measured 723.4 ml (brim_ml) is reference only.
const BRIM_SNAP_ML: float = 723.0
## Where the lookup snaps to the lip (Phase 8 wave 1): BRIM_G in ml, less SNAP_TOL_ML. BRIM_G / PASTE_G_PER_ML is
## 722.998 ml, 0.002 ml under BRIM_SNAP_ML (776.5 is a rounded literal, spec §23.1), so a snap at 723.0 left a full
## jar 0.36 mm under the lip. The tolerance absorbs float noise in jar_g x rise at the brim (about 1e-13 ml).
const SNAP_TOL_ML: float = 1e-6
const SNAP_FROM_ML: float = SimConstants.BRIM_G / SimConstants.PASTE_G_PER_ML - SNAP_TOL_ML
## 146 heights, 0 to 725 ml. Copied from the JSON; never compute it.
const CLASSIC_JAR_M: Array[float] = [
	0.0, 0.001317, 0.002434, 0.003522, 0.0046, 0.005677, 0.006754, 0.007831,
	0.008908, 0.009984, 0.011061, 0.012138, 0.013215, 0.014292, 0.015369, 0.016445,
	0.017522, 0.018599, 0.019676, 0.020753, 0.021829, 0.022906, 0.023983, 0.02506,
	0.026137, 0.027213, 0.02829, 0.029367, 0.030444, 0.031521, 0.032598, 0.033674,
	0.034751, 0.035828, 0.036905, 0.037982, 0.039058, 0.040135, 0.041212, 0.042289,
	0.043366, 0.044442, 0.045519, 0.046596, 0.047673, 0.04875, 0.049826, 0.050903,
	0.05198, 0.053057, 0.054134, 0.055211, 0.056287, 0.057364, 0.058441, 0.059518,
	0.060595, 0.061671, 0.062748, 0.063825, 0.064902, 0.065979, 0.067055, 0.068132,
	0.069209, 0.070286, 0.071363, 0.07244, 0.073516, 0.074593, 0.07567, 0.076747,
	0.077824, 0.0789, 0.079977, 0.081054, 0.082131, 0.083208, 0.084284, 0.085361,
	0.086438, 0.087515, 0.088592, 0.089669, 0.090745, 0.091822, 0.092899, 0.093976,
	0.095053, 0.096129, 0.097206, 0.098283, 0.09936, 0.100437, 0.101513, 0.10259,
	0.103667, 0.104744, 0.105821, 0.106898, 0.107974, 0.109051, 0.110128, 0.111205,
	0.112282, 0.113358, 0.114435, 0.115512, 0.116589, 0.117666, 0.118742, 0.119819,
	0.120896, 0.121973, 0.12305, 0.124126, 0.125203, 0.12628, 0.127357, 0.128434,
	0.129512, 0.130598, 0.131698, 0.132823, 0.133979, 0.135175, 0.136415, 0.137702,
	0.13903, 0.140391, 0.141769, 0.14315, 0.14453, 0.145911, 0.147292, 0.148672,
	0.150053, 0.151434, 0.152815, 0.154195, 0.155576, 0.156957, 0.158337, 0.159718,
	0.161093, 0.162,
]


## A fresh copy of CLASSIC_JAR_M, for ContainerProfile.fill_table.
static func classic_jar_table() -> PackedFloat64Array:
	return PackedFloat64Array(CLASSIC_JAR_M)


## The height in meters above the inner floor of `volume_ml` in a jar whose table is `table` (one entry per
## STEP_ML). The first entry at or under 0 ml; the last entry at SNAP_FROM_ML or more. An empty table gives 0.
static func height_m(volume_ml: float, table: PackedFloat64Array) -> float:
	var n: int = table.size()
	if n == 0:
		return 0.0
	if volume_ml <= 0.0:
		return table[0]
	if volume_ml >= SNAP_FROM_ML:
		return table[n - 1]
	var at: float = volume_ml / STEP_ML
	var i: int = floori(at)
	if i >= n - 1:
		return table[n - 1]
	return lerpf(table[i], table[i + 1], at - float(i))


## height_m() in classic_jar, the only container (D-019), read straight from CLASSIC_JAR_M: no copy, no cache,
## so it is safe on any thread.
static func classic_height_m(volume_ml: float) -> float:
	var n: int = CLASSIC_JAR_M.size()
	if volume_ml <= 0.0:
		return CLASSIC_JAR_M[0]
	if volume_ml >= SNAP_FROM_ML:
		return CLASSIC_JAR_M[n - 1]
	var at: float = volume_ml / STEP_ML
	var i: int = floori(at)
	if i >= n - 1:
		return CLASSIC_JAR_M[n - 1]
	return lerpf(CLASSIC_JAR_M[i], CLASSIC_JAR_M[i + 1], at - float(i))
