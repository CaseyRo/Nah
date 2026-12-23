#!/bin/sh
# Looks the mock songs up in the iTunes Search API and fetches their covers (1200x1200, sharp at the full width in focus) into Nah/Songs.xcassets plus
# Nah/Songs.json (title, artist, album, preview and Apple Music links, cover name). Neither is committed: the repo is public
# and the covers and previews are not ours. Runs on cmbp from apps/ios; skips what is already there, and
# fetches again what is there at a smaller size. NAH_REFETCH=1 forces it.
set -eu
cd "$(dirname "$0")"
export PATH="/opt/homebrew/bin:$PATH"
out=Nah/Songs.xcassets; json=Nah/Songs.json
# A Songs.json from before a song was added to LIST, or with smaller covers, lacks rows at this size and is fetched again.
want=$(grep -c '^cover-' "$0")
if [ -f "$json" ] && [ -z "${NAH_REFETCH:-}" ] && [ "$(jq '[.[] | select(.art == 1200)] | length' "$json")" = "$want" ]; then exit 0; fi

mkdir -p "$out"
printf '{ "info" : { "author" : "xcode", "version" : 1 } }\n' > "$out/Contents.json"
rows=""
# cover name | search term | title | artist | the album the studio version is on
while IFS='|' read -r cover term title artist album; do
  hits=$(curl -fsS --retry 5 --retry-all-errors -G "https://itunes.apple.com/search" --data-urlencode "term=$term" -d entity=song -d limit=5)
  song=$(printf '%s' "$hits" | jq -c --arg t "$title" --arg a "$artist" --arg al "$album" '
    [.results[] | select(.trackName == $t and .artistName == $a)] as $m
    | ([$m[] | select(.collectionName | startswith($al))] + $m)[0] // empty')
  [ -n "$song" ] || { echo "fetch-songs: no iTunes match for $title" >&2; exit 1; }
  dir="$out/$cover.imageset"; mkdir -p "$dir"
  curl -fsS --retry 5 --retry-all-errors -o "$dir/$cover.jpg" "$(printf '%s' "$song" | jq -r '.artworkUrl100 | sub("100x100bb"; "1200x1200bb")')"
  printf '{ "images" : [ { "filename" : "%s.jpg", "idiom" : "universal" } ], "info" : { "author" : "xcode", "version" : 1 } }\n' "$cover" > "$dir/Contents.json"
  rows="$rows$(printf '%s' "$song" | jq -c --arg c "$cover" '{title: .trackName, artist: .artistName, album: .collectionName, previewUrl, trackViewUrl, cover: $c, art: 1200}')
"
done <<'LIST'
cover-nightswimming|Nightswimming Automatic for the People R.E.M.|Nightswimming|R.E.M.|Automatic for the People
cover-harvest-moon|Harvest Moon Neil Young|Harvest Moon|Neil Young|Harvest Moon
cover-lovesong|Lovesong Disintegration The Cure|Lovesong|The Cure|Disintegration
cover-dreams|Dreams Fleetwood Mac Rumours|Dreams|Fleetwood Mac|Rumours
cover-africa|Africa Toto|Africa|Toto|Toto IV
cover-bohemian-rhapsody|Bohemian Rhapsody Queen|Bohemian Rhapsody|Queen|A Night At The Opera
cover-here-comes-the-sun|Here Comes the Sun The Beatles|Here Comes the Sun|The Beatles|Abbey Road
cover-take-on-me|Take On Me a-ha|Take On Me|a-ha|Hunting High and Low
LIST
printf '%s' "$rows" | jq -s . > "$json"
