from pathlib import Path
import subprocess

root = Path(__file__).resolve().parents[2]
frames = root / "places/zero_motion_review/hero"
labels = [("Walk", "WALK", 22), ("Tactical", "TACTICAL SPRINT", 14),
          ("Crouch", "CROUCH", 26), ("Dive", "DIVE", 24)]
args = ["ffmpeg", "-v", "error", "-y"]
filters = []
font = "fontfile='C\\:/Windows/Fonts/bahnschrift.ttf'"
for i, (name, caption, length) in enumerate(labels):
    assert all((frames / (name+"%03d.png"%i)).is_file() for i in range(1,length+1))
    args += ["-framerate", "30", "-i", str(frames/(name+"%03d.png"))]
    pad = "tpad=stop_mode=clone:stop=18," if name == "Dive" else ""
    count = length + (18 if pad else 0)
    filters.append(
        f"[{i}:v]{pad}loop=loop=-1:size={count}:start=0,setpts=N/(30*TB),"
        "pad=484:526:2:44:color=0x10151c,"
        f"drawtext={font}:text='0{i+1}':fontcolor=0xebaf41:fontsize=19:x=18:y=13,"
        f"drawtext={font}:text='{caption}':fontcolor=white:fontsize=19:x=60:y=13[v{i}]"
    )
filters.append("[v0][v1][v2][v3]xstack=inputs=4:layout=0_0|484_0|0_526|484_526,"
               "pad=968:1120:0:68:color=0x10151c,"
               f"drawtext={font}:text='VANTA FRONT    /    ZERO':fontcolor=white:fontsize=30:x=18:y=20,"
               f"drawtext={font}:text='BLENDER     //     004':fontcolor=0xebaf41:fontsize=18:x=w-tw-20:y=25[out]")
args += ["-filter_complex", ";".join(filters), "-map", "[out]", "-frames:v", "180",
         "-pix_fmt", "yuv420p", "-crf", "17", "-threads", "3", "-movflags", "+faststart",
         str(root / "docs/evidence/PLAY-04/ZERO.mp4")]
subprocess.run(args, check=True)
from shutil import copyfile
for name,index in [("Walk",5),("Crouch",14),("Tactical",3),("Dive",13)]:
    copyfile(frames/(name+"%03d.png"%index),root/"docs/evidence/PLAY-04"/(name+".png"))
