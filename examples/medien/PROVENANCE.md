# Where the sound comes from

`airhorn.mp3` is the horn that `tour.typ` and `unterrichten.typ` put on the key
`a`, with `room: (sounds: (a: "medien/airhorn.mp3"))`. The package ships no
sound of its own; the example decks bring theirs, and this one is **nobody's
recording**. No sample, no sound library and no existing recording went into
it, so there is nothing to license and nobody to credit.

## What the file is

Synthesised on **18 September 2026** with FFmpeg 9.0.1 from arithmetic alone:

- three sawtooth tones at 311.13, 369.99 and 493.88 Hz -- D♯4, F♯4 and B4, a
  B major chord -- at the weights 0.34, 0.30 and 0.24;
- one pitch curve shared by all three: it starts six percent flat and rises
  into tune with a time constant of 50 ms, the way a horn is blown in, and
  carries a vibrato of ±0.4 percent at 5.5 Hz;
- a little white noise, at 0.02, for the air;
- band-limited to 150--4200 Hz, faded in over 15 ms and out over the last
  250 ms, normalised with `loudnorm` to −16 LUFS, and encoded mono at
  44.1 kHz with LAME at 96 kbit/s.

## The command

Run in this folder. With `-fflags +bitexact` the file carries no encoder
version, and two runs with FFmpeg 9.0.1 wrote the same bytes; another FFmpeg or
LAME may write different bytes for the same sound.

```sh
ffmpeg -f lavfi -i "aevalsrc='st(0,t-0.003*(1-exp(-t/0.05))+0.00012*sin(2*PI*5.5*t));0.34*(2*mod(311.13*ld(0),1)-1)+0.30*(2*mod(369.99*ld(0),1)-1)+0.24*(2*mod(493.88*ld(0),1)-1)+0.02*(2*random(0)-1)':s=44100:d=1.3" \
  -af "highpass=f=150,lowpass=f=4200,afade=t=in:d=0.015,afade=t=out:st=1.05:d=0.25,loudnorm=I=-16:TP=-1.5:LRA=7" \
  -ac 1 -ar 44100 -c:a libmp3lame -b:a 96k -map_metadata -1 \
  -fflags +bitexact -flags:a +bitexact airhorn.mp3
```

`ld(0)` is the shared time: `t` bent by the rise at the start and by the
vibrato, so the three tones move together like one horn. A sawtooth is
`2*mod(f*t,1)-1`; its overtones above the filter are what the low-pass takes
off.

## Measured on the shipped file

| | |
|---|---|
| Length | 1.300000 s (`ffprobe`) |
| Size | 16 320 bytes |
| Loudness | −16.4 LUFS integrated, true peak −3.3 dBFS (`ebur128`) |
| Format | MP3, mono, 44.1 kHz, 96 kbit/s |
| SHA-256 | `d79409ae269888647d2bdf2ebe7b407fbb8cbb06180d528efe49a9d9d54dc1af` |

MP3 rather than WAV for the size: the same 1.3 s as 16-bit PCM would be 114 660
bytes before the header, seven times as much, and the runtime loads every
sound of a deck with the page (`preload="auto"`) so that a keypress plays at
once.

## Where it has to lie

Beside the HTML, in a folder `medien/`, as the deck names it. Typst embeds an
image into the HTML but not a sound: the runtime writes the path into an
`<audio>` element and the browser resolves it relative to the page. The site
build copies this whole folder next to the built decks. `examples/` is not part
of the package (`typst.toml` excludes it), so the package itself still ships no
sound.

# Where the pictures of the speaker view come from

The files `pult-*.png` are screenshots of typstage 0.7.0 itself, taken on
**25 December 2026** in Google Chrome with a fresh profile and an English
interface. They show a small lesson written for them. The classes 7a and 7b, the
people in the tasks and all values are invented; nothing in them comes from a
real lesson, and there is nothing to license.

A script opened the deck and its speaker view as two connected windows and
worked the speaker view with pointer and key events. The handwriting is a set of
computed pen strokes, sent through the pen like any other stroke. The windows
ran at a device scale of 2, and `pngquant` reduced the pictures to at most 256
colours; nothing was retouched. The time of day at the top right is set by the
script's time zone.

| File | Pixels | What it shows |
|---|---|---|
| `pult-notes-pen.png` | 2360 × 1640 | speaker view: slide with pen strokes, note at step 3, next step, bar |
| `pult-values.png` | 2360 × 1640 | speaker view: typed values beside the slide, group 5 being entered |
| `pult-values-room.png` | 2560 × 1440 | the room at the same moment: ticks and "4 of 6", no value |
| `pult-result-bars.png` | 2560 × 1440 | the room after "Result": table and bar chart |
| `pult-result-line.png` | 2560 × 1440 | the room after "Result": scatter chart with the line of best fit |
| `pult-marker.png` | 2360 × 1640 | speaker view: highlighter behind the text of a word problem |
| `pult-board.png` | 2360 × 1640 | speaker view: a drawing on a board with squares |
| `pult-class.png` | 2360 × 1640 | speaker view: the sheet "Class" with 7a and 7b |

# Where the pictures in `whats-new/` come from

They belong to `examples/whats-new.typ` and show that deck itself, given once as a
lesson: typstage 0.7.0 on macOS, taken on **25 December 2026** in the same way as the
pictures above. A script typed three ideas into the text box, revealed the gaps, drew
the six bars and the board with computed pen strokes, entered the values of six groups
and marked the text. The class 7a, 7b and all numbers are invented.

| File | Pixels | What it shows |
|---|---|---|
| `values-desk.png` | 2360 × 1640 | speaker view: the values being typed, four groups complete |
| `values-room.png` | 2560 × 1440 | the room at the same moment: ticks, no value |
| `result-room.png` | 2560 × 1440 | the room after "Result": table and bar chart |
| `desk.png` | 2360 × 1640 | speaker view: the sorted dots with a ring, the note at step 2, the bar |
| `marker.png` | 2360 × 1640 | speaker view: the highlighter in use |
| `board.png` | 2560 × 1440 | the room: a board with squares and a number line |
| `class.png` | 2360 × 1640 | speaker view: the sheet "Class" |

The others are pages set by Typst, turned into pictures by `pdftoppm` and reduced to at
most 128 colours by `pngquant`. Nothing in them was retouched.

| File | What it shows | How it came about |
|---|---|---|
| `lesson-1.png` to `-6.png` | six pages of the PDF of that lesson; the deck shows 4, 5 and 6 | the state of class 7a, taken from the browser's storage after the recording and handed to Typst with `--input typstage-annotations=..`; pages 2, 3, 4, 5, 10 and 12 |
| `handout-teacher.png` | a slide of the handout with its gaps filled, note and solution | `--input handout=2` and `--input typstage-audience=teacher`, upper half of page 2 |
| `handout-students.png` | the same with empty gaps and ruled lines | `--input handout=2` and `--input typstage-audience=students` |
| `siegel-1.png` to `-3.png` | title, section and ordinary slide | `theme: "siegel"`, the title "Is this die fair?" |

`siegel` needs its fonts, which this machine had. Without them the pictures would look
different.
