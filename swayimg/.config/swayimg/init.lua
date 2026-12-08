local function shell_quote(s)
	return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- do not include video files (fix lags)
swayimg.format_conf = {
	video = {
		enable = false,
	},
}

-- set original image scale, when pressing 0
swayimg.viewer.on_key("0", function()
	swayimg.viewer.set_abs_scale(1.0)
end)

-- Opens swayimg in gallery mode by default
swayimg.mode = "gallery"
swayimg.imagelist.adjacent = true

-- Use right arrow key for moving to next image
swayimg.viewer.on_key("right", function()
	swayimg.viewer.open("next")
end)

-- Use left arrow key for moving to previous image
swayimg.viewer.on_key("left", function()
	swayimg.viewer.open("prev")
end)

-- Copy current image to Wayland clipboard (requires wl-clipboard)
swayimg.viewer.on_key("Ctrl+c", function()
	local img = swayimg.viewer.get_image()
	if img then
		os.execute(string.format('wl-copy < "%s"', img.path))
		swayimg.text.set_status("Copied image to clipboard")
	end
end)

-- Copy file path to clipboard
swayimg.viewer.on_key("p", function()
	local img = swayimg.viewer.get_image()
	if img then
		os.execute(string.format('printf "%%s" "%s" | wl-copy', img.path))
		swayimg.text.set_status("Copied path: " .. img.path)
	end
end)

-- Annotate image using noctalia's screenshot-annotate tool by pressing 'e'
swayimg.viewer.on_key("e", function()
	local image = swayimg.viewer.get_image()
	if not image then
		return
	end

	local folder = image.path:match("^(.*)/") or "."
	os.execute(
		"noctalia msg annotate --directory "
			.. shell_quote(folder)
			.. " "
			.. shell_quote(image.path)
			.. " >/dev/null 2>&1 &"
	)
end)

local function run(cmd)
	local ok = os.execute(cmd)
	return ok == true or ok == 0
end

local function trash_file(path)
	local quoted = shell_quote(path)

	-- Prefer gio, fall back to trash-cli which also supports more mounts
	-- (e.g. tmpfs) and systems without gio.
	if run("gio trash " .. quoted) or run("trash-put " .. quoted) then
		-- Removing the entry makes swayimg automatically advance to the
		-- nearest image (next, or previous when deleting the last one).
		swayimg.imagelist.remove(path)
		return true
	end

	return false
end

local function delete_image(img)
	if not img then
		return
	end

	if trash_file(img.path) then
		swayimg.text.status = "Moved to trash: " .. img.path
	else
		swayimg.text.status = "Failed to move to trash: " .. img.path
	end
end

swayimg.viewer.on_key("Delete", function()
	delete_image(swayimg.viewer.get_image())
end)

swayimg.gallery.on_key("Delete", function()
	delete_image(swayimg.gallery.get_image())
end)
