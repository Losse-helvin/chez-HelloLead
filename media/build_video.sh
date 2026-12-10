#!/usr/bin/env bash
# Montage de la publicité 3 s — 16:9 Full HD 1920x1080, 30 i/s, sans dialogue.
# 3 plans photoréalistes (défilement -> annonce Citroën -> geste du clic),
# travelling avant doux sur chaque plan, fondus enchaînés, texte exact en bas.
set -euo pipefail

FF=$(python3 -c "import imageio_ffmpeg; print(imageio_ffmpeg.get_ffmpeg_exe())")
FONT=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
SHOTS=media/shots
TMP=media/tmp
OUT=media/publicite_citroen_3s.mp4
mkdir -p "$TMP"

# Normalisation 16:9 + travelling avant (zoompan), 1,2 s par plan @ 30 i/s = 36 images
shot() { # $1=entrée $2=sortie $3=taux de zoom
  "$FF" -y -hide_banner -loglevel error -i "$1" \
    -vf "scale=2400:1350:force_original_aspect_ratio=increase,crop=2400:1350,\
zoompan=z='1+${3}*on':d=36:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=1920x1080:fps=30,format=yuv420p" \
    -frames:v 36 -c:v libx264 -preset slow -crf 16 -an "$2"
}

shot "$SHOTS/shot_a.jpg" "$TMP/a.mp4" 0.0016   # plan 1 : défilement naturel
shot "$SHOTS/shot_b.jpg" "$TMP/b.mp4" 0.0020   # plan 2 : le pouce s'immobilise
shot "$SHOTS/shot_c.jpg" "$TMP/c.mp4" 0.0026   # plan 3 : annonce + clic amorcé

# Enchaînement : fondus de 0,3 s -> 1,2+1,2-0,3 = 2,1 s ; +1,2-0,3 = 3,0 s exactes
"$FF" -y -hide_banner -loglevel error \
  -i "$TMP/a.mp4" -i "$TMP/b.mp4" -i "$TMP/c.mp4" \
  -filter_complex "\
[0:v][1:v]xfade=transition=fade:duration=0.3:offset=0.9[x1];\
[x1][2:v]xfade=transition=fade:duration=0.3:offset=1.8,\
drawtext=fontfile=${FONT}:text='Tout commence sur Internet':fontsize=80:fontcolor=white:\
box=1:boxcolor=black@0.40:boxborderw=22:shadowx=2:shadowy=2:shadowcolor=black@0.55:\
x=(w-text_w)/2:y=h-text_h-96[outv]" \
  -map "[outv]" -frames:v 90 -r 30 \
  -c:v libx264 -preset slow -crf 18 -pix_fmt yuv420p -movflags +faststart -an "$OUT"

# Contrôles : durée et images d'aperçu
"$FF" -hide_banner -i "$OUT" 2>&1 | grep -E "Duration|Stream" || true
"$FF" -y -hide_banner -loglevel error -ss 0.1 -i "$OUT" -frames:v 1 -update 1 "$TMP/preview_start.png"
"$FF" -y -hide_banner -loglevel error -ss 1.45 -i "$OUT" -frames:v 1 -update 1 "$TMP/preview_mid.png"
"$FF" -y -hide_banner -loglevel error -ss 2.85 -i "$OUT" -frames:v 1 -update 1 "$TMP/preview_end.png"
ls -la "$OUT"
