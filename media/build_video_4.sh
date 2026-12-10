#!/usr/bin/env bash
# Montage de la publicité 4 s #4 — CRM -> appel -> prise de relais du consultant.
# 16:9 Full HD 1920x1080, 30 i/s, sans dialogue audible.
# 4 plans (39+36+36+36 = 147 img) - 3 fondus de 9 img = 120 img = 4,00 s exactes.
set -euo pipefail

FF=$(python3 -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")
FONT=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
SHOTS=media/shots_consultant
TMP=media/tmp
OUT=media/consultant_relais_4s.mp4
mkdir -p "$TMP"

# Normalisation 16:9 + travelling avant (zoompan)
shot() { # $1=entrée $2=sortie $3=taux de zoom $4=images
  "$FF" -y -hide_banner -loglevel error -i "$1" \
    -vf "scale=2400:1350:force_original_aspect_ratio=increase,crop=2400:1350,\
zoompan=z='1+${3}*on':d=${4}:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1920x1080:fps=30,format=yuv420p" \
    -frames:v "$4" -c:v libx264 -preset slow -crf 16 -an "$2"
}

shot "$SHOTS/shot_a.jpg" "$TMP/rel_a.mp4" 0.0016 39   # plan 1 : nouvelle demande dans le CRM
shot "$SHOTS/shot_b.jpg" "$TMP/rel_b.mp4" 0.0020 36   # plan 2 : il prend son telephone
shot "$SHOTS/shot_c.jpg" "$TMP/rel_c.mp4" 0.0024 36   # plan 3 : ecoute attentive, sourire
shot "$SHOTS/shot_d.jpg" "$TMP/rel_d.mp4" 0.0028 36   # plan 4 : il note sur son carnet

# Enchainement : 3 fondus de 0,3 s. Decalages : 1,0 / 1,9 / 2,8 -> 4,00 s exactes
"$FF" -y -hide_banner -loglevel error \
  -i "$TMP/rel_a.mp4" -i "$TMP/rel_b.mp4" -i "$TMP/rel_c.mp4" -i "$TMP/rel_d.mp4" \
  -filter_complex "\
[0:v][1:v]xfade=transition=fade:duration=0.3:offset=1.0[x1];\
[x1][2:v]xfade=transition=fade:duration=0.3:offset=1.9[x2];\
[x2][3:v]xfade=transition=fade:duration=0.3:offset=2.8,\
drawtext=fontfile=${FONT}:text='Nos consultants prennent le relais':fontsize=76:fontcolor=white:\
box=1:boxcolor=black@0.40:boxborderw=22:shadowx=2:shadowy=2:shadowcolor=black@0.55:\
x=(w-text_w)/2:y=h-text_h-96[outv]" \
  -map "[outv]" -frames:v 120 -r 30 \
  -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -movflags +faststart -an "$OUT"

# Controles : duree et images d'apercu
"$FF" -hide_banner -i "$OUT" 2>&1 | grep -E "Duration|Stream" || true
"$FF" -y -hide_banner -loglevel error -ss 0.1  -i "$OUT" -frames:v 1 -update 1 "$TMP/rel_preview_a.png"
"$FF" -y -hide_banner -loglevel error -ss 1.45 -i "$OUT" -frames:v 1 -update 1 "$TMP/rel_preview_b.png"
"$FF" -y -hide_banner -loglevel error -ss 2.6  -i "$OUT" -frames:v 1 -update 1 "$TMP/rel_preview_c.png"
"$FF" -y -hide_banner -loglevel error -ss 3.7  -i "$OUT" -frames:v 1 -update 1 "$TMP/rel_preview_d.png"
ls -la "$OUT"
