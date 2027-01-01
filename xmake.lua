set_project("tengine")
set_version("0.0.0")
set_xmakever("2.9.0")

add_rules("mode.debug", "mode.release")
set_languages("cxx17")
set_warnings("all", "extra")

option("build_silverpoint")
	set_default(true)
	set_showmenu(true)
	set_description("Build the Silverpoint level editor")
option_end()

option("build_demo")
	set_default(true)
	set_showmenu(true)
	set_description("Build the engine base demo executable")
option_end()

add_requires("libsdl3", {optional = true})
add_requires("vulkan-headers", {optional = true})
add_requires("imgui", {optional = true, configs = {sdl3 = true, vulkan = true}})


local function tier(name, kind, dir, dep, pubinc)	
	target(name)
	
		set_kind(kind)
	
		if dep then
			add_deps(dep, {public = (kind == "static")})
		end
	
		if pubinc then
			add_includedirs(pubinc, {public = true})
		end

		add_includedirs(dir .. "/include", {public = true})
		add_includedirs(dir, "thirdparty")
		add_files(dir .. "/**.cpp")

	target_end()
end

-- Tier 2 (Platform abstraction)
tier("tengine_tier2", "static", "src/tier2", nil, "include")
    target("tengine_tier2")
        add_packages("libsdl3", "vulkan-headers", {public = true})
        
        if is_plat("linux", "macosx") then
            add_syslinks("dl", "pthread", {public = true})
        end

        if is_plat("linux", "macosx") then
            add_syslinks("vulkan", {public = true})

        elseif is_plat("windows") then
            add_syslinks("vulkan-1", {public = true})
        end
    target_end()

-- Tier 3 (Engine)
tier("tengine_tier3", "static", "src/tier3", "tengine_tier2", nil)
	target("tengine_tier3")
		add_packages("imgui", {public = true})
	target_end()

-- Tier 4 (Content handler)
tier("tengine_tier4", "static", "src/tier4", "tengine_tier3", nil)

-- Tier 5 (Executables)
if has_config("build_silverpoint") then
	tier("tengine_silverpoint", "binary", "src/tier5/silverpoint", "tengine_tier4", nil)
end

if has_config("build_demo") then
	tier("tengine_demo", "binary", "src/tier5/demo", "tengine_tier4", nil)
end

-- Tests
for _, file in ipairs(os.files("tests/**.cpp")) do
	local name = path.basename(file)
	
	target("test_" .. name)
		set_kind("binary")
		set_default(false)
		add_deps("tengine_tier4")
		add_includedirs("include", "thirdparty")
		add_files(file)
		add_tests("default")
	target_end()
	
end