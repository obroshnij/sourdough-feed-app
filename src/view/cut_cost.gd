class_name CutCost
extends RefCounted
## What a feed's cut cost on the CPU, in ms (QA-P6-57), for the dev probes' `[feed]` line (FeedFrameTrace). A cut
## keeps the last drawn frame on top of the 3D and fades it out while the camera is already elsewhere
## (WorldView._on_cut). WorldView fills one at the Feed tap (staging the counter away from it) and one at the
## ending. Mac numbers are estimates (D-004); only the iPhone's are device numbers.
##   copy     taking the frame on the GPU: the CPU time to record a texture copy (the Mobile renderer)
##   read     taking the frame by a readback where there is no RenderingDevice (Compatibility): the CPU waits for
##            the GPU to finish every frame in flight, then the transfer
##   convert  the readback's convert to RGBA8 (QA-P6-54)
##   upload   the readback's upload into a new texture
##   set      the set's swap that came with the cut: the counter's set staged in, or the real place's back
## Several cuts in one moment (a snap down and the staging) add up.

var cuts: int = 0
## Set swaps timed (WorldView._timed_set), with or without a frame (headless takes none).
var swaps: int = 0
## The last cut took its frame on the GPU (a copy), not by a readback.
var gpu: bool = false
var copy_ms: float = 0.0
var read_ms: float = 0.0
var convert_ms: float = 0.0
var upload_ms: float = 0.0
var set_ms: float = 0.0


## Taking the frame, all parts.
func frame_ms() -> float:
	return copy_ms + read_ms + convert_ms + upload_ms


func total_ms() -> float:
	return frame_ms() + set_ms


## The line's field for this moment, `what` being "begin" (the Feed tap) or "end": "<what> cut <total> ms on
## <how> (copy <ms>, read <ms>, convert <ms>, upload <ms>, set <ms>)", `how` being gpu (a copy), cpu (a readback) or
## none (no frame taken, as headless, only the set swapped), or "<what> cut none" when nothing ran. Always the same
## keys, so a parser reads every part by name.
func text(what: String) -> String:
	if cuts == 0 and swaps == 0:
		return "%s cut none" % what
	return "%s cut %.2f ms on %s (copy %.2f, read %.2f, convert %.2f, upload %.2f, set %.2f)" % [what, total_ms(),
		("gpu" if gpu else "cpu") if cuts > 0 else "none", copy_ms, read_ms, convert_ms, upload_ms, set_ms]


## The same for a moment with no record (a trace that never had one).
static func text_of(cost: CutCost, what: String) -> String:
	return cost.text(what) if cost != null else "%s cut none" % what
