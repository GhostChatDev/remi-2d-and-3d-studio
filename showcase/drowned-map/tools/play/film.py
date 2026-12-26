"""Cuts the film of the first page out of what film.gd recorded: the scenes with short fades, cinema bars, the name over the first and the last one, packed to play while the game loads.

    python3 film.py film.avi film.log name.webp out_folder      ->  out_folder/film.mp4 and out_folder/film.webp (the still before it plays)
Needs ffmpeg."""
import re, subprocess, sys, os

FPS = 30
FADE = 0.22
BAR = 46                      # height of the black bars, of 720


def main(avi, log, name, out):
    cuts = [(m[1], int(m[2]), int(m[3])) for m in re.finditer(r"^CUT (\w+) (\d+) (\d+)", open(log).read(), re.M)]
    assert cuts, "no CUT lines in " + log
    parts, labels = [], []
    for i, (_, a, b) in enumerate(cuts):
        long = (b - a) / FPS
        parts.append(f"[0:v]trim=start_frame={a}:end_frame={b},setpts=PTS-STARTPTS,fade=t=in:st=0:d={FADE},fade=t=out:st={long - FADE:.3f}:d={FADE}[v{i}]")
        parts.append(f"[0:a]atrim=start={a / FPS:.4f}:end={b / FPS:.4f},asetpts=PTS-STARTPTS,afade=t=in:st=0:d={FADE},afade=t=out:st={long - FADE:.3f}:d={FADE}[a{i}]")
        labels.append(f"[v{i}][a{i}]")
    total = sum((b - a) / FPS for _, a, b in cuts)
    first = (cuts[0][2] - cuts[0][1]) / FPS
    end = total - 2.4
    parts.append("".join(labels) + f"concat=n={len(cuts)}:v=1:a=1[vc][ac]")
    # the name: over the night road, and again at the end
    parts.append(f"[1:v]scale=560:-1,format=rgba,split[n1][n2]")
    parts.append(f"[n1]fade=t=in:st=0.5:d=0.6:alpha=1,fade=t=out:st={first - 0.6:.2f}:d=0.5:alpha=1[t1]")
    parts.append(f"[n2]fade=t=in:st={end:.2f}:d=0.6:alpha=1[t2]")
    parts.append(f"[vc]drawbox=x=0:y=0:w=iw:h={BAR}:color=black:t=fill,drawbox=x=0:y=ih-{BAR}:w=iw:h={BAR}:color=black:t=fill[vb]")
    parts.append(f"[vb][t1]overlay=x=(W-w)/2:y=64:enable='lt(t,{first:.2f})':shortest=0[vt]")
    parts.append(f"[vt][t2]overlay=x=(W-w)/2:y=64:enable='gte(t,{end:.2f})':shortest=0,format=yuv420p[v]")
    os.makedirs(out, exist_ok=True)
    film = os.path.join(out, "film.mp4")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", avi, "-loop", "1", "-t", f"{total:.3f}", "-i", name, "-filter_complex", ";".join(parts),
                    "-map", "[v]", "-map", "[ac]", "-c:v", "libx264", "-preset", "slow", "-crf", "29", "-maxrate", "1500k", "-bufsize", "3000k", "-profile:v", "main",
                    "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", "-t", f"{total:.3f}", film], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", "1.6", "-i", film, "-frames:v", "1", "-quality", "82", os.path.join(out, "film.webp")], check=True)
    print(f"film {total:.1f} s, {os.path.getsize(film) / 1e6:.2f} MB, scenes: " + ", ".join(f"{n} {(b - a) / FPS:.1f}" for n, a, b in cuts))


if __name__ == "__main__":
    main(*sys.argv[1:5])
