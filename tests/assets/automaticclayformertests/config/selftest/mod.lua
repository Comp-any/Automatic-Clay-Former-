-- The mod itself: that it runs on the server, and that Vintage Doctor's half is only there with Vintage Doctor.
test("mod: runs on the server, its doctor half only beside Vintage Doctor", function()
  local loader = get(get(c, "Sapi"), "ModLoader")
  local sys = call(loader, "GetModSystem", "AutomaticClayFormer.ClayFormerModSystem")
  check("the mod runs on the server", sys ~= nil)
  check("its Vintage Doctor half is there exactly when Vintage Doctor is", (get(sys, "doctor") ~= nil) == call(loader, "IsModEnabled", "vintagedoctor"))
end)
