# Media: a video in tonish's card, the same in mpv, pinned to the corner, and
# yazi's previews of pictures and a GIF.

msg video play "$RECORD_VIDEO"
pause 3.5
msg video stop
run mpv --mute=yes --loop-file=inf "$RECORD_VIDEO"
pause 1
key "SUPER + P"
pause 2
terminal files yazi "$RECORD_FOLDER"
pause 1.2
into files G
pause 1.5
into files k
pause 1
into files k
pause 2
