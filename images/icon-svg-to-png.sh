#!/bin/bash

ICONS_SVG=$( ls *.svg )
SIZES="16 22 32 48 64 128"

#clean first:
[ -d icons/ ] && rm -rvf icons/

for I in $ICONS_SVG; do
  ICON=$( sed 's/.svg$//' <<< $I )
  for S in $SIZES; do
    [ -d icons/${S}/ ] || mkdir -p icons/${S}
    convert -verbose $I -resize ${S}x${S} -background none \
	  -gravity center -extent ${S}x${S} icons/${S}/${ICON}.png
  done
done


