// Generator entries for CDP's `synfilt` program (noise through a time-varying
// filterbank). Entry shape: see the header comment in ../generators.js.
//
// CDP's own usage text for synfilt is stale: it lists `dur` and `gain`
// positionals and a `-n` flag that the program does not read. The real order
// (confirmed by the CDP HTML reference and setup_synfilt_application) is
//   synfilt synfilt <mode> outfile data srate chans Q hcnt rolloff seed [-d] [-o]
// and the output duration comes from the last time in the data file.

const NOTES = 'Output length is the last time in the data. The sample rate must be 44100, 48000, 88200 or 96000 (CDP rejects others). '
  + 'The -d (double filtering) and -o (stop on filter overflow) switches are left off: the catalog has no on/off flag token.';

const common = [
  { name: 'chans', label: 'Channels', choices: [['Mono', 1], ['Stereo', 2]], default: 1 },
  { name: 'q', label: 'Q (tightness)', min: 1, max: 1000, default: 60, step: 1, env: true },
  { name: 'hcnt', label: 'Harmonics per pitch', min: 1, max: 8, default: 3, step: 1 },
  { name: 'rolloff', label: 'Harmonic rolloff (dB)', min: -96, max: 0, default: -6, step: 0.5 },
  { name: 'seed', label: 'Noise seed', min: 0, max: 1000, default: 1, step: 1 },
];

const tail = ['$SR', { p: 'chans' }, { p: 'q' }, { p: 'hcnt' }, { p: 'rolloff' }, { p: 'seed' }];

export default [
  { id: 'synfilt', label: 'Filtered noise (pitch line)', category: 'Synthesis', program: 'synfilt', mode: ['synfilt', '1'],
    args: ['synfilt', '1', '$OUT', '$DATA', ...tail],
    params: common,
    data: { label: 'Pitch line: "time MIDI-pitch" pairs (MIDI 0 = silence; last time sets the duration)',
      placeholder: '0 60\n1 67\n2 60', default: '0 60\n1 67\n2 60' },
    // Noise comes from rand() (CDP's drand48 shim), seeded by `seed`: repeatable
    // within one build, but native libc and Emscripten's rand() differ.
    parityExempt: 'rand()',
    docUrl: 'https://www.composersdesktop.com/docs/html/cgrosynt.htm#SYNFILT',
    notes: NOTES,
    blurb: 'White noise through a harmonic filterbank tuned to a single, time-varying pitch.' },
  { id: 'synfilt_chord', label: 'Filtered noise (chord)', category: 'Synthesis', program: 'synfilt', mode: ['synfilt', '2'],
    args: ['synfilt', '2', '$OUT', '$DATA', ...tail],
    params: common,
    data: { label: 'Varibank lines: "time pitch1 amp1 [pitch2 amp2 ...]" (same number of pairs on every line; amp 0 removes a band)',
      placeholder: '0 48 1 55 0.7 64 0.5\n3 48 1 55 0.7 64 0.5', default: '0 48 1 55 0.7 64 0.5\n1.5 50 1 57 0.7 65 0.5\n3 48 1 55 0.7 64 0.5' },
    parityExempt: 'rand()',
    docUrl: 'https://www.composersdesktop.com/docs/html/cgrosynt.htm#SYNFILT',
    notes: NOTES,
    blurb: 'White noise through a filterbank tuned to a time-varying chord (Varibank-format data).' },
];
