-- The recipe check (shown in Vintage Doctor) must tell recipes that can't be finished: not finished, and with an error that says why.
-- That all real recipes do finish is in PlannerTests.cs.
local function shape(size)
  return call(class("System.Array"), "CreateInstance", class("System.Boolean"), size, size, size)
end

local function check_impossible(what, recipe)
  local result = call(class("AutomaticClayFormer.RecipeCheck"), "Simulate", recipe)
  check(what .. " is reported as not finished", result.Finished == false, "it was reported as one automatic forming can finish")
  check(what .. " gets an error that says why", result.Error ~= nil, "there is no error")
  note("recipe check, " .. what .. ": " .. tostring(result.Error))
end

test("planner: the recipe check tells a floating recipe", function()
  -- Nothing on the bottom layer: the starting 8x8 square would have to go, and an empty form is deleted
  local floating = shape(16)
  for x = 6, 9 do
    for z = 6, 9 do call(floating, "SetValue", true, x, 3, z) end
  end
  check("the floating recipe has its 16 voxels", call(class("AutomaticClayFormer.RecipeCheck"), "CountVoxels", floating) == 16)
  check_impossible("a recipe with nothing on its bottom layer", floating)
end)

test("planner: the recipe check tells an empty recipe", function()
  check_impossible("a recipe with no voxels", shape(16))
end)

test("planner: the recipe check tells a recipe of the wrong size", function()
  check_impossible("a recipe of 8 by 8 by 8", shape(8))
end)
