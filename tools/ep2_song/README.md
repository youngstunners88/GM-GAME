# A character sings in his own voice

Used for Logan's boat song (`logan_boat_song`). Nothing here ships except the finished Ogg.

1. **Reading:** the words, spoken slowly (speed 0.7), with character times: ElevenLabs `text-to-speech/<voice>/with-timestamps`. Any clear
   male voice will do, it only supplies the words. Logan's used the premade voice "Bill".
2. **Tune:** `tune_guide.py reading.mp3 guide.wav` puts each syllable on its note and beat: held notes, small scoops, a light vibrato.
   Keep the lowest note near the bottom of his speaking range (Logan speaks around C#3; the song runs A2 to A3).
3. **His voice:** Seed-VC (github.com/Plachtaa/seed-vc, `inference.py --f0-condition True --auto-f0-adjust False`) carries the guide into
   his voice from about 13 s of his recorded lines. About two minutes on a CPU. Make two or three and compare.
   When his ElevenLabs account is available, its speech-to-speech call with his voice id can do this step from the same `guide.wav`.
4. **Check:** note by note against `guide.wav.json`, a transcription, and a speaker comparison against his own lines.
5. **Bank:** save it as `work/town-voices/recordings/<id>.mp3`, give the line a `made_with` in `assets/town-audio.json`, run
   `node scripts/generate-town-audio.mjs --generate --speakers logan`, then `python3 tools/ep2_lips/tracks.py`.
