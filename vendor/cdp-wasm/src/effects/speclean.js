// Effect entry for CDP's `speclean` program.
// Entry shape and arg-token grammar: see the header comment in ../effects.js.

import { hopOf, srcRate } from './helpers.js';

export default [
  {
    id: 'speclean.clean', label: 'Spectral denoise', category: 'Combine',
    program: 'speclean', domain: 'spectral', inputs: 2,
    args: ['clean', '$IN', '$IN2', '$OUT', { p: 'persist' }, { p: 'noisgain' }],
    params: [
      // speclean drops `persist` worth of windows from the output, so a persist
      // close to the file's length leaves a zero-frame WAV (exit 0); keep 20 ms.
      { name: 'persist', label: 'Persist (s)', min: 0.003, max: 1, default: 0.05, step: 0.001,
        // It can't be shorter than one analysis window step — under 3 ms at the
        // default analysis, but 93 ms for an 8192-point one at overlap 1.
        srcMin: (s) => Math.max(0.003, hopOf(s) / srcRate(s)),
        srcMax: (s) => Math.min(1, Math.max(0.003, hopOf(s) / srcRate(s), s.dur - 0.02)),
        help: 'How long (in seconds) a channel must stay above the noise level to be kept — longer values remove more transient noise. The output is shorter than the source by about this much.' },
      { name: 'noisgain', label: 'Noise gain', min: 1, max: 40, default: 2, step: 0.5, help: 'Multiplier on the noise-profile levels before comparison — higher values clean more aggressively.' },
    ],
    blurb: 'Remove noise from the first sound using the second as a noise profile (the second input should be a sample of noise or room tone alone).',
  },
];
