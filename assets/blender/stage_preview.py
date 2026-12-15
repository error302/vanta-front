"""Build a single Edit-mode Studio command without touching place files."""
from pathlib import Path
import json
import re

here = Path(__file__).resolve().parent
data = (here / "BlenderData.luau").read_text()
head = re.search(r'Head="([^"]+)"', data)
assert head
origins = json.loads((here.parent / "exports/Cyber.json").read_text())["origins"]
modules = {
    "HeadData": 'return "' + head[1] + '"',
    "BlenderData": data.replace(head[0], 'Head=require(script.Parent.HeadData)'),
    "Origins": "return {" + ",".join(
        f"{name}=Vector3.new({x},{y},{z})" for name,(x,y,z) in origins.items()
    ) + "}",
    "Inspect": (here / "Inspect.luau").read_text(),
    "Preview": (here / "Preview.luau").read_text(),
    "CyberRig": (here.parents[1] / "src/client/CyberRig.luau").read_text(),
}
script = """assert(game.PlaceId==85291622942077 and game.GameId==10787650062)
assert(not game:GetService("RunService"):IsRunning())
assert(not game.ServerStorage:FindFirstChild("VF_CyberInspection"))
assert(not workspace:FindFirstChild("VF_CyberReview"))
local f=Instance.new("Folder")
f.Name="VF_CyberInspection"
f:SetAttribute("Review","vf302")
local function add(name,src)
 local m=Instance.new("ModuleScript")
 m.Name=name
 m.Source=src
 m.Parent=f
end
"""
for name,src in modules.items():
    assert len(src.encode())<200000 and "]==]" not in src
    script += f'add("{name}",[==[{src}]==])\n'
script += """f.Parent=game.ServerStorage
game:GetService("ChangeHistoryService"):SetWaypoint("Install VF DEV_ONLY preview")
return require(f.Preview)("check")
"""
(here / "stage.tmp").write_text(script,encoding="utf-8")
