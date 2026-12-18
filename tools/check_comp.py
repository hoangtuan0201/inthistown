import json
import sys
from pathlib import Path

from studio_client import StudioClient

COMP_LUA = r"""
local plan = _G.ITT.Scene.plan
local dur = plan.duration or 60
local cam = workspace.CurrentCamera
local total, p0, p1, p2, cuCount = 0, 0, 0, 0, 0
local fovSum, heightSum = 0, 0

for t = 0.25, dur - 0.1, 1.0 do
	_G.ITT.Scene.frame(t)
	total = total + 1
	local fov = cam.FieldOfView
	fovSum = fovSum + fov
	heightSum = heightSum + cam.CFrame.Position.Y

	local visible = 0
	local maxHeadShare = 0
	local tanHalf = math.tan(math.rad(fov / 2))

	for _, model in pairs(_G.ITT.Cast.models) do
		local head = model:FindFirstChild("Head")
		if head and head.Position.Y > -50 then
			local rel = cam.CFrame:PointToObjectSpace(head.Position)
			local dist = -rel.Z
			if dist > 1.0 and dist < 80 then
				local halfH = dist * tanHalf
				local halfW = halfH * (9 / 16)
				if math.abs(rel.X) <= halfW * 0.95 and math.abs(rel.Y) <= halfH * 0.95 then
					visible = visible + 1
					local headShare = 1.2 / (2 * halfH)
					if headShare > maxHeadShare then
						maxHeadShare = headShare
					end
				end
			end
		end
	end

	if visible == 0 then
		p0 = p0 + 1
	elseif visible == 1 then
		p1 = p1 + 1
	else
		p2 = p2 + 1
	end
	if maxHeadShare >= 0.18 then
		cuCount = cuCount + 1
	end
end

return string.format(
	'{"samples":%d,"zero_people_pct":%.1f,"one_person_pct":%.1f,"two_plus_pct":%.1f,"mcu_cu_pct":%.1f,"avg_fov":%.1f,"avg_cam_height":%.1f}',
	total, p0 * 100 / total, p1 * 100 / total, p2 * 100 / total, cuCount * 100 / total, fovSum / total, heightSum / total
)
"""


def run_comp_check(story_dir: Path):
    resolved_path = story_dir / "plan_resolved.json"
    with StudioClient() as studio:
        studio.load_all_modules()
        studio.luau(f"_G.ITT.Scene.loadPlan([===[{resolved_path.read_text(encoding='utf-8')}]===])")
        try:
            res = studio.luau(COMP_LUA)
        finally:
            studio.luau("workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed")
    print(json.dumps(json.loads(res), indent=2))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python tools/check_comp.py <story_dir>")
        sys.exit(1)
    run_comp_check(Path(sys.argv[1]))
