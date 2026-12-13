--- @since 26.9.1
-- Plays a hovered GIF in a loop in the preview pane, inside kitty.
--
-- yazi only ever sends one frame of a picture (sxyazi/yazi#51). kitty's
-- graphics protocol animates on its own once it holds every frame and a loop
-- count, so `kitten icat` sends them once and exits, and kitty does the rest.
--
-- The first frame still goes through ya.image_show. It shows at once, while
-- icat is still sending, and it records the area in yazi's kitty driver, which
-- erases it with kitty's "delete all images" before the next preview. An image
-- only icat had drawn would stay on screen after the hover moved on.
--
-- --unicode-placeholder makes icat place the image the way yazi's driver does,
-- in the same cells, so the animation covers the first frame exactly.
--
-- The technique comes from DragoshiUk/gif-autoplay.yazi (MIT).

local M = {}

local hovered_url = ya.sync(function()
	local h = cx.active.current.hovered
	return h and tostring(h.url)
end)

function M:peek(job)
	local start, url = os.clock(), ya.file_cache(job)
	if not url or not fs.cha(url) then
		url = Url(job.file.path)
	end

	ya.sleep(math.max(0, rt.preview.image_delay / 1000 + start - os.clock()))

	local area, err = ya.image_show(url, job.area)
	ya.preview_widget(job, err)
	if not area or not os.getenv("KITTY_WINDOW_ID") then
		return
	end

	-- Spawned rather than run with Command:output(), which pipes stdout whatever
	-- was set, so the frames would never reach kitty. wait_with_output() takes
	-- the child, so aborting the preview still kills icat.
	local child, err = Command("kitten")
		:arg({ "icat", "--transfer-mode", "memory", "--stdin", "no", "--unicode-placeholder", "--loop", "-1" })
		:arg({ "--place", string.format("%dx%d@%dx%d", area.w, area.h, area.x, area.y) })
		:arg(tostring(job.file.path))
		:stdout(Command.INHERIT)
		:stderr(Command.PIPED)
		:spawn()
	local output
	if child then
		output, err = child:wait_with_output()
	end
	if not output then
		ya.err("gif-play: kitten icat failed", tostring(err))
	elseif not output.status.success then
		ya.err("gif-play: kitten icat failed", output.status.code, output.stderr)
	end

	-- icat can finish placing after the hover has moved on and yazi has drawn
	-- the next file's preview. Drawing that preview again covers the late frames.
	if hovered_url() ~= tostring(job.file.url) then
		ya.emit("peek", { force = true })
	end
end

function M:seek() end

return M
