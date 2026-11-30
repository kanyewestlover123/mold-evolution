--!strict
local Format = require("../src/shared/Format")

return {
	["short numbers: whole, one decimal, suffixes"] = function()
		local cases: { [number]: string } = {
			[0] = "0",
			[7] = "7",
			[1.5] = "1.5",
			[8.13] = "8.1",
			[950] = "950",
			[1000] = "1K",
			[1234] = "1.2K",
			[5600000] = "5.6M",
			[-2500] = "-2.5K",
			[999999] = "1M",
		}
		for n, want in cases do
			local got = Format.short(n)
			assert(got == want, `{n}: got {got}, want {want}`)
		end
	end,
}
