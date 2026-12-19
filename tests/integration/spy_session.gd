extends GameSession
## QA, 6D (AC-23.6, HF-19; architecture §17.7 point 3): a real GameSession that logs each forecast it runs, with
## the frame it ran on: get_forecast(), forecast_feed() and preview_feed(), the three ways to Forecast.peak_window.
## The Session's own calls go through these too, so nothing that forecasts is missed.

## Each [method: StringName, frame: int], oldest first.
var calls: Array[Array] = []


func get_forecast() -> PeakForecast:
	calls.append([&"get_forecast", Engine.get_process_frames()])
	return super()


func forecast_feed(feed: FeedAction) -> PeakForecast:
	calls.append([&"forecast_feed", Engine.get_process_frames()])
	return super(feed)


func preview_feed(feed: FeedAction) -> FeedPreview:
	calls.append([&"preview_feed", Engine.get_process_frames()])
	return super(feed)


## The calls of `method` (or all, with &"") on frames from..to, inclusive.
func calls_between(from_frame: int, to_frame: int, method: StringName = &"") -> Array[Array]:
	var out: Array[Array] = []
	for c: Array in calls:
		if (method == &"" or c[0] == method) and int(c[1]) >= from_frame and int(c[1]) <= to_frame:
			out.append(c)
	return out
